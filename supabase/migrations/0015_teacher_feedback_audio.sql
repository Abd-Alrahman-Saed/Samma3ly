-- Teacher optional voice feedback on recitation evaluations.
-- Preserves ADR-007 2-phase M4A validation, Forced RLS, storage circuit breaker,
-- and 14-day post-publication audio retention.

ALTER TABLE public.recitation_evaluations
  ADD COLUMN feedback_audio_storage_path text NULL,
  ADD COLUMN feedback_audio_size_bytes integer NULL
    CHECK (feedback_audio_size_bytes IS NULL OR feedback_audio_size_bytes BETWEEN 1 AND 5242880),
  ADD COLUMN feedback_audio_duration_sec integer NULL
    CHECK (feedback_audio_duration_sec IS NULL OR feedback_audio_duration_sec BETWEEN 2 AND 300),
  ADD COLUMN feedback_audio_status text NOT NULL DEFAULT 'none'
    CHECK (feedback_audio_status IN ('none', 'available', 'expired', 'deleted')),
  ADD COLUMN feedback_audio_expires_at timestamptz NULL,
  ADD CONSTRAINT chk_eval_feedback_audio_consistency CHECK (
    (feedback_audio_status = 'none'
      AND feedback_audio_storage_path IS NULL
      AND feedback_audio_size_bytes IS NULL
      AND feedback_audio_duration_sec IS NULL
      AND feedback_audio_expires_at IS NULL)
    OR (feedback_audio_status IN ('available', 'expired', 'deleted')
      AND feedback_audio_storage_path IS NOT NULL
      AND feedback_audio_size_bytes IS NOT NULL
      AND feedback_audio_duration_sec IS NOT NULL
      AND feedback_audio_expires_at IS NOT NULL)
  );

CREATE INDEX idx_evals_feedback_retention
  ON public.recitation_evaluations (feedback_audio_status, feedback_audio_expires_at)
  WHERE feedback_audio_status = 'available';

-- Edge Functions (get-audio-url) query recitation_evaluations over PostgREST as service_role.
GRANT SELECT ON public.recitation_evaluations TO service_role;

-- Staging table for 2-phase verified teacher voice feedback uploads & 24h orphan cleanup.
CREATE TABLE public.feedback_upload_intents (
  client_feedback_id  uuid PRIMARY KEY,
  submission_id       uuid NOT NULL REFERENCES public.recitation_submissions(id) ON DELETE CASCADE,
  teacher_id          uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  student_id          uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  link_id             uuid NOT NULL REFERENCES public.teacher_student_links(id) ON DELETE CASCADE,
  storage_path        text NOT NULL UNIQUE,
  expected_size_bytes integer NOT NULL CHECK (expected_size_bytes BETWEEN 1 AND 5242880),
  duration_sec        integer NOT NULL CHECK (duration_sec BETWEEN 2 AND 300),
  status              text NOT NULL DEFAULT 'uploading'
                        CHECK (status IN ('uploading', 'verified', 'attached', 'expired', 'failed')),
  created_at          timestamptz NOT NULL DEFAULT now(),
  expires_at          timestamptz NOT NULL DEFAULT (now() + interval '24 hours'),
  CONSTRAINT chk_feedback_intent_no_self CHECK (teacher_id <> student_id)
);

CREATE INDEX idx_feedback_intents_orphan
  ON public.feedback_upload_intents (status, expires_at)
  WHERE status IN ('uploading', 'verified');

REVOKE ALL ON public.feedback_upload_intents FROM PUBLIC, anon, authenticated;
ALTER TABLE public.feedback_upload_intents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.feedback_upload_intents FORCE ROW LEVEL SECURITY;
GRANT SELECT ON public.feedback_upload_intents TO authenticated;

DROP POLICY IF EXISTS recitation_feedback_upload_intents_select ON public.feedback_upload_intents;
CREATE POLICY recitation_feedback_upload_intents_select ON public.feedback_upload_intents
  FOR SELECT TO authenticated
  USING (teacher_id = (SELECT auth.uid()));

-- Service-only 2-phase feedback upload preparation (mirrors internal_prepare_upload).
CREATE FUNCTION public.internal_prepare_feedback_upload(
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
  IF s.status NOT IN ('submitted', 'in_review', 'evaluated') THEN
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

-- Snapshot or quarantine a staged feedback audio object (mirrors internal_upload_object).
CREATE FUNCTION public.internal_feedback_upload_object(
  p_teacher_id uuid,
  p_client_feedback_id uuid,
  p_reject_version text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  i feedback_upload_intents;
  obj storage.objects;
BEGIN
  SELECT * INTO i FROM public.feedback_upload_intents
  WHERE teacher_id = p_teacher_id AND client_feedback_id = p_client_feedback_id
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'INTENT_NOT_FOUND';
  END IF;
  IF i.status IN ('verified', 'attached') THEN
    RETURN jsonb_build_object(
      'client_feedback_id', i.client_feedback_id,
      'already_verified', true,
      'storage_path', i.storage_path,
      'size_bytes', i.expected_size_bytes,
      'duration_sec', i.duration_sec
    );
  END IF;
  IF i.status NOT IN ('uploading', 'failed')
    OR (i.status = 'uploading' AND i.expires_at <= now()) THEN
    RAISE EXCEPTION 'INTENT_NOT_FOUND';
  END IF;

  SELECT * INTO obj FROM storage.objects
  WHERE bucket_id = 'recitations' AND name = i.storage_path FOR UPDATE;
  IF NOT FOUND OR obj.version IS NULL THEN
    RAISE EXCEPTION 'OBJECT_NOT_FOUND';
  END IF;
  IF p_reject_version IS NOT NULL THEN
    IF p_reject_version <> obj.version THEN
      RAISE EXCEPTION 'OBJECT_CHANGED';
    END IF;
    UPDATE public.feedback_upload_intents
      SET status = 'failed'
      WHERE client_feedback_id = p_client_feedback_id;
  END IF;

  RETURN jsonb_build_object(
    'storage_path', i.storage_path,
    'version', obj.version,
    'cleanup_required', i.status = 'failed',
    'size', (obj.metadata->>'size')::bigint,
    'expected', i.expected_size_bytes
  );
END $$;

-- Mark feedback upload verified after M4A magic-byte inspection.
CREATE FUNCTION public.internal_verify_feedback_upload(
  p_teacher_id uuid,
  p_client_feedback_id uuid,
  p_actual_size_bytes integer,
  p_object_version text
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  i feedback_upload_intents;
BEGIN
  SELECT * INTO i FROM public.feedback_upload_intents
  WHERE client_feedback_id = p_client_feedback_id AND teacher_id = p_teacher_id
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'INTENT_NOT_FOUND';
  END IF;
  IF i.status IN ('verified', 'attached') THEN
    RETURN jsonb_build_object(
      'client_feedback_id', i.client_feedback_id,
      'already_verified', true,
      'storage_path', i.storage_path,
      'size_bytes', i.expected_size_bytes,
      'duration_sec', i.duration_sec
    );
  END IF;
  IF i.status <> 'uploading' OR i.expires_at <= now() THEN
    RAISE EXCEPTION 'INTENT_NOT_FOUND';
  END IF;

  PERFORM 1 FROM public.teacher_student_links l
  WHERE l.id = i.link_id AND l.teacher_id = p_teacher_id AND l.student_id = i.student_id
    AND l.status = 'active' FOR SHARE OF l;
  IF NOT FOUND THEN
    RAISE insufficient_privilege USING MESSAGE = 'ACCESS_DENIED';
  END IF;

  PERFORM 1 FROM storage.objects
  WHERE bucket_id = 'recitations' AND name = i.storage_path
    AND version = p_object_version
    AND (metadata->>'size')::bigint = p_actual_size_bytes
    AND p_actual_size_bytes = i.expected_size_bytes
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'OBJECT_CHANGED';
  END IF;

  UPDATE public.feedback_upload_intents
    SET status = 'verified'
    WHERE client_feedback_id = i.client_feedback_id;

  PERFORM public.internal_recompute_storage_bytes();

  RETURN jsonb_build_object(
    'client_feedback_id', i.client_feedback_id,
    'already_verified', false,
    'storage_path', i.storage_path,
    'size_bytes', p_actual_size_bytes,
    'duration_sec', i.duration_sec
  );
END $$;

REVOKE ALL ON FUNCTION
  public.internal_prepare_feedback_upload(uuid, uuid, uuid, integer, integer),
  public.internal_feedback_upload_object(uuid, uuid, text),
  public.internal_verify_feedback_upload(uuid, uuid, integer, text)
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION
  public.internal_prepare_feedback_upload(uuid, uuid, uuid, integer, integer),
  public.internal_feedback_upload_object(uuid, uuid, text),
  public.internal_verify_feedback_upload(uuid, uuid, integer, text)
TO service_role;

-- Replace save_evaluation / rpc_publish_evaluation / rpc_edit_published_evaluation
-- with backwards-compatible optional feedback audio parameters.
DROP FUNCTION public.rpc_publish_evaluation(uuid, text, numeric, numeric, numeric, numeric, text, jsonb);
DROP FUNCTION public.rpc_edit_published_evaluation(uuid, integer, text, numeric, numeric, numeric, numeric, text, jsonb);
DROP FUNCTION private.save_evaluation(uuid, uuid, integer, text, numeric, numeric, numeric, numeric, text, jsonb);

CREATE FUNCTION private.save_evaluation(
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
  ELSIF s.status NOT IN ('submitted','in_review') OR s.audio_status <> 'available'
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
      IF note.timestamp_ms IS NULL OR note.timestamp_ms NOT BETWEEN 0 AND s.audio_duration_sec * 1000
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
        VALUES (e.id, note.timestamp_ms, note.note_text, note.surah_id, note.ayah_number, note.category);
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

CREATE FUNCTION public.rpc_publish_evaluation(
  p_submission_id uuid, p_outcome text, p_mem_score numeric DEFAULT NULL,
  p_tajweed_score numeric DEFAULT NULL, p_fluency_score numeric DEFAULT NULL,
  p_accuracy_score numeric DEFAULT NULL, p_general_notes text DEFAULT NULL,
  p_timestamp_notes jsonb DEFAULT '[]',
  p_feedback_intent_id uuid DEFAULT NULL
) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
  RETURN private.save_evaluation(p_submission_id, NULL, NULL, p_outcome, p_mem_score,
    p_tajweed_score, p_fluency_score, p_accuracy_score, p_general_notes, p_timestamp_notes,
    p_feedback_intent_id, false);
END;
$$;

CREATE FUNCTION public.rpc_edit_published_evaluation(
  p_evaluation_id uuid, p_expected_version integer, p_outcome text, p_mem_score numeric DEFAULT NULL,
  p_tajweed_score numeric DEFAULT NULL, p_fluency_score numeric DEFAULT NULL,
  p_accuracy_score numeric DEFAULT NULL, p_general_notes text DEFAULT NULL,
  p_timestamp_notes jsonb DEFAULT '[]',
  p_feedback_intent_id uuid DEFAULT NULL,
  p_remove_feedback_audio boolean DEFAULT false
) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  target uuid;
BEGIN
  SELECT submission_id INTO target FROM public.recitation_evaluations
    WHERE id = p_evaluation_id AND teacher_id = auth.uid();
  IF NOT FOUND THEN
    RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN';
  END IF;
  RETURN private.save_evaluation(target, p_evaluation_id, p_expected_version, p_outcome, p_mem_score,
    p_tajweed_score, p_fluency_score, p_accuracy_score, p_general_notes, p_timestamp_notes,
    p_feedback_intent_id, p_remove_feedback_audio);
END;
$$;

REVOKE ALL ON FUNCTION private.save_evaluation(uuid,uuid,integer,text,numeric,numeric,numeric,numeric,text,jsonb,uuid,boolean)
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.rpc_publish_evaluation(uuid,text,numeric,numeric,numeric,numeric,text,jsonb,uuid)
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.rpc_edit_published_evaluation(uuid,integer,text,numeric,numeric,numeric,numeric,text,jsonb,uuid,boolean)
  FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.rpc_publish_evaluation(uuid,text,numeric,numeric,numeric,numeric,text,jsonb,uuid)
  TO authenticated;
GRANT EXECUTE ON FUNCTION public.rpc_edit_published_evaluation(uuid,integer,text,numeric,numeric,numeric,numeric,text,jsonb,uuid,boolean)
  TO authenticated;

-- Update retention sweep to expire 14d feedback audio, clean orphaned feedback intents,
-- and protect live feedback audio objects from aged_orphans cleanup.
CREATE OR REPLACE FUNCTION public.internal_retention_plan(p_batch_limit integer DEFAULT 50)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  lim integer := LEAST(GREATEST(coalesce(p_batch_limit, 50), 1), 100);
  cfg quota_config;
  s recitation_submissions;
  ev recitation_evaluations;
  evaluated_expired integer := 0;
  feedback_expired integer := 0;
  unevaluated_expired integer := 0;
  reminders_sent integer := 0;
  orphans_queued integer := 0;
  age_days double precision;
  pending_paths text[];
BEGIN
  SELECT * INTO cfg FROM quota_config WHERE id = 1;

  -- 1. Expire audio for evaluated submissions past retention (14d), preserving all text.
  FOR s IN
    SELECT * FROM recitation_submissions
    WHERE status = 'evaluated'
      AND audio_status = 'available'
      AND audio_expires_at <= now()
    ORDER BY audio_expires_at ASC
    LIMIT lim
    FOR UPDATE SKIP LOCKED
  LOOP
    UPDATE recitation_submissions
      SET audio_status = 'expired', updated_at = now()
      WHERE id = s.id;
    INSERT INTO private.audio_deletions(path) VALUES (s.audio_storage_path)
      ON CONFLICT (path) DO NOTHING;
    evaluated_expired := evaluated_expired + 1;
  END LOOP;

  -- 1b. Expire teacher voice feedback audio past retention (14d), preserving evaluation text.
  FOR ev IN
    SELECT * FROM recitation_evaluations
    WHERE feedback_audio_status = 'available'
      AND feedback_audio_expires_at <= now()
    ORDER BY feedback_audio_expires_at ASC
    LIMIT lim
    FOR UPDATE SKIP LOCKED
  LOOP
    UPDATE recitation_evaluations
      SET feedback_audio_status = 'expired', updated_at = now()
      WHERE id = ev.id;
    INSERT INTO private.audio_deletions(path) VALUES (ev.feedback_audio_storage_path)
      ON CONFLICT (path) DO NOTHING;
    feedback_expired := feedback_expired + 1;
  END LOOP;

  -- 2. Expire unevaluated submissions past retention (60d), restore assignments, notify both parties.
  FOR s IN
    SELECT * FROM recitation_submissions
    WHERE status IN ('submitted', 'in_review')
      AND audio_status = 'available'
      AND audio_expires_at <= now()
    ORDER BY audio_expires_at ASC
    LIMIT lim
    FOR UPDATE SKIP LOCKED
  LOOP
    UPDATE recitation_submissions
      SET status = 'expired', audio_status = 'expired', updated_at = now()
      WHERE id = s.id;
    PERFORM private.restore_assignment(s);
    INSERT INTO private.audio_deletions(path) VALUES (s.audio_storage_path)
      ON CONFLICT (path) DO NOTHING;
    INSERT INTO notifications(recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key)
      VALUES
        (s.student_id, 'audio_expiry_warning', 'انتهت صلاحية التسجيل الصوتي',
         'انتهت صلاحية تسجيلك الصوتي لمرور المدة دون تقييم.', 'submission', s.id,
         'audio_expired:' || s.id || ':' || s.student_id),
        (s.teacher_id, 'audio_expiry_warning', 'انتهت صلاحية تسجيل صوتي',
         'انتهت صلاحية تسجيل طالب لمرور المدة دون تقييم.', 'submission', s.id,
         'audio_expired:' || s.id || ':' || s.teacher_id)
      ON CONFLICT (dedupe_key) DO NOTHING;
    unevaluated_expired := unevaluated_expired + 1;
  END LOOP;

  -- 3. Idempotent day 7, 14, and 45 reminders for pending unevaluated submissions.
  FOR s IN
    SELECT * FROM recitation_submissions
    WHERE status IN ('submitted', 'in_review')
      AND audio_status = 'available'
      AND audio_expires_at > now()
      AND (
        (reminder_stage < 45 AND submitted_at <= now() - interval '45 days')
        OR (reminder_stage < 14 AND submitted_at <= now() - interval '14 days')
        OR (reminder_stage < 7 AND submitted_at <= now() - interval '7 days')
      )
    ORDER BY submitted_at ASC
    LIMIT lim
    FOR UPDATE SKIP LOCKED
  LOOP
    age_days := extract(epoch FROM (now() - s.submitted_at)) / 86400.0;
    IF age_days >= 45 AND s.reminder_stage < 45 THEN
      UPDATE recitation_submissions SET reminder_stage = 45, updated_at = now() WHERE id = s.id;
      INSERT INTO notifications(recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key)
        VALUES
          (s.student_id, 'audio_expiry_warning', 'تنبيه: اقترب انتهاء صلاحية تسجيل صوتي',
           'سيتم حذف التسجيل الصوتي خلال 15 يوماً إذا لم يُقيّم.', 'submission', s.id,
           'expiry_warn_45:' || s.id || ':' || s.student_id),
          (s.teacher_id, 'audio_expiry_warning', 'تنبيه: اقترب انتهاء صلاحية تسجيل صوتي',
           'سيتم حذف تسجيل طالب خلال 15 يوماً إذا لم يُقيّم.', 'submission', s.id,
           'expiry_warn_45:' || s.id || ':' || s.teacher_id)
        ON CONFLICT (dedupe_key) DO NOTHING;
      reminders_sent := reminders_sent + 1;
    ELSIF age_days >= 14 AND s.reminder_stage < 14 THEN
      UPDATE recitation_submissions SET reminder_stage = 14, updated_at = now() WHERE id = s.id;
      INSERT INTO notifications(recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key)
        VALUES
          (s.teacher_id, 'pending_review_reminder', 'لديك تسميعات بانتظار التقييم',
           'مضى 14 يوماً على تسميع بانتظار المراجعة.', 'submission', s.id,
           'pending_rem_14:' || s.id)
        ON CONFLICT (dedupe_key) DO NOTHING;
      reminders_sent := reminders_sent + 1;
    ELSIF age_days >= 7 AND s.reminder_stage < 7 THEN
      UPDATE recitation_submissions SET reminder_stage = 7, updated_at = now() WHERE id = s.id;
      INSERT INTO notifications(recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key)
        VALUES
          (s.teacher_id, 'pending_review_reminder', 'لديك تسميعات بانتظار التقييم',
           'مضى 7 أيام على تسميع بانتظار المراجعة.', 'submission', s.id,
           'pending_rem_7:' || s.id)
        ON CONFLICT (dedupe_key) DO NOTHING;
      reminders_sent := reminders_sent + 1;
    END IF;
  END LOOP;

  -- 4. Expire 24h orphaned upload intents, failed intents, and aged unreferenced Storage objects.
  WITH expired_intents AS (
    SELECT client_submission_id, storage_path, status
    FROM upload_intents
    WHERE (status = 'uploading' AND expires_at <= now())
       OR (status = 'failed'
           AND EXISTS (
             SELECT 1 FROM storage.objects o
             WHERE o.bucket_id = 'recitations' AND o.name = upload_intents.storage_path
           )
           AND NOT EXISTS (
             SELECT 1 FROM private.audio_deletions d
             WHERE d.path = upload_intents.storage_path AND d.checked_at IS NULL
           ))
    ORDER BY created_at ASC
    LIMIT lim
    FOR UPDATE SKIP LOCKED
  ),
  marked AS (
    UPDATE upload_intents u
      SET status = 'expired'
      FROM expired_intents e
      WHERE u.client_submission_id = e.client_submission_id
        AND u.status = 'uploading'
      RETURNING u.storage_path
  ),
  queued_intents AS (
    INSERT INTO private.audio_deletions(path)
      SELECT DISTINCT storage_path FROM expired_intents
      WHERE EXISTS (
        SELECT 1 FROM storage.objects o
        WHERE o.bucket_id = 'recitations' AND o.name = expired_intents.storage_path
      )
    ON CONFLICT (path) DO NOTHING
    RETURNING path
  )
  SELECT count(*) INTO orphans_queued FROM queued_intents;

  -- 4b. Expire 24h orphaned teacher feedback upload intents & failed intents.
  WITH expired_fb_intents AS (
    SELECT client_feedback_id, storage_path, status
    FROM feedback_upload_intents
    WHERE (status IN ('uploading', 'verified') AND expires_at <= now())
       OR (status = 'failed'
           AND EXISTS (
             SELECT 1 FROM storage.objects o
             WHERE o.bucket_id = 'recitations' AND o.name = feedback_upload_intents.storage_path
           )
           AND NOT EXISTS (
             SELECT 1 FROM private.audio_deletions d
             WHERE d.path = feedback_upload_intents.storage_path AND d.checked_at IS NULL
           ))
    ORDER BY created_at ASC
    LIMIT lim
    FOR UPDATE SKIP LOCKED
  ),
  marked_fb AS (
    UPDATE feedback_upload_intents fi
      SET status = 'expired'
      FROM expired_fb_intents e
      WHERE fi.client_feedback_id = e.client_feedback_id
        AND fi.status IN ('uploading', 'verified')
      RETURNING fi.storage_path
  ),
  queued_fb_intents AS (
    INSERT INTO private.audio_deletions(path)
      SELECT DISTINCT storage_path FROM expired_fb_intents
      WHERE EXISTS (
        SELECT 1 FROM storage.objects o
        WHERE o.bucket_id = 'recitations' AND o.name = expired_fb_intents.storage_path
      )
    ON CONFLICT (path) DO NOTHING
    RETURNING path
  )
  SELECT orphans_queued + count(*) INTO orphans_queued FROM queued_fb_intents;

  WITH aged_orphans AS (
    SELECT o.name
    FROM storage.objects o
    WHERE o.bucket_id = 'recitations'
      AND o.created_at <= now() - make_interval(hours => cfg.orphan_retention_hours)
      AND NOT EXISTS (
        SELECT 1 FROM recitation_submissions rs
        WHERE rs.audio_storage_path = o.name AND rs.audio_status = 'available'
      )
      AND NOT EXISTS (
        SELECT 1 FROM recitation_evaluations re
        WHERE re.feedback_audio_storage_path = o.name AND re.feedback_audio_status = 'available'
      )
      AND NOT EXISTS (
        SELECT 1 FROM upload_intents ui
        WHERE ui.storage_path = o.name AND ui.status = 'uploading' AND ui.expires_at > now()
      )
      AND NOT EXISTS (
        SELECT 1 FROM feedback_upload_intents fi
        WHERE fi.storage_path = o.name AND fi.status IN ('uploading', 'verified') AND fi.expires_at > now()
      )
      AND NOT EXISTS (
        SELECT 1 FROM private.audio_deletions d
        WHERE d.path = o.name AND d.checked_at IS NULL
      )
    ORDER BY o.created_at ASC
    LIMIT lim
  ),
  queued_orphans AS (
    INSERT INTO private.audio_deletions(path)
      SELECT name FROM aged_orphans
    ON CONFLICT (path) DO NOTHING
    RETURNING path
  )
  SELECT orphans_queued + count(*) INTO orphans_queued FROM queued_orphans;

  -- 5. Return bounded batch of unconfirmed deletions (new + retries from previous runs).
  SELECT coalesce(array_agg(path ORDER BY queued_at ASC), ARRAY[]::text[])
    INTO pending_paths
    FROM (
      SELECT path, queued_at
      FROM private.audio_deletions
      WHERE checked_at IS NULL
      ORDER BY queued_at ASC
      LIMIT lim
    ) q;

  RETURN jsonb_build_object(
    'paths', to_jsonb(pending_paths),
    'evaluated_expired', evaluated_expired,
    'feedback_expired', feedback_expired,
    'unevaluated_expired', unevaluated_expired,
    'reminders_sent', reminders_sent,
    'orphans_queued', orphans_queued
  );
END $$;
