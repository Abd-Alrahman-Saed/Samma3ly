-- 0022_rich_notifications.sql
-- Enrich server-authored Arabic notification titles and bodies across all
-- recitation, assignment, connection, and retention workflows so students see
-- the exact portion (page/surah/quarter) & recitation type, and teachers see
-- the student's display name alongside the portion.
-- Preserves all SECURITY DEFINER, search_path, RLS, and GRANT/REVOKE contracts
-- and strictly excludes scores, evaluation notes, and audio URLs.

-- 1. Private helper for Arabic recitation type label.
CREATE OR REPLACE FUNCTION private.recitation_type_ar(p_type text)
RETURNS text
LANGUAGE sql
IMMUTABLE
SET search_path = public, pg_temp
AS $$
  SELECT CASE p_type
    WHEN 'new_memorization' THEN 'حفظ جديد'
    WHEN 'revision' THEN 'مراجعة'
    ELSE 'تسميع'
  END;
$$;
REVOKE ALL ON FUNCTION private.recitation_type_ar(text) FROM PUBLIC, anon, authenticated;

-- 2. Connection request notification (teacher sees student display_name).
CREATE OR REPLACE FUNCTION private.check_invite(p_code text, p_redeem boolean) RETURNS jsonb
LANGUAGE plpgsql SECURITY INVOKER SET search_path = public, pg_temp AS $$
DECLARE
  actor uuid := auth.uid();
  invite_id uuid;
  teacher uuid;
  teacher_name text;
  student_name text;
  request_id uuid;
  failure text;
BEGIN
  IF actor IS NULL THEN RAISE EXCEPTION 'UNAUTHENTICATED' USING ERRCODE = '42501'; END IF;
  SELECT coalesce(nullif(btrim(display_name), ''), 'طالب') INTO student_name
  FROM public.profiles WHERE id = actor AND is_student FOR NO KEY UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'FORBIDDEN' USING ERRCODE = '42501'; END IF;

  IF (SELECT count(*) FROM public.invite_redeem_attempts
      WHERE user_id = actor AND NOT succeeded AND attempted_at > now() - interval '1 hour') >= 10 THEN
    PERFORM set_config('response.status', '429', true);
    RETURN jsonb_build_object('code', 'RATE_LIMITED');
  END IF;
  IF EXISTS (SELECT 1 FROM public.teacher_student_links
             WHERE student_id = actor AND status IN ('active', 'pending')) THEN
    RETURN jsonb_build_object('code', 'ACTIVE_LINK_EXISTS');
  END IF;

  -- Prevent revocation between the validity check and pending-link insert.
  SELECT c.id, c.teacher_id, p.display_name INTO invite_id, teacher, teacher_name
  FROM public.invite_codes c JOIN public.profiles p ON p.id = c.teacher_id
  WHERE c.code = upper(btrim(p_code)) AND c.revoked_at IS NULL AND p.is_teacher
  FOR SHARE OF c;
  IF NOT FOUND THEN
    failure := 'INVALID_INVITE_CODE';
  ELSIF teacher = actor THEN
    failure := 'SELF_LINK_FORBIDDEN';
  END IF;
  IF failure IS NOT NULL THEN
    INSERT INTO public.invite_redeem_attempts (user_id) VALUES (actor);
    RETURN jsonb_build_object('code', failure);
  END IF;
  IF NOT p_redeem THEN
    RETURN jsonb_build_object('teacher_display_name', teacher_name);
  END IF;

  INSERT INTO public.teacher_student_links (student_id, teacher_id, invite_code_id, status)
  VALUES (actor, teacher, invite_id, 'pending') RETURNING id INTO request_id;
  INSERT INTO public.notifications (recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key)
  VALUES (
    teacher,
    'connection_requested',
    left('طلب انضمام جديد من ' || student_name, 120),
    left('يرغب الطالب ' || student_name || ' في الانضمام لحلقتك. راجع الطلب من قائمة الطلاب.', 300),
    'link',
    request_id,
    'connection_requested:' || request_id
  );
  RETURN jsonb_build_object('link_id', request_id, 'teacher_id', teacher,
                            'teacher_name', teacher_name, 'status', 'pending');
END;
$$;

-- 3. Connection approval/rejection notification (student sees teacher display_name).
CREATE OR REPLACE FUNCTION public.rpc_respond_connection_request(
  p_link_id uuid, p_approve boolean, p_reason text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  actor uuid := auth.uid();
  teacher_name text;
  student uuid;
  result text := CASE WHEN p_approve THEN 'active' ELSE 'rejected' END;
  event text := CASE WHEN p_approve THEN 'connection_approved' ELSE 'connection_rejected' END;
BEGIN
  IF actor IS NULL THEN RAISE EXCEPTION 'UNAUTHENTICATED' USING ERRCODE = '42501'; END IF;
  SELECT coalesce(nullif(btrim(display_name), ''), 'المعلم') INTO teacher_name
  FROM public.profiles WHERE id = actor AND is_teacher;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'FORBIDDEN' USING ERRCODE = '42501';
  END IF;
  IF p_approve IS NULL OR (NOT p_approve AND char_length(p_reason) > 300) THEN
    RAISE EXCEPTION 'INVALID_RESPONSE';
  END IF;

  SELECT student_id INTO student FROM public.teacher_student_links
  WHERE id = p_link_id AND teacher_id = actor AND status = 'pending' FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'REQUEST_NOT_PENDING'; END IF;
  IF p_approve AND EXISTS (SELECT 1 FROM public.teacher_student_links
                           WHERE student_id = student AND status = 'active') THEN
    RAISE EXCEPTION 'ACTIVE_LINK_EXISTS';
  END IF;
  UPDATE public.teacher_student_links
  SET status = result, responded_at = now(),
      rejection_reason = CASE WHEN NOT p_approve THEN nullif(btrim(p_reason), '') END
  WHERE id = p_link_id;
  INSERT INTO public.notifications (recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key)
  VALUES (
    student,
    event,
    CASE WHEN p_approve
      THEN left('تم قبول انضمامك للمعلم ' || teacher_name, 120)
      ELSE 'تم رفض طلب الانضمام'
    END,
    CASE WHEN p_approve
      THEN left('أصبحت الآن مرتبطاً بحلقة المعلم ' || teacher_name || '. يمكنك البدء في التسميع الآن.', 300)
      ELSE left('لم يتم قبول طلب انضمامك للمعلم ' || teacher_name || '. اطّلع على التفاصيل من حسابك.', 300)
    END,
    'link',
    p_link_id,
    event || ':' || p_link_id
  );
  RETURN jsonb_build_object('link_id', p_link_id, 'status', result);
END;
$$;

-- 4. Assignment created notification (student sees portion_label_ar, recitation type & due date).
CREATE OR REPLACE FUNCTION public.rpc_upsert_assignment(
  p_assignment_id uuid DEFAULT NULL, p_student_id uuid DEFAULT NULL,
  p_recitation_type text DEFAULT NULL, p_selection_mode text DEFAULT NULL,
  p_selection_meta jsonb DEFAULT NULL, p_segments jsonb DEFAULT NULL,
  p_due_date date DEFAULT NULL, p_instructions text DEFAULT NULL
) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  teacher uuid := auth.uid();
  active_link uuid;
  target uuid := p_assignment_id;
  portion_label text;
  type_label text;
BEGIN
  IF teacher IS NULL OR NOT EXISTS (SELECT FROM public.profiles WHERE id = teacher AND is_teacher) THEN
    RAISE EXCEPTION 'ACCESS_DENIED' USING ERRCODE = '42501';
  END IF;
  IF teacher = p_student_id THEN RAISE EXCEPTION 'SELF_LINK_FORBIDDEN'; END IF;
  SELECT id INTO active_link FROM public.teacher_student_links
    WHERE teacher_id = teacher AND student_id = p_student_id AND status = 'active' FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'NO_ACTIVE_LINK'; END IF;

  IF p_recitation_type IS NULL OR p_recitation_type NOT IN ('new_memorization','revision')
     OR length(p_instructions) > 500 THEN
    RAISE EXCEPTION 'INVALID_ASSIGNMENT';
  END IF;
  PERFORM private.validate_portion(p_selection_mode, p_selection_meta, p_segments);
  portion_label := coalesce(nullif(btrim(p_selection_meta->>'portion_label_ar'), ''), 'تسميع جديد');
  type_label := private.recitation_type_ar(p_recitation_type);

  IF target IS NULL THEN
    INSERT INTO public.recitation_assignments (
      link_id, teacher_id, student_id, recitation_type, selection_mode, from_page, to_page,
      juz_number, from_quarter, to_quarter, portion_label_ar, due_date, instructions
    ) VALUES (
      active_link, teacher, p_student_id, p_recitation_type, p_selection_mode,
      (p_selection_meta->>'from_page')::smallint, (p_selection_meta->>'to_page')::smallint,
      (p_selection_meta->>'juz_number')::smallint, (p_selection_meta->>'from_quarter')::smallint,
      (p_selection_meta->>'to_quarter')::smallint, p_selection_meta->>'portion_label_ar',
      p_due_date, p_instructions
    ) RETURNING id INTO target;
    INSERT INTO public.notifications(recipient_id,type,title_ar,body_ar,entity_type,entity_id,dedupe_key)
      VALUES (
        p_student_id,
        'assignment_created',
        left('مهمة تسميع جديدة: ' || portion_label, 120),
        left(
          'كلّفك معلمك بمهمة ' || type_label || ': ' || portion_label ||
          CASE WHEN p_due_date IS NOT NULL
            THEN ' — الموعد: ' || to_char(p_due_date, 'YYYY-MM-DD')
            ELSE ''
          END || '.',
          300
        ),
        'assignment',
        target,
        'assignment_created:' || target
      );
  ELSE
    UPDATE public.recitation_assignments SET
      recitation_type = p_recitation_type, selection_mode = p_selection_mode,
      from_page = (p_selection_meta->>'from_page')::smallint,
      to_page = (p_selection_meta->>'to_page')::smallint,
      juz_number = (p_selection_meta->>'juz_number')::smallint,
      from_quarter = (p_selection_meta->>'from_quarter')::smallint,
      to_quarter = (p_selection_meta->>'to_quarter')::smallint,
      portion_label_ar = p_selection_meta->>'portion_label_ar',
      due_date = p_due_date, instructions = p_instructions, updated_at = now()
    WHERE id = target AND teacher_id = teacher AND student_id = p_student_id
      AND link_id = active_link AND status = 'assigned';
    IF NOT FOUND THEN RAISE EXCEPTION 'ASSIGNMENT_NOT_EDITABLE'; END IF;
    DELETE FROM public.recitation_assignment_segments WHERE assignment_id = target;
  END IF;
  INSERT INTO public.recitation_assignment_segments (
    assignment_id,segment_order,surah_id,from_ayah,to_ayah,is_full_surah
  )
  SELECT target,pos,(seg->>'surah_id')::smallint,(seg->>'from_ayah')::smallint,
         (seg->>'to_ayah')::smallint,(seg->>'is_full_surah')::boolean
  FROM jsonb_array_elements(p_segments) WITH ORDINALITY AS e(seg,pos);
  RETURN jsonb_build_object('assignment_id',target,'status','assigned');
END;
$$;

-- 5. Evaluation published / edited / retake notification (student sees portion & type; zero scores/notes).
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
  portion_label text;
  type_label text;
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

  portion_label := coalesce(nullif(btrim(s.portion_label_ar), ''), 'تلاوتك');
  type_label := private.recitation_type_ar(s.recitation_type);
  event_type := CASE WHEN editing THEN 'evaluation_edited'
    WHEN p_outcome = 'اجتاز' THEN 'evaluation_published' ELSE 'retake_requested' END;
  INSERT INTO public.notifications (recipient_id,type,title_ar,body_ar,entity_type,entity_id,dedupe_key)
    VALUES (
      s.student_id,
      event_type,
      CASE
        WHEN editing THEN left('تم تعديل تقييم ' || portion_label, 120)
        WHEN p_outcome = 'اجتاز' THEN left('تم نشر تقييم ' || portion_label, 120)
        ELSE left('مطلوب إعادة تسميع ' || portion_label, 120)
      END,
      CASE
        WHEN editing THEN
          left('قام معلمك بتحديث تقييم ' || type_label || ' (' || portion_label || '). افتح للاطلاع على التعديلات.', 300)
        WHEN p_outcome = 'اجتاز' THEN
          left(
            'تم تقييم ' || type_label || ' (' || portion_label || '). ' ||
            CASE WHEN next_fb_status = 'available'
              THEN 'افتح للاطلاع على التفاصيل والاستماع لملاحظة المعلم الصوتية.'
              ELSE 'افتح للاطلاع على التفاصيل.'
            END,
            300
          )
        ELSE
          left(
            'طلب معلمك إعادة تسميع ' || portion_label || '. ' ||
            CASE WHEN next_fb_status = 'available'
              THEN 'افتح للاطلاع على الملاحظات والاستماع لملاحظة المعلم الصوتية.'
              ELSE 'افتح للاطلاع على الملاحظات.'
            END,
            300
          )
      END,
      'evaluation',
      e.id,
      event_type || ':' || e.id || ':' || e.edit_version
    );

  IF editing THEN
    RETURN jsonb_build_object('evaluation_id',e.id,'edit_version',e.edit_version,'edited_at',e.edited_at);
  END IF;
  RETURN jsonb_build_object('evaluation_id',e.id,'edit_version',e.edit_version,
    'published_at',e.published_at,'audio_expires_at',s.audio_expires_at);
END;
$$;

-- 6. Submission received notification (teacher sees student display_name, type & portion_label_ar).
CREATE OR REPLACE FUNCTION public.internal_finalize_submission(
  p_student_id uuid,
  p_client_submission_id uuid,
  p_actual_size_bytes integer,
  p_object_version text
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  i upload_intents;
  m jsonb;
  meta jsonb;
  attempt integer;
  done uuid;
  student_name text;
  portion_label text;
  type_label text;
BEGIN
  SELECT * INTO i FROM upload_intents WHERE client_submission_id = p_client_submission_id
    AND student_id = p_student_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'INTENT_NOT_FOUND'; END IF;
  SELECT id INTO done FROM recitation_submissions
    WHERE client_submission_id = p_client_submission_id AND student_id = p_student_id;
  IF FOUND THEN RETURN jsonb_build_object('submission_id',done,'already_finalized',true); END IF;
  IF i.status <> 'uploading' OR i.expires_at <= now() THEN RAISE EXCEPTION 'INTENT_NOT_FOUND'; END IF;
  attempt := private.check_upload(i);
  PERFORM 1 FROM storage.objects WHERE bucket_id = 'recitations' AND name = i.storage_path
    AND version = p_object_version AND (metadata->>'size')::bigint = p_actual_size_bytes
    AND p_actual_size_bytes = i.expected_size_bytes FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'OBJECT_CHANGED'; END IF;
  m := i.metadata_json;
  meta := m->'selection_meta';
  INSERT INTO recitation_submissions(client_submission_id,link_id,teacher_id,student_id,assignment_id,
    parent_submission_id,attempt_number,recitation_type,selection_mode,from_page,to_page,juz_number,
    from_quarter,to_quarter,portion_label_ar,student_notes,audio_storage_path,audio_size_bytes,
    audio_duration_sec,audio_expires_at)
  VALUES (i.client_submission_id,i.link_id,i.teacher_id,i.student_id,(m->>'assignment_id')::uuid,
    (m->>'parent_submission_id')::uuid,attempt,m->>'recitation_type',m->>'selection_mode',
    (meta->>'from_page')::integer,(meta->>'to_page')::integer,(meta->>'juz_number')::integer,
    (meta->>'from_quarter')::integer,(meta->>'to_quarter')::integer,meta->>'portion_label_ar',
    m->>'student_notes',i.storage_path,p_actual_size_bytes,i.duration_sec,
    now() + make_interval(days => (SELECT unevaluated_retention_days FROM quota_config WHERE id = 1)))
  RETURNING id INTO done;
  INSERT INTO recitation_submission_segments(submission_id,segment_order,surah_id,from_ayah,to_ayah,is_full_surah)
    SELECT done,n,(v->>'surah_id')::integer,(v->>'from_ayah')::integer,(v->>'to_ayah')::integer,
      coalesce((v->>'is_full_surah')::boolean,false)
    FROM jsonb_array_elements(m->'segments') WITH ORDINALITY AS items(v,n);
  UPDATE recitation_assignments SET status = 'submitted',updated_at = now() WHERE id = (m->>'assignment_id')::uuid;
  UPDATE upload_intents SET status = 'completed' WHERE client_submission_id = i.client_submission_id;
  PERFORM public.internal_recompute_storage_bytes();

  SELECT coalesce(nullif(btrim(display_name), ''), 'طالب') INTO student_name
  FROM public.profiles WHERE id = i.student_id;
  student_name := coalesce(student_name, 'طالب');
  portion_label := coalesce(nullif(btrim(meta->>'portion_label_ar'), ''), 'تسميع جديد');
  type_label := private.recitation_type_ar(m->>'recitation_type');

  INSERT INTO notifications(recipient_id,type,title_ar,body_ar,entity_type,entity_id,dedupe_key)
    VALUES(
      i.teacher_id,
      'submission_received',
      left('تسميع جديد من ' || student_name, 120),
      left(type_label || ': ' || portion_label || ' — بانتظار المراجعة.', 300),
      'submission',
      done,
      'submission_received:' || done
    );
  PERFORM private.sync_streak_badges(i.link_id, i.student_id, i.teacher_id);
  RETURN jsonb_build_object('submission_id',done,'already_finalized',false);
END $$;

-- 7. Live-call evaluation notification (student sees portion & type; zero scores/notes).
CREATE OR REPLACE FUNCTION public.rpc_publish_live_evaluation(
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
  portion_label text;
  type_label text;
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

  portion_label := coalesce(nullif(btrim(s.portion_label_ar), ''), 'المكالمة');
  type_label := private.recitation_type_ar(s.recitation_type);
  event_type := CASE WHEN p_outcome = 'اجتاز' THEN 'evaluation_published' ELSE 'retake_requested' END;
  INSERT INTO public.notifications (recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key)
  VALUES (
    p_student_id,
    event_type,
    CASE WHEN p_outcome = 'اجتاز'
      THEN left('تم نشر تقييم مكالمة: ' || portion_label, 120)
      ELSE left('مطلوب إعادة تسميع ' || portion_label, 120)
    END,
    CASE WHEN p_outcome = 'اجتاز'
      THEN left('تم تقييم مكالمة ' || type_label || ' (' || portion_label || '). افتح للاطلاع على التفاصيل والملاحظات.', 300)
      ELSE left('طلب معلمك إعادة تسميع ' || portion_label || ' بعد المكالمة. افتح للاطلاع على الملاحظات.', 300)
    END,
    'evaluation',
    e.id,
    event_type || ':' || e.id || ':1'
  );

  PERFORM private.sync_streak_badges(active_link, p_student_id, teacher);

  RETURN jsonb_build_object(
    'submission_id', s.id,
    'evaluation_id', e.id,
    'edit_version', e.edit_version,
    'published_at', e.published_at
  );
END;
$$;

-- 8. Retention reminders & expiry notifications (student sees portion; teacher sees student_name + portion).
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
  student_name text;
  portion_label text;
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

    SELECT coalesce(nullif(btrim(display_name), ''), 'طالب') INTO student_name
    FROM public.profiles WHERE id = s.student_id;
    student_name := coalesce(student_name, 'طالب');
    portion_label := coalesce(nullif(btrim(s.portion_label_ar), ''), 'التسجيل الصوتي');

    INSERT INTO notifications(recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key)
      VALUES
        (s.student_id, 'audio_expiry_warning',
         left('انتهت صلاحية تسجيل ' || portion_label, 120),
         left('انتهت صلاحية تسجيلك الصوتي (' || portion_label || ') لمرور المدة دون تقييم.', 300),
         'submission', s.id,
         'audio_expired:' || s.id || ':' || s.student_id),
        (s.teacher_id, 'audio_expiry_warning',
         left('انتهت صلاحية تسجيل ' || student_name, 120),
         left('انتهت صلاحية تسجيل الطالب ' || student_name || ' (' || portion_label || ') لمرور المدة دون تقييم.', 300),
         'submission', s.id,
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
    SELECT coalesce(nullif(btrim(display_name), ''), 'طالب') INTO student_name
    FROM public.profiles WHERE id = s.student_id;
    student_name := coalesce(student_name, 'طالب');
    portion_label := coalesce(nullif(btrim(s.portion_label_ar), ''), 'التسجيل الصوتي');

    age_days := extract(epoch FROM (now() - s.submitted_at)) / 86400.0;
    IF age_days >= 45 AND s.reminder_stage < 45 THEN
      UPDATE recitation_submissions SET reminder_stage = 45, updated_at = now() WHERE id = s.id;
      INSERT INTO notifications(recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key)
        VALUES
          (s.student_id, 'audio_expiry_warning',
           left('اقترب انتهاء تسجيل ' || portion_label, 120),
           left('سيتم حذف تسجيلك الصوتي (' || portion_label || ') خلال 15 يوماً إذا لم يُقيّم.', 300),
           'submission', s.id,
           'expiry_warn_45:' || s.id || ':' || s.student_id),
          (s.teacher_id, 'audio_expiry_warning',
           left('اقترب انتهاء تسجيل ' || student_name, 120),
           left('سيتم حذف تسجيل الطالب ' || student_name || ' (' || portion_label || ') خلال 15 يوماً إذا لم يُقيّم.', 300),
           'submission', s.id,
           'expiry_warn_45:' || s.id || ':' || s.teacher_id)
        ON CONFLICT (dedupe_key) DO NOTHING;
      reminders_sent := reminders_sent + 1;
    ELSIF age_days >= 14 AND s.reminder_stage < 14 THEN
      UPDATE recitation_submissions SET reminder_stage = 14, updated_at = now() WHERE id = s.id;
      INSERT INTO notifications(recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key)
        VALUES
          (s.teacher_id, 'pending_review_reminder',
           left('تذكير: تسميع ' || student_name || ' بانتظار التقييم', 120),
           left('مضى 14 يوماً على تسميع ' || portion_label || ' للطالب ' || student_name || ' دون مراجعة.', 300),
           'submission', s.id,
           'pending_rem_14:' || s.id)
        ON CONFLICT (dedupe_key) DO NOTHING;
      reminders_sent := reminders_sent + 1;
    ELSIF age_days >= 7 AND s.reminder_stage < 7 THEN
      UPDATE recitation_submissions SET reminder_stage = 7, updated_at = now() WHERE id = s.id;
      INSERT INTO notifications(recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key)
        VALUES
          (s.teacher_id, 'pending_review_reminder',
           left('تذكير: تسميع ' || student_name || ' بانتظار التقييم', 120),
           left('مضى 7 أيام على تسميع ' || portion_label || ' للطالب ' || student_name || ' دون مراجعة.', 300),
           'submission', s.id,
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
