-- Live / phone-call recitation evaluations (Samma3ly v2.1 Part 3).
-- Supports revision (default) and new_memorization evaluations conducted live
-- over a phone/voice call with NO student audio and NO teacher voice feedback
-- (Product Decision #5).

-- 1. Extend recitation_submissions with submission_mode and nullable audio columns.
ALTER TABLE public.recitation_submissions
  ADD COLUMN submission_mode text NOT NULL DEFAULT 'audio_recording'
    CHECK (submission_mode IN ('audio_recording', 'live_call')),
  ALTER COLUMN audio_storage_path DROP NOT NULL,
  ALTER COLUMN audio_size_bytes DROP NOT NULL,
  ALTER COLUMN audio_duration_sec DROP NOT NULL,
  ALTER COLUMN audio_expires_at DROP NOT NULL;

ALTER TABLE public.recitation_submissions
  DROP CONSTRAINT IF EXISTS recitation_submissions_audio_status_check;

ALTER TABLE public.recitation_submissions
  ADD CONSTRAINT chk_submission_audio_status
    CHECK (audio_status IN ('available', 'expired', 'deleted', 'none')),
  ADD CONSTRAINT chk_submission_mode_audio_consistency
    CHECK (
      (submission_mode = 'audio_recording'
        AND audio_storage_path IS NOT NULL
        AND audio_size_bytes IS NOT NULL
        AND audio_duration_sec IS NOT NULL
        AND audio_expires_at IS NOT NULL
        AND audio_status IN ('available', 'expired', 'deleted'))
      OR
      (submission_mode = 'live_call'
        AND audio_storage_path IS NULL
        AND audio_size_bytes IS NULL
        AND audio_duration_sec IS NULL
        AND audio_expires_at IS NULL
        AND audio_status = 'none')
    );

-- 2. Allow NULL timestamp_ms on evaluation_timestamp_notes for live_call notes.
ALTER TABLE public.evaluation_timestamp_notes
  ALTER COLUMN timestamp_ms DROP NOT NULL;

-- 3. Enforce Product Decision #5: reject teacher voice feedback upload on live_call.
CREATE OR REPLACE FUNCTION public.internal_prepare_feedback_upload(
  p_teacher_id uuid,
  p_submission_id uuid,
  p_client_feedback_id uuid,
  p_size_bytes integer,
  p_duration_sec integer
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  i feedback_upload_intents;
  s recitation_submissions;
  q quota_config;
  used bigint;
  reserved bigint;
  fb_reserved bigint;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended(p_client_feedback_id::text, 0));

  IF p_size_bytes IS NULL OR p_size_bytes NOT BETWEEN 1 AND 5242880 THEN
    RAISE EXCEPTION 'INVALID_SIZE';
  END IF;
  IF p_duration_sec IS NULL OR p_duration_sec NOT BETWEEN 2 AND 300 THEN
    RAISE EXCEPTION 'INVALID_DURATION';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_teacher_id AND is_teacher) THEN
    RAISE insufficient_privilege USING MESSAGE = 'ACCESS_DENIED';
  END IF;

  SELECT rs.* INTO s
  FROM public.recitation_submissions rs
  JOIN public.teacher_student_links l ON l.id = rs.link_id
  WHERE rs.id = p_submission_id
    AND rs.teacher_id = p_teacher_id
    AND l.teacher_id = p_teacher_id
    AND l.student_id = rs.student_id
    AND l.status = 'active'
  FOR SHARE OF l;
  IF NOT FOUND THEN
    RAISE insufficient_privilege USING MESSAGE = 'ACCESS_DENIED';
  END IF;
  IF s.submission_mode <> 'audio_recording'
    OR s.status NOT IN ('submitted', 'in_review', 'evaluated') THEN
    RAISE EXCEPTION 'INVALID_STATE';
  END IF;

  SELECT * INTO i FROM public.feedback_upload_intents
  WHERE client_feedback_id = p_client_feedback_id FOR UPDATE;
  IF FOUND THEN
    IF i.teacher_id IS DISTINCT FROM p_teacher_id
      OR i.submission_id IS DISTINCT FROM p_submission_id
      OR i.expected_size_bytes IS DISTINCT FROM p_size_bytes
      OR i.duration_sec IS DISTINCT FROM p_duration_sec THEN
      RAISE EXCEPTION 'INTENT_CONFLICT';
    END IF;
    IF i.status IN ('verified', 'attached') THEN
      RETURN jsonb_build_object(
        'already_verified', true,
        'storage_path', i.storage_path,
        'object_present', true
      );
    END IF;
    IF i.status = 'failed' AND EXISTS (
      SELECT 1 FROM storage.objects WHERE bucket_id = 'recitations' AND name = i.storage_path
    ) THEN
      RAISE EXCEPTION 'INTENT_CONFLICT';
    END IF;
  ELSE
    i.client_feedback_id := p_client_feedback_id;
    i.submission_id := s.id;
    i.teacher_id := p_teacher_id;
    i.student_id := s.student_id;
    i.link_id := s.link_id;
    i.storage_path := 'feedback/' || p_teacher_id::text || '/' || s.id::text || '/'
      || p_client_feedback_id::text || '.m4a';
    i.expected_size_bytes := p_size_bytes;
    i.duration_sec := p_duration_sec;
  END IF;

  -- Storage circuit-breaker check (shared bucket accounting with student uploads).
  SELECT * INTO STRICT q FROM public.quota_config WHERE id = 1;
  SELECT cached_storage_bytes INTO STRICT used FROM public.ops_heartbeat WHERE id = 1 FOR UPDATE;
  SELECT coalesce(sum(greatest(10485760 - coalesce((o.metadata->>'size')::bigint, 0), 0)), 0)
    INTO reserved
    FROM public.upload_intents u
    LEFT JOIN storage.objects o ON o.bucket_id = 'recitations' AND o.name = u.storage_path
    WHERE u.status = 'uploading' AND u.expires_at > now();
  SELECT coalesce(sum(greatest(5242880 - coalesce((o.metadata->>'size')::bigint, 0), 0)), 0)
    INTO fb_reserved
    FROM public.feedback_upload_intents fi
    LEFT JOIN storage.objects o ON o.bucket_id = 'recitations' AND o.name = fi.storage_path
    WHERE fi.status = 'uploading' AND fi.expires_at > now()
      AND fi.client_feedback_id <> i.client_feedback_id;
  SELECT greatest(used, coalesce(sum((metadata->>'size')::bigint), 0)) INTO used
    FROM storage.objects WHERE bucket_id = 'recitations';
  IF NOT EXISTS (SELECT 1 FROM storage.objects WHERE bucket_id = 'recitations' AND name = i.storage_path) THEN
    fb_reserved := fb_reserved + 5242880;
  END IF;
  IF used * 100 >= q.storage_limit_bytes * q.circuit_breaker_pct
    OR (used + reserved + fb_reserved) * 100 > q.storage_limit_bytes * q.circuit_breaker_pct THEN
    RAISE EXCEPTION 'STORAGE_CIRCUIT_BREAKER';
  END IF;

  IF i.status IS NULL THEN
    INSERT INTO public.feedback_upload_intents (
      client_feedback_id, submission_id, teacher_id, student_id, link_id,
      storage_path, expected_size_bytes, duration_sec
    ) VALUES (
      i.client_feedback_id, i.submission_id, i.teacher_id, i.student_id, i.link_id,
      i.storage_path, i.expected_size_bytes, i.duration_sec
    );
  ELSIF i.status <> 'uploading' OR i.expires_at <= now() THEN
    IF i.status = 'failed' THEN
      i.storage_path := 'feedback/' || p_teacher_id::text || '/' || s.id::text || '/'
        || p_client_feedback_id::text || '-' || gen_random_uuid()::text || '.m4a';
    END IF;
    UPDATE public.feedback_upload_intents
      SET storage_path = i.storage_path,
          status = 'uploading',
          expires_at = now() + interval '24 hours'
      WHERE client_feedback_id = i.client_feedback_id;
  END IF;

  RETURN jsonb_build_object(
    'already_verified', false,
    'storage_path', i.storage_path,
    'object_present', EXISTS (
      SELECT 1 FROM storage.objects WHERE bucket_id = 'recitations' AND name = i.storage_path
    )
  );
END $$;

-- 4. Update private.save_evaluation so rpc_edit_published_evaluation works on
-- live_call evaluations (nullable timestamp_ms, no audio required, no voice feedback).
CREATE OR REPLACE FUNCTION private.save_evaluation(
  p_submission_id uuid, p_evaluation_id uuid, p_expected_version integer,
  p_outcome text, p_mem_score numeric, p_tajweed_score numeric,
  p_fluency_score numeric, p_accuracy_score numeric, p_general_notes text, p_timestamp_notes jsonb,
  p_feedback_intent_id uuid DEFAULT NULL, p_remove_feedback_audio boolean DEFAULT false
) RETURNS jsonb LANGUAGE plpgsql SET search_path = public, pg_temp AS $$
DECLARE
  editing boolean := p_evaluation_id IS NOT NULL;
  s public.recitation_submissions := private.lock_review_submission(p_submission_id);
  e public.recitation_evaluations;
  fb public.feedback_upload_intents;
  previous_outcome text;
  score numeric;
  note record;
  event_type text;
  next_fb_path text;
  next_fb_size integer;
  next_fb_dur integer;
  next_fb_status text;
  next_fb_expires timestamptz;
BEGIN
  SELECT * INTO e FROM public.recitation_evaluations WHERE submission_id = s.id FOR UPDATE;
  IF FOUND AND (e.teacher_id <> s.teacher_id OR e.student_id <> s.student_id) THEN
    RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN';
  END IF;
  previous_outcome := e.recitation_outcome;
  IF editing THEN
    IF e.id IS DISTINCT FROM p_evaluation_id OR e.status <> 'published' OR s.status <> 'evaluated' THEN
      RAISE EXCEPTION 'INVALID_STATE';
    END IF;
    IF p_expected_version IS DISTINCT FROM e.edit_version THEN
      RAISE EXCEPTION 'VERSION_CONFLICT';
    END IF;
  ELSIF s.status = 'evaluated' AND e.status = 'published' THEN
    -- A lost response must not extend retention or generate another notification.
    RETURN jsonb_build_object('evaluation_id', e.id, 'edit_version', e.edit_version,
      'published_at', e.published_at, 'audio_expires_at', s.audio_expires_at);
  ELSIF s.submission_mode <> 'audio_recording'
      OR s.status NOT IN ('submitted','in_review') OR s.audio_status <> 'available'
      OR s.audio_expires_at <= now() OR e.status = 'published' THEN
    RAISE EXCEPTION 'INVALID_STATE';
  END IF;

  IF p_outcome IS NULL OR p_outcome NOT IN ('اجتاز','يُعاد') THEN
    RAISE EXCEPTION 'INVALID_OUTCOME';
  END IF;
  IF num_nonnulls(p_mem_score,p_tajweed_score,p_fluency_score,p_accuracy_score) NOT IN (0,4)
    OR EXISTS (SELECT FROM unnest(ARRAY[p_mem_score,p_tajweed_score,p_fluency_score,p_accuracy_score]) AS scores(value)
       WHERE value NOT BETWEEN 0 AND 10 OR value <> round(value,1)) THEN
    RAISE EXCEPTION 'INVALID_SCORES';
  END IF;
  score := round((p_mem_score+p_tajweed_score+p_fluency_score+p_accuracy_score)/4.0,1);
  IF char_length(p_general_notes) > 2000 THEN
    RAISE EXCEPTION 'INVALID_GENERAL_NOTES';
  END IF;
  IF jsonb_typeof(p_timestamp_notes) IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'INVALID_TIMESTAMP_NOTE';
  END IF;

  -- Product Decision #5: live_call evaluations never have teacher voice feedback.
  IF s.submission_mode = 'live_call'
    AND (p_feedback_intent_id IS NOT NULL OR coalesce(p_remove_feedback_audio, false)) THEN
    RAISE EXCEPTION 'INVALID_FEEDBACK_AUDIO';
  END IF;

  -- Resolve feedback audio transition (preserve existing on edit unless replaced/removed).
  next_fb_path := e.feedback_audio_storage_path;
  next_fb_size := e.feedback_audio_size_bytes;
  next_fb_dur := e.feedback_audio_duration_sec;
  next_fb_status := coalesce(e.feedback_audio_status, 'none');
  next_fb_expires := e.feedback_audio_expires_at;

  IF p_feedback_intent_id IS NOT NULL THEN
    SELECT * INTO fb FROM public.feedback_upload_intents
    WHERE client_feedback_id = p_feedback_intent_id
      AND teacher_id = s.teacher_id
      AND submission_id = s.id
      AND status = 'verified'
      AND expires_at > now()
    FOR UPDATE;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'INVALID_FEEDBACK_AUDIO';
    END IF;
    IF e.feedback_audio_storage_path IS NOT NULL
      AND e.feedback_audio_storage_path IS DISTINCT FROM fb.storage_path THEN
      INSERT INTO private.audio_deletions(path) VALUES (e.feedback_audio_storage_path)
        ON CONFLICT (path) DO NOTHING;
    END IF;
    next_fb_path := fb.storage_path;
    next_fb_size := fb.expected_size_bytes;
    next_fb_dur := fb.duration_sec;
    next_fb_status := 'available';
    next_fb_expires := now() + interval '14 days';
    UPDATE public.feedback_upload_intents SET status = 'attached'
      WHERE client_feedback_id = fb.client_feedback_id;
  ELSIF coalesce(p_remove_feedback_audio, false) THEN
    IF e.feedback_audio_storage_path IS NOT NULL THEN
      INSERT INTO private.audio_deletions(path) VALUES (e.feedback_audio_storage_path)
        ON CONFLICT (path) DO NOTHING;
    END IF;
    next_fb_path := NULL;
    next_fb_size := NULL;
    next_fb_dur := NULL;
    next_fb_status := 'none';
    next_fb_expires := NULL;
  END IF;

  INSERT INTO public.recitation_evaluations AS existing (
    submission_id, teacher_id, student_id, status, recitation_outcome,
    memorization_score, tajweed_score, fluency_score, accuracy_score, final_score,
    general_notes, edit_version, published_at,
    feedback_audio_storage_path, feedback_audio_size_bytes,
    feedback_audio_duration_sec, feedback_audio_status, feedback_audio_expires_at
  ) VALUES (
    s.id, s.teacher_id, s.student_id, 'published', p_outcome,
    p_mem_score, p_tajweed_score, p_fluency_score, p_accuracy_score, score,
    p_general_notes, 1, now(),
    next_fb_path, next_fb_size, next_fb_dur, next_fb_status, next_fb_expires
  ) ON CONFLICT (submission_id) DO UPDATE SET
    status = 'published', recitation_outcome = p_outcome,
    memorization_score = p_mem_score, tajweed_score = p_tajweed_score,
    fluency_score = p_fluency_score, accuracy_score = p_accuracy_score,
    final_score = score, general_notes = p_general_notes, updated_at = now(),
    edit_version = CASE WHEN editing THEN existing.edit_version + 1 ELSE 1 END,
    published_at = CASE WHEN editing THEN existing.published_at ELSE now() END,
    edited_at = CASE WHEN editing THEN now() END,
    feedback_audio_storage_path = next_fb_path,
    feedback_audio_size_bytes = next_fb_size,
    feedback_audio_duration_sec = next_fb_dur,
    feedback_audio_status = next_fb_status,
    feedback_audio_expires_at = next_fb_expires
  RETURNING * INTO e;

  DELETE FROM public.evaluation_timestamp_notes WHERE evaluation_id = e.id;
  BEGIN
    FOR note IN SELECT * FROM jsonb_to_recordset(p_timestamp_notes)
      AS n(timestamp_ms integer, note_text text, surah_id smallint, ayah_number smallint, category text)
    LOOP
      IF (s.submission_mode = 'live_call' AND note.timestamp_ms IS NOT NULL)
        OR (s.submission_mode = 'audio_recording' AND (
          note.timestamp_ms IS NULL OR note.timestamp_ms NOT BETWEEN 0 AND s.audio_duration_sec * 1000
        ))
        OR note.note_text IS NULL OR char_length(trim(note.note_text)) NOT BETWEEN 1 AND 500
        OR note.category NOT IN ('تجويد','حفظ','طلاقة','تشكيل','عام')
        OR ((note.surah_id IS NOT NULL OR note.ayah_number IS NOT NULL) AND NOT EXISTS (
          SELECT FROM public.recitation_submission_segments seg WHERE seg.submission_id = s.id
            AND seg.surah_id = note.surah_id AND note.ayah_number BETWEEN seg.from_ayah AND seg.to_ayah
        )) THEN
        RAISE EXCEPTION 'INVALID_TIMESTAMP_NOTE';
      END IF;
      INSERT INTO public.evaluation_timestamp_notes
        (evaluation_id, timestamp_ms, note_text, surah_id, ayah_number, category)
        VALUES (e.id, note.timestamp_ms, trim(note.note_text), note.surah_id, note.ayah_number, note.category);
    END LOOP;
  EXCEPTION WHEN data_exception OR check_violation THEN
    RAISE EXCEPTION 'INVALID_TIMESTAMP_NOTE';
  END;

  IF NOT editing THEN
    UPDATE public.recitation_submissions SET status = 'evaluated', evaluated_at = now(),
      updated_at = now(), audio_expires_at = now() + interval '14 days'
      WHERE id = s.id RETURNING * INTO s;
  END IF;

  IF s.assignment_id IS NOT NULL AND (NOT editing OR previous_outcome IS DISTINCT FROM p_outcome) THEN
    UPDATE public.recitation_assignments a SET updated_at = now(),
      status = CASE WHEN p_outcome = 'اجتاز' THEN 'completed' ELSE 'needs_repeat' END
      WHERE a.id = s.assignment_id AND a.link_id = s.link_id
        AND a.student_id = s.student_id AND a.teacher_id = s.teacher_id
        AND ((NOT editing AND a.status = 'submitted') OR (editing AND a.status IN ('completed','needs_repeat')))
        AND NOT EXISTS (
          SELECT FROM public.recitation_submissions newer WHERE newer.assignment_id = a.id
            AND newer.status IN ('submitted','in_review','evaluated')
            AND (newer.attempt_number,newer.submitted_at) > (s.attempt_number,s.submitted_at)
        );
  END IF;

  event_type := CASE WHEN editing THEN 'evaluation_edited'
    WHEN p_outcome = 'اجتاز' THEN 'evaluation_published' ELSE 'retake_requested' END;
  INSERT INTO public.notifications (recipient_id,type,title_ar,body_ar,entity_type,entity_id,dedupe_key)
    VALUES (s.student_id,event_type,CASE WHEN editing THEN 'تم التعديل'
      WHEN p_outcome = 'اجتاز' THEN 'تم نشر التقييم' ELSE 'طلب إعادة التسميع' END,
      CASE WHEN next_fb_status = 'available' AND NOT editing
        THEN 'افتح التقييم للاطلاع على التفاصيل والاستماع لملاحظة المعلم الصوتية.'
        ELSE 'افتح التقييم للاطلاع على التفاصيل.' END,
      'evaluation',e.id,event_type || ':' || e.id || ':' || e.edit_version);

  IF editing THEN
    RETURN jsonb_build_object('evaluation_id',e.id,'edit_version',e.edit_version,'edited_at',e.edited_at);
  END IF;
  RETURN jsonb_build_object('evaluation_id',e.id,'edit_version',e.edit_version,
    'published_at',e.published_at,'audio_expires_at',s.audio_expires_at);
END;
$$;

-- 5. Exclude live_call submissions from student audio-upload quotas.
CREATE OR REPLACE FUNCTION private.check_upload(i public.upload_intents) RETURNS integer
LANGUAGE plpgsql SET search_path = public, pg_temp AS $$
DECLARE
  m jsonb := i.metadata_json;
  a uuid := (m->>'assignment_id')::uuid;
  parent uuid := (m->>'parent_submission_id')::uuid;
  attempt integer := 1;
  q quota_config;
  used bigint;
  reserved bigint;
  outstanding integer;
  daily integer;
  monthly integer;
  pending integer;
  expected jsonb;
  actual jsonb;
  required_type text;
  required_mode text;
BEGIN
  PERFORM 1 FROM teacher_student_links l
    JOIN profiles s ON s.id = l.student_id JOIN profiles t ON t.id = l.teacher_id
    WHERE l.id = i.link_id AND l.student_id = i.student_id AND l.teacher_id = i.teacher_id
      AND s.is_student AND t.is_teacher AND l.status = 'active' FOR SHARE OF l;
  IF NOT FOUND THEN RAISE EXCEPTION 'NO_ACTIVE_LINK'; END IF;
  SELECT * INTO STRICT q FROM quota_config WHERE id = 1;
  IF i.expected_size_bytes IS NULL OR i.expected_size_bytes NOT BETWEEN 1 AND least(q.max_audio_size_bytes,10485760)
    THEN RAISE EXCEPTION 'INVALID_SIZE'; END IF;
  IF i.duration_sec IS NULL OR i.duration_sec NOT BETWEEN 2 AND least(q.max_audio_duration_sec,900)
    THEN RAISE EXCEPTION 'INVALID_DURATION'; END IF;
  IF coalesce(m->>'recitation_type','') NOT IN ('new_memorization','revision')
    OR length(m->>'student_notes') > 500 THEN RAISE EXCEPTION 'INVALID_PORTION'; END IF;
  PERFORM private.validate_portion(m->>'selection_mode',m->'selection_meta',m->'segments');

  IF parent IS NOT NULL THEN
    SELECT s.attempt_number + 1, s.recitation_type, s.selection_mode
      INTO attempt, required_type, required_mode
      FROM recitation_submissions s JOIN recitation_evaluations e ON e.submission_id = s.id
      WHERE s.id = parent AND s.student_id = i.student_id AND s.teacher_id = i.teacher_id
        AND s.link_id = i.link_id AND s.assignment_id IS NOT DISTINCT FROM a
        AND s.status = 'evaluated' AND e.status = 'published' AND e.recitation_outcome = 'يُعاد'
      FOR UPDATE OF s;
    IF NOT FOUND OR EXISTS (SELECT FROM recitation_submissions WHERE parent_submission_id = parent
       AND status NOT IN ('withdrawn','cancelled','expired')) THEN RAISE EXCEPTION 'INVALID_PARENT'; END IF;
    SELECT jsonb_agg(jsonb_build_array(surah_id,from_ayah,to_ayah,is_full_surah) ORDER BY segment_order)
      INTO expected FROM recitation_submission_segments WHERE submission_id = parent;
  END IF;
  IF a IS NOT NULL THEN
    PERFORM 1 FROM recitation_assignments WHERE id = a AND link_id = i.link_id
      AND student_id = i.student_id AND teacher_id = i.teacher_id
      AND status = CASE WHEN parent IS NULL THEN 'assigned' ELSE 'needs_repeat' END FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'INVALID_ASSIGNMENT'; END IF;
    IF parent IS NULL THEN
      SELECT recitation_type, selection_mode INTO required_type, required_mode
        FROM recitation_assignments WHERE id = a;
      SELECT jsonb_agg(jsonb_build_array(surah_id,from_ayah,to_ayah,is_full_surah) ORDER BY segment_order)
        INTO expected FROM recitation_assignment_segments WHERE assignment_id = a;
    END IF;
  END IF;
  IF parent IS NOT NULL OR a IS NOT NULL THEN
    SELECT jsonb_agg(jsonb_build_array(v->'surah_id',v->'from_ayah',v->'to_ayah',
      coalesce(v->'is_full_surah','false'::jsonb)) ORDER BY n)
      INTO actual FROM jsonb_array_elements(m->'segments') WITH ORDINALITY AS items(v,n);
    IF expected IS DISTINCT FROM actual OR required_type IS DISTINCT FROM m->>'recitation_type'
      OR required_mode IS DISTINCT FROM m->>'selection_mode' THEN RAISE EXCEPTION 'INVALID_PORTION'; END IF;
  END IF;

  SELECT cached_storage_bytes INTO STRICT used FROM ops_heartbeat WHERE id = 1 FOR UPDATE;
  SELECT count(*) FILTER (WHERE u.student_id = i.student_id),
    coalesce(sum(greatest(10485760 - coalesce((o.metadata->>'size')::bigint,0),0)),0)
    INTO outstanding, reserved FROM upload_intents u LEFT JOIN storage.objects o
      ON o.bucket_id = 'recitations' AND o.name = u.storage_path
    WHERE u.status = 'uploading' AND u.expires_at > now()
      AND u.client_submission_id <> i.client_submission_id;
  SELECT greatest(used,coalesce(sum((metadata->>'size')::bigint),0)) INTO used
    FROM storage.objects WHERE bucket_id = 'recitations';
  IF NOT EXISTS (SELECT FROM storage.objects WHERE bucket_id = 'recitations' AND name = i.storage_path)
    THEN reserved := reserved + 10485760; END IF;
  IF used * 100 >= q.storage_limit_bytes * q.circuit_breaker_pct
    OR (used + reserved) * 100 > q.storage_limit_bytes * q.circuit_breaker_pct
    THEN RAISE EXCEPTION 'STORAGE_CIRCUIT_BREAKER'; END IF;
  SELECT count(*) FILTER (WHERE submitted_at >= date_trunc('day',now(),'UTC')),
    count(*) FILTER (WHERE submitted_at >= now() - interval '30 days'),
    count(*) FILTER (WHERE status IN ('submitted','in_review'))
    INTO daily, monthly, pending FROM recitation_submissions
    WHERE student_id = i.student_id
      AND submission_mode = 'audio_recording'
      AND status NOT IN ('withdrawn','cancelled');
  IF daily + outstanding >= q.max_submissions_per_day THEN RAISE EXCEPTION 'QUOTA_DAILY'; END IF;
  IF monthly + outstanding >= q.max_submissions_per_30d THEN RAISE EXCEPTION 'QUOTA_MONTHLY'; END IF;
  IF pending + outstanding >= q.max_pending_submissions THEN RAISE EXCEPTION 'QUOTA_PENDING'; END IF;
  RETURN attempt;
END $$;

-- 6. New RPC: atomically create and publish a live/phone-call evaluation.
CREATE FUNCTION public.rpc_publish_live_evaluation(
  p_client_submission_id uuid,
  p_student_id uuid,
  p_recitation_type text,
  p_selection_mode text,
  p_selection_meta jsonb,
  p_segments jsonb,
  p_outcome text,
  p_mem_score numeric DEFAULT NULL,
  p_tajweed_score numeric DEFAULT NULL,
  p_fluency_score numeric DEFAULT NULL,
  p_accuracy_score numeric DEFAULT NULL,
  p_general_notes text DEFAULT NULL,
  p_notes jsonb DEFAULT '[]'
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  teacher uuid := auth.uid();
  active_link uuid;
  existing_sub public.recitation_submissions;
  existing_eval public.recitation_evaluations;
  s public.recitation_submissions;
  e public.recitation_evaluations;
  score numeric;
  note record;
  event_type text;
BEGIN
  IF teacher IS NULL OR NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = teacher AND is_teacher) THEN
    RAISE insufficient_privilege USING MESSAGE = 'ACCESS_DENIED';
  END IF;
  IF p_client_submission_id IS NULL THEN
    RAISE EXCEPTION 'INVALID_REQUEST';
  END IF;
  IF teacher = p_student_id THEN
    RAISE EXCEPTION 'SELF_LINK_FORBIDDEN';
  END IF;

  PERFORM pg_advisory_xact_lock(hashtextextended(p_client_submission_id::text, 0));

  -- Idempotency check for retried publish requests.
  SELECT * INTO existing_sub FROM public.recitation_submissions
  WHERE client_submission_id = p_client_submission_id;
  IF FOUND THEN
    IF existing_sub.teacher_id IS DISTINCT FROM teacher
      OR existing_sub.student_id IS DISTINCT FROM p_student_id
      OR existing_sub.submission_mode <> 'live_call' THEN
      RAISE EXCEPTION 'INTENT_CONFLICT';
    END IF;
    SELECT * INTO existing_eval FROM public.recitation_evaluations
    WHERE submission_id = existing_sub.id;
    RETURN jsonb_build_object(
      'submission_id', existing_sub.id,
      'evaluation_id', existing_eval.id,
      'edit_version', existing_eval.edit_version,
      'published_at', existing_eval.published_at
    );
  END IF;

  SELECT l.id INTO active_link
  FROM public.teacher_student_links l
  JOIN public.profiles sp ON sp.id = l.student_id
  WHERE l.teacher_id = teacher
    AND l.student_id = p_student_id
    AND l.status = 'active'
    AND sp.is_student
  FOR SHARE OF l;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'NO_ACTIVE_LINK';
  END IF;

  IF p_recitation_type IS NULL OR p_recitation_type NOT IN ('new_memorization', 'revision') THEN
    RAISE EXCEPTION 'INVALID_PORTION';
  END IF;
  PERFORM private.validate_portion(p_selection_mode, p_selection_meta, p_segments);

  IF p_outcome IS NULL OR p_outcome NOT IN ('اجتاز', 'يُعاد') THEN
    RAISE EXCEPTION 'INVALID_OUTCOME';
  END IF;
  IF num_nonnulls(p_mem_score, p_tajweed_score, p_fluency_score, p_accuracy_score) NOT IN (0, 4)
    OR EXISTS (
      SELECT FROM unnest(ARRAY[p_mem_score, p_tajweed_score, p_fluency_score, p_accuracy_score]) AS scores(value)
      WHERE value NOT BETWEEN 0 AND 10 OR value <> round(value, 1)
    ) THEN
    RAISE EXCEPTION 'INVALID_SCORES';
  END IF;
  score := round((p_mem_score + p_tajweed_score + p_fluency_score + p_accuracy_score) / 4.0, 1);

  IF char_length(p_general_notes) > 2000 THEN
    RAISE EXCEPTION 'INVALID_GENERAL_NOTES';
  END IF;
  IF jsonb_typeof(p_notes) IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'INVALID_TIMESTAMP_NOTE';
  END IF;

  INSERT INTO public.recitation_submissions (
    client_submission_id, link_id, teacher_id, student_id,
    submission_mode, recitation_type, selection_mode,
    from_page, to_page, juz_number, from_quarter, to_quarter,
    portion_label_ar, status,
    audio_storage_path, audio_size_bytes, audio_duration_sec,
    audio_status, audio_expires_at,
    submitted_at, evaluated_at, updated_at
  ) VALUES (
    p_client_submission_id, active_link, teacher, p_student_id,
    'live_call', p_recitation_type, p_selection_mode,
    (p_selection_meta->>'from_page')::smallint,
    (p_selection_meta->>'to_page')::smallint,
    (p_selection_meta->>'juz_number')::smallint,
    (p_selection_meta->>'from_quarter')::smallint,
    (p_selection_meta->>'to_quarter')::smallint,
    p_selection_meta->>'portion_label_ar',
    'evaluated',
    NULL, NULL, NULL,
    'none', NULL,
    now(), now(), now()
  ) RETURNING * INTO s;

  INSERT INTO public.recitation_submission_segments (
    submission_id, segment_order, surah_id, from_ayah, to_ayah, is_full_surah
  )
  SELECT s.id, pos,
         (seg->>'surah_id')::smallint,
         (seg->>'from_ayah')::smallint,
         (seg->>'to_ayah')::smallint,
         (seg->>'is_full_surah')::boolean
  FROM jsonb_array_elements(p_segments) WITH ORDINALITY AS e(seg, pos);

  INSERT INTO public.recitation_evaluations (
    submission_id, teacher_id, student_id, status, recitation_outcome,
    memorization_score, tajweed_score, fluency_score, accuracy_score, final_score,
    general_notes, edit_version, published_at,
    feedback_audio_status
  ) VALUES (
    s.id, teacher, p_student_id, 'published', p_outcome,
    p_mem_score, p_tajweed_score, p_fluency_score, p_accuracy_score, score,
    nullif(btrim(p_general_notes), ''), 1, now(),
    'none'
  ) RETURNING * INTO e;

  BEGIN
    FOR note IN SELECT * FROM jsonb_to_recordset(p_notes)
      AS n(timestamp_ms integer, note_text text, surah_id smallint, ayah_number smallint, category text)
    LOOP
      IF note.timestamp_ms IS NOT NULL
        OR note.note_text IS NULL OR char_length(trim(note.note_text)) NOT BETWEEN 1 AND 500
        OR note.category NOT IN ('تجويد', 'حفظ', 'طلاقة', 'تشكيل', 'عام')
        OR ((note.surah_id IS NOT NULL OR note.ayah_number IS NOT NULL) AND NOT EXISTS (
          SELECT FROM public.recitation_submission_segments seg
          WHERE seg.submission_id = s.id
            AND seg.surah_id = note.surah_id
            AND note.ayah_number BETWEEN seg.from_ayah AND seg.to_ayah
        )) THEN
        RAISE EXCEPTION 'INVALID_TIMESTAMP_NOTE';
      END IF;
      INSERT INTO public.evaluation_timestamp_notes
        (evaluation_id, timestamp_ms, note_text, surah_id, ayah_number, category)
        VALUES (e.id, NULL, trim(note.note_text), note.surah_id, note.ayah_number, note.category);
    END LOOP;
  EXCEPTION WHEN data_exception OR check_violation THEN
    RAISE EXCEPTION 'INVALID_TIMESTAMP_NOTE';
  END;

  event_type := CASE WHEN p_outcome = 'اجتاز' THEN 'evaluation_published' ELSE 'retake_requested' END;
  INSERT INTO public.notifications (recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key)
  VALUES (
    p_student_id,
    event_type,
    CASE WHEN p_outcome = 'اجتاز' THEN 'تم نشر تقييم المكالمة' ELSE 'طلب إعادة التسميع' END,
    'افتح التقييم للاطلاع على تفاصيل تقييم المكالمة والملاحظات.',
    'evaluation',
    e.id,
    event_type || ':' || e.id || ':1'
  );

  RETURN jsonb_build_object(
    'submission_id', s.id,
    'evaluation_id', e.id,
    'edit_version', e.edit_version,
    'published_at', e.published_at
  );
END;
$$;

REVOKE ALL ON FUNCTION public.rpc_publish_live_evaluation(
  uuid, uuid, text, text, jsonb, jsonb, text,
  numeric, numeric, numeric, numeric, text, jsonb
) FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION public.rpc_publish_live_evaluation(
  uuid, uuid, text, text, jsonb, jsonb, text,
  numeric, numeric, numeric, numeric, text, jsonb
) TO authenticated;

-- 7. Keep account deletion / link termination safe when live_call rows exist
-- (preserve audio_status = 'none' and never enqueue NULL audio_storage_path).
CREATE OR REPLACE FUNCTION public.internal_lifecycle(p_actor uuid, p_action text, p_target uuid)
RETURNS text[] LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  s recitation_submissions;
  closing boolean := p_action = 'delete_cloud_account';
  paths text[];
BEGIN
  IF p_actor IS NULL THEN RAISE EXCEPTION 'ACCESS_DENIED'; END IF;
  IF p_action = 'withdraw_submission' THEN
    PERFORM 1 FROM teacher_student_links l JOIN recitation_submissions r ON r.link_id = l.id
      WHERE r.id = p_target AND r.student_id = p_actor FOR SHARE OF l;
    SELECT * INTO s FROM recitation_submissions WHERE id = p_target AND student_id = p_actor FOR UPDATE;
    IF NOT FOUND OR (s.status <> 'submitted' AND NOT (s.status = 'withdrawn' AND EXISTS
        (SELECT FROM private.audio_deletions WHERE path = s.audio_storage_path AND checked_at IS NULL)))
      THEN RAISE EXCEPTION 'ALREADY_IN_REVIEW'; END IF;
    IF s.status = 'submitted' THEN
      UPDATE recitation_submissions SET status = 'withdrawn', audio_status = 'deleted', updated_at = now()
        WHERE id = s.id;
      PERFORM private.restore_assignment(s);
    END IF;
    paths := CASE WHEN s.audio_storage_path IS NOT NULL THEN ARRAY[s.audio_storage_path] ELSE ARRAY[]::text[] END;
  ELSIF closing OR p_action = 'terminate_link' THEN
    IF closing THEN
      PERFORM 1 FROM profiles WHERE id = p_actor FOR UPDATE;
      IF NOT FOUND THEN RAISE EXCEPTION 'ACCESS_DENIED'; END IF;
      INSERT INTO private.closing_accounts VALUES (p_actor) ON CONFLICT DO NOTHING;
      DELETE FROM device_tokens WHERE user_id = p_actor;
    END IF;
    PERFORM 1 FROM teacher_student_links WHERE p_actor IN (student_id,teacher_id)
      AND (closing OR (id = p_target AND (status = 'active' OR (status = 'ended' AND ended_by = p_actor))))
      ORDER BY id FOR UPDATE;
    IF NOT closing AND NOT FOUND THEN RAISE EXCEPTION 'ACCESS_DENIED'; END IF;

    WITH ended AS (
      UPDATE teacher_student_links SET status = 'ended', ended_at = now(), ended_by = p_actor
        WHERE status = 'active' AND p_actor IN (student_id,teacher_id) AND (closing OR id = p_target)
        RETURNING *
    )
    INSERT INTO notifications(recipient_id,type,title_ar,body_ar,entity_type,entity_id,dedupe_key)
      SELECT CASE WHEN student_id = p_actor THEN teacher_id ELSE student_id END,
        'relationship_ended','انتهاء الارتباط','انتهى ارتباط التسميع.','link',id,'ended:' || id FROM ended;
    UPDATE recitation_assignments SET status = 'cancelled', updated_at = now()
      WHERE p_actor IN (student_id,teacher_id) AND (closing OR link_id = p_target)
        AND status IN ('assigned','submitted','needs_repeat');
    UPDATE recitation_submissions SET
      audio_status = CASE WHEN submission_mode = 'audio_recording' THEN 'deleted' ELSE audio_status END,
      updated_at = now(),
      status = CASE WHEN status IN ('submitted','in_review') THEN 'cancelled' ELSE status END
      WHERE p_actor IN (student_id,teacher_id) AND (closing OR link_id = p_target)
        AND (closing OR status IN ('submitted','in_review'));
    UPDATE upload_intents SET status = 'failed'
      WHERE p_actor IN (student_id,teacher_id) AND (closing OR link_id = p_target) AND status = 'uploading';
    paths := ARRAY(
      SELECT audio_storage_path FROM recitation_submissions WHERE p_actor IN (student_id,teacher_id)
        AND audio_storage_path IS NOT NULL
        AND (closing OR (link_id = p_target AND status = 'cancelled'))
      UNION SELECT storage_path FROM upload_intents WHERE p_actor IN (student_id,teacher_id)
        AND (closing OR (link_id = p_target AND status <> 'completed'))
      UNION SELECT name FROM storage.objects WHERE closing AND bucket_id = 'recitations'
        AND split_part(name,'/',1) = p_actor::text
    );
  ELSE RAISE EXCEPTION 'INVALID_REQUEST';
  END IF;
  INSERT INTO private.audio_deletions(path)
    SELECT DISTINCT p FROM unnest(paths) AS p WHERE p IS NOT NULL ORDER BY 1
    ON CONFLICT (path) DO NOTHING;
  RETURN paths;
END $$;
