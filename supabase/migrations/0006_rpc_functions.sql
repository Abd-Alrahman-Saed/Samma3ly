CREATE EXTENSION IF NOT EXISTS pg_net WITH SCHEMA extensions;
CREATE SCHEMA IF NOT EXISTS private;
REVOKE ALL ON SCHEMA private FROM PUBLIC, anon, authenticated;

CREATE FUNCTION public.rpc_generate_invite_code() RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  actor uuid := auth.uid();
  entropy bytea;
  candidate text;
  issued timestamptz;
BEGIN
  IF actor IS NULL THEN RAISE EXCEPTION 'UNAUTHENTICATED' USING ERRCODE = '42501'; END IF;
  PERFORM 1 FROM public.profiles WHERE id = actor AND is_teacher FOR NO KEY UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'FORBIDDEN' USING ERRCODE = '42501'; END IF;

  UPDATE public.invite_codes SET revoked_at = now()
  WHERE teacher_id = actor AND revoked_at IS NULL;
  LOOP
    -- The low five bits of each of the last eight UUIDv4 bytes are random.
    entropy := uuid_send(gen_random_uuid());
    candidate := '';
    FOR i IN 8..15 LOOP
      candidate := candidate || substr('ABCDEFGHJKLMNPQRSTUVWXYZ23456789',
                                        1 + (get_byte(entropy, i) & 31), 1);
    END LOOP;
    INSERT INTO public.invite_codes (teacher_id, code) VALUES (actor, candidate)
    ON CONFLICT (code) DO NOTHING RETURNING created_at INTO issued;
    EXIT WHEN FOUND;
  END LOOP;
  RETURN jsonb_build_object('code', candidate, 'created_at', issued);
END;
$$;

-- Lookup and redemption share a per-student failure budget. Return failed
-- attempts as data so a raised exception cannot roll back the counter.
CREATE FUNCTION private.check_invite(p_code text, p_redeem boolean) RETURNS jsonb
LANGUAGE plpgsql SECURITY INVOKER SET search_path = public, pg_temp AS $$
DECLARE
  actor uuid := auth.uid();
  invite_id uuid;
  teacher uuid;
  teacher_name text;
  request_id uuid;
  failure text;
BEGIN
  IF actor IS NULL THEN RAISE EXCEPTION 'UNAUTHENTICATED' USING ERRCODE = '42501'; END IF;
  PERFORM 1 FROM public.profiles WHERE id = actor AND is_student FOR NO KEY UPDATE;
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
  VALUES (teacher, 'connection_requested', 'طلب انضمام طالب جديد', 'راجع طلب الانضمام من قائمة الطلاب.',
          'link', request_id, 'connection_requested:' || request_id);
  RETURN jsonb_build_object('link_id', request_id, 'teacher_id', teacher,
                            'teacher_name', teacher_name, 'status', 'pending');
END;
$$;

CREATE FUNCTION public.rpc_lookup_invite_code(p_code text) RETURNS jsonb
LANGUAGE sql SECURITY DEFINER SET search_path = public, pg_temp AS $$
  SELECT private.check_invite(p_code, false);
$$;

CREATE FUNCTION public.rpc_redeem_invite_code(p_code text) RETURNS jsonb
LANGUAGE sql SECURITY DEFINER SET search_path = public, pg_temp AS $$
  SELECT private.check_invite(p_code, true);
$$;

CREATE FUNCTION public.rpc_respond_connection_request(
  p_link_id uuid, p_approve boolean, p_reason text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  actor uuid := auth.uid();
  student uuid;
  result text := CASE WHEN p_approve THEN 'active' ELSE 'rejected' END;
  event text := CASE WHEN p_approve THEN 'connection_approved' ELSE 'connection_rejected' END;
BEGIN
  IF actor IS NULL THEN RAISE EXCEPTION 'UNAUTHENTICATED' USING ERRCODE = '42501'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = actor AND is_teacher) THEN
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
  VALUES (student, event, CASE WHEN p_approve THEN 'تم قبول طلب انضمامك للمعلم' ELSE 'تم رفض طلب الانضمام' END,
          'اطّلع على حالة الارتباط من حسابك.', 'link', p_link_id, event || ':' || p_link_id);
  RETURN jsonb_build_object('link_id', p_link_id, 'status', result);
END;
$$;

CREATE FUNCTION public.rpc_cancel_connection_request(p_link_id uuid) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  actor uuid := auth.uid();
  state text;
BEGIN
  IF actor IS NULL THEN RAISE EXCEPTION 'UNAUTHENTICATED' USING ERRCODE = '42501'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = actor AND is_student) THEN
    RAISE EXCEPTION 'FORBIDDEN' USING ERRCODE = '42501';
  END IF;
  SELECT status INTO state FROM public.teacher_student_links
  WHERE id = p_link_id AND student_id = actor FOR UPDATE;
  IF NOT FOUND OR state NOT IN ('pending', 'cancelled') THEN
    RAISE EXCEPTION 'REQUEST_NOT_PENDING';
  END IF;
  IF state = 'pending' THEN
    UPDATE public.teacher_student_links SET status = 'cancelled', responded_at = now()
    WHERE id = p_link_id;
  END IF;
  RETURN jsonb_build_object('link_id', p_link_id, 'status', 'cancelled');
END;
$$;

-- Both the assignment and upload paths validate the same ordered wire format.
CREATE FUNCTION private.validate_portion(
  p_selection_mode text, p_selection_meta jsonb, p_segments jsonb
) RETURNS void LANGUAGE plpgsql STABLE SET search_path = public, pg_temp AS $$
DECLARE
  first_page integer;
  last_page integer;
  juz integer;
  first_quarter integer;
  last_quarter integer;
  expected jsonb;
  actual jsonb;
BEGIN
  first_page := (p_selection_meta->>'from_page')::integer;
  last_page := (p_selection_meta->>'to_page')::integer;
  juz := (p_selection_meta->>'juz_number')::integer;
  first_quarter := (p_selection_meta->>'from_quarter')::integer;
  last_quarter := (p_selection_meta->>'to_quarter')::integer;
  IF jsonb_typeof(p_segments) IS DISTINCT FROM 'array'
     OR jsonb_typeof(p_selection_meta->'portion_label_ar') IS DISTINCT FROM 'string'
     OR length(trim(p_selection_meta->>'portion_label_ar')) NOT BETWEEN 1 AND 200
     OR length(p_selection_meta->>'portion_label_ar') > 200 THEN
    RAISE EXCEPTION 'INVALID_PORTION';
  END IF;
  IF jsonb_array_length(p_segments) NOT BETWEEN 1 AND 20 OR EXISTS (
    SELECT FROM jsonb_array_elements(p_segments) WITH ORDINALITY AS e(seg, pos)
    LEFT JOIN public.surahs s ON s.id = (seg->>'surah_id')::integer
    WHERE s.id IS NULL
      OR jsonb_typeof(seg->'surah_id') IS DISTINCT FROM 'number'
      OR jsonb_typeof(seg->'from_ayah') IS DISTINCT FROM 'number'
      OR jsonb_typeof(seg->'to_ayah') IS DISTINCT FROM 'number'
      OR (seg->>'from_ayah')::integer NOT BETWEEN 1 AND (seg->>'to_ayah')::integer
      OR (seg->>'to_ayah')::integer > s.ayah_count
      OR (seg ? 'segment_order' AND seg->'segment_order' IS DISTINCT FROM to_jsonb(pos))
      OR seg->'is_full_surah' IS DISTINCT FROM to_jsonb(
          (seg->>'from_ayah')::integer = 1 AND (seg->>'to_ayah')::integer = s.ayah_count)
  ) THEN
    RAISE EXCEPTION 'INVALID_PORTION';
  END IF;

  IF p_selection_mode IN ('surah_ayah', 'full_surah') THEN
    IF jsonb_array_length(p_segments) <> 1
       OR num_nonnulls(first_page,last_page,juz,first_quarter,last_quarter) <> 0
       OR (p_selection_mode = 'full_surah' AND p_segments->0->'is_full_surah' <> 'true'::jsonb)
       OR EXISTS (
         SELECT FROM unnest(ARRAY['surah_id','from_ayah','to_ayah']) AS k
         WHERE p_selection_meta->>k IS NOT NULL
           AND p_selection_meta->k IS DISTINCT FROM p_segments->0->k
       ) THEN
      RAISE EXCEPTION 'INVALID_PORTION';
    END IF;
    RETURN;
  ELSIF p_selection_mode = 'page_range' THEN
    IF num_nonnulls(first_page,last_page) <> 2 OR num_nonnulls(juz,first_quarter,last_quarter) <> 0
       OR first_page NOT BETWEEN 1 AND 604 OR last_page NOT BETWEEN first_page AND 604 THEN
      RAISE EXCEPTION 'INVALID_PORTION';
    END IF;
  ELSIF p_selection_mode = 'juz_quarter' THEN
    IF num_nonnulls(first_page,last_page) <> 0 OR num_nonnulls(juz,first_quarter,last_quarter) <> 3
       OR juz NOT BETWEEN 1 AND 30 OR first_quarter NOT BETWEEN 1 AND 8
       OR last_quarter NOT BETWEEN first_quarter AND 8 THEN
      RAISE EXCEPTION 'INVALID_PORTION';
    END IF;
  ELSE
    RAISE EXCEPTION 'INVALID_PORTION';
  END IF;

  -- Adjacent pages or quarters may split one surah across multiple reference rows.
  WITH ranges AS (
    SELECT surah_id, from_ayah, to_ayah FROM public.mushaf_pages
    WHERE page_number BETWEEN first_page AND last_page
    UNION ALL
    SELECT surah_id, from_ayah, to_ayah FROM public.juz_quarters
    WHERE juz_number = juz AND quarter_index BETWEEN first_quarter AND last_quarter
  ), merged AS (
    SELECT surah_id, min(from_ayah) AS a, max(to_ayah) AS b FROM ranges GROUP BY surah_id
  )
  SELECT jsonb_agg(jsonb_build_array(surah_id,a,b) ORDER BY surah_id) INTO expected FROM merged;
  SELECT jsonb_agg(jsonb_build_array(seg->'surah_id',seg->'from_ayah',seg->'to_ayah') ORDER BY pos)
    INTO actual FROM jsonb_array_elements(p_segments) WITH ORDINALITY AS e(seg,pos);
  IF expected IS DISTINCT FROM actual THEN
    RAISE EXCEPTION 'INVALID_PORTION';
  END IF;
EXCEPTION WHEN invalid_text_representation OR numeric_value_out_of_range THEN
  RAISE EXCEPTION 'INVALID_PORTION';
END;
$$;

CREATE FUNCTION public.rpc_upsert_assignment(
  p_assignment_id uuid DEFAULT NULL, p_student_id uuid DEFAULT NULL,
  p_recitation_type text DEFAULT NULL, p_selection_mode text DEFAULT NULL,
  p_selection_meta jsonb DEFAULT NULL, p_segments jsonb DEFAULT NULL,
  p_due_date date DEFAULT NULL, p_instructions text DEFAULT NULL
) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  teacher uuid := auth.uid();
  active_link uuid;
  target uuid := p_assignment_id;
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
      VALUES (p_student_id,'assignment_created','مهمة جديدة','لديك مهمة تسميع جديدة.',
              'assignment',target,'assignment_created:' || target);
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

CREATE FUNCTION public.rpc_cancel_assignment(p_assignment_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  teacher uuid := auth.uid();
BEGIN
  IF teacher IS NULL OR NOT EXISTS (SELECT FROM public.profiles WHERE id = teacher AND is_teacher) THEN
    RAISE EXCEPTION 'ACCESS_DENIED' USING ERRCODE = '42501';
  END IF;
  PERFORM 1 FROM public.teacher_student_links l
    JOIN public.recitation_assignments a ON a.link_id = l.id AND a.student_id = l.student_id
    WHERE a.id = p_assignment_id AND a.teacher_id = teacher AND l.teacher_id = teacher
      AND l.status = 'active' FOR UPDATE OF l;
  IF NOT FOUND THEN RAISE EXCEPTION 'ACCESS_DENIED' USING ERRCODE = '42501'; END IF;
  UPDATE public.recitation_assignments SET status = 'cancelled', updated_at = now()
    WHERE id = p_assignment_id AND teacher_id = teacher AND status IN ('assigned','submitted','needs_repeat');
  IF NOT FOUND THEN RAISE EXCEPTION 'ASSIGNMENT_NOT_CANCELLABLE'; END IF;
  RETURN jsonb_build_object('assignment_id',p_assignment_id,'status','cancelled');
END;
$$;

-- Serialize with link termination before locking a submission for review.
CREATE FUNCTION private.lock_review_submission(p_submission_id uuid)
RETURNS public.recitation_submissions LANGUAGE plpgsql SET search_path = public, pg_temp AS $$
DECLARE
  actor uuid := auth.uid();
  link public.teacher_student_links;
  submission public.recitation_submissions;
BEGIN
  IF actor IS NULL OR NOT EXISTS (SELECT FROM public.profiles WHERE id = actor AND is_teacher) THEN
    RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN';
  END IF;
  SELECT l.* INTO link FROM public.teacher_student_links l
    JOIN public.recitation_submissions s ON s.link_id = l.id
    WHERE s.id = p_submission_id AND s.teacher_id = actor AND l.teacher_id = actor
      AND l.student_id = s.student_id AND l.status = 'active'
    FOR SHARE OF l;
  IF NOT FOUND THEN
    RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN';
  END IF;
  SELECT * INTO submission FROM public.recitation_submissions
    WHERE id = p_submission_id AND teacher_id = actor AND student_id = link.student_id
      AND link_id = link.id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN';
  END IF;
  RETURN submission;
END;
$$;

CREATE FUNCTION public.rpc_start_submission_review(p_submission_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  s public.recitation_submissions := private.lock_review_submission(p_submission_id);
BEGIN
  IF s.status NOT IN ('submitted','in_review') OR s.audio_status <> 'available' OR s.audio_expires_at <= now() THEN
    RAISE EXCEPTION 'INVALID_STATE';
  END IF;
  IF s.status = 'submitted' THEN
    UPDATE public.recitation_submissions SET status = 'in_review', review_started_at = now(), updated_at = now()
      WHERE id = s.id;
  END IF;
  RETURN jsonb_build_object('submission_id', s.id, 'status', 'in_review');
END;
$$;

CREATE FUNCTION private.save_evaluation(
  p_submission_id uuid, p_evaluation_id uuid, p_expected_version integer,
  p_outcome text, p_mem_score numeric, p_tajweed_score numeric,
  p_fluency_score numeric, p_accuracy_score numeric, p_general_notes text, p_timestamp_notes jsonb
) RETURNS jsonb LANGUAGE plpgsql SET search_path = public, pg_temp AS $$
DECLARE
  editing boolean := p_evaluation_id IS NOT NULL;
  s public.recitation_submissions := private.lock_review_submission(p_submission_id);
  e public.recitation_evaluations;
  previous_outcome text;
  score numeric;
  note record;
  event_type text;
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

  INSERT INTO public.recitation_evaluations AS existing (
    submission_id, teacher_id, student_id, status, recitation_outcome,
    memorization_score, tajweed_score, fluency_score, accuracy_score, final_score,
    general_notes, edit_version, published_at
  ) VALUES (
    s.id, s.teacher_id, s.student_id, 'published', p_outcome,
    p_mem_score, p_tajweed_score, p_fluency_score, p_accuracy_score, score,
    p_general_notes, 1, now()
  ) ON CONFLICT (submission_id) DO UPDATE SET
    status = 'published', recitation_outcome = p_outcome,
    memorization_score = p_mem_score, tajweed_score = p_tajweed_score,
    fluency_score = p_fluency_score, accuracy_score = p_accuracy_score,
    final_score = score, general_notes = p_general_notes, updated_at = now(),
    edit_version = CASE WHEN editing THEN existing.edit_version + 1 ELSE 1 END,
    published_at = CASE WHEN editing THEN existing.published_at ELSE now() END,
    edited_at = CASE WHEN editing THEN now() END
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
    -- Never revive a cancelled task or undo a subsequent live/evaluated retake.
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
      'افتح التقييم للاطلاع على التفاصيل.', 'evaluation',e.id,event_type || ':' || e.id || ':' || e.edit_version);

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
  p_timestamp_notes jsonb DEFAULT '[]'
) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
  RETURN private.save_evaluation(p_submission_id, NULL, NULL, p_outcome, p_mem_score,
    p_tajweed_score, p_fluency_score, p_accuracy_score, p_general_notes, p_timestamp_notes);
END;
$$;

CREATE FUNCTION public.rpc_edit_published_evaluation(
  p_evaluation_id uuid, p_expected_version integer, p_outcome text, p_mem_score numeric DEFAULT NULL,
  p_tajweed_score numeric DEFAULT NULL, p_fluency_score numeric DEFAULT NULL,
  p_accuracy_score numeric DEFAULT NULL, p_general_notes text DEFAULT NULL,
  p_timestamp_notes jsonb DEFAULT '[]'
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
    p_tajweed_score, p_fluency_score, p_accuracy_score, p_general_notes, p_timestamp_notes);
END;
$$;

-- Serialize quota decisions with the accounting row. Link and assignment
-- checks are repeated at commit because uploads may take hours.
CREATE FUNCTION private.check_upload(i public.upload_intents) RETURNS integer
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
  -- Signed transfers can consume the entire bucket per-object allowance.
  -- Reserve that maximum, net of bytes already present, for every live path.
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
    WHERE student_id = i.student_id AND status NOT IN ('withdrawn','cancelled');
  IF daily + outstanding >= q.max_submissions_per_day THEN RAISE EXCEPTION 'QUOTA_DAILY'; END IF;
  IF monthly + outstanding >= q.max_submissions_per_30d THEN RAISE EXCEPTION 'QUOTA_MONTHLY'; END IF;
  IF pending + outstanding >= q.max_pending_submissions THEN RAISE EXCEPTION 'QUOTA_PENDING'; END IF;
  RETURN attempt;
END $$;

-- The Edge handler supplies the student ID from verified Auth, never request JSON.
CREATE FUNCTION public.internal_prepare_upload(p_student_id uuid, p_client_submission_id uuid,
  p_size_bytes integer, p_duration_sec integer, p_metadata jsonb) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  i upload_intents;
  done uuid;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended(p_client_submission_id::text,0));
  SELECT id INTO done FROM recitation_submissions
    WHERE client_submission_id = p_client_submission_id AND student_id = p_student_id;
  IF FOUND THEN RETURN jsonb_build_object('already_finalized',true,'submission_id',done); END IF;
  SELECT * INTO i FROM upload_intents WHERE client_submission_id = p_client_submission_id FOR UPDATE;
  IF FOUND THEN
    IF i.student_id IS DISTINCT FROM p_student_id OR i.metadata_json IS DISTINCT FROM p_metadata
      OR i.expected_size_bytes IS DISTINCT FROM p_size_bytes OR i.duration_sec IS DISTINCT FROM p_duration_sec
      OR i.status = 'completed' THEN RAISE EXCEPTION 'INTENT_CONFLICT'; END IF;
    IF i.status = 'failed' AND EXISTS (SELECT FROM storage.objects
      WHERE bucket_id = 'recitations' AND name = i.storage_path)
      THEN RAISE EXCEPTION 'INTENT_CONFLICT'; END IF;
  ELSE
    i.client_submission_id := p_client_submission_id;
    i.student_id := p_student_id;
    SELECT id, teacher_id INTO i.link_id,i.teacher_id FROM teacher_student_links
      WHERE student_id = p_student_id AND status = 'active'
        AND id = (p_metadata->>'link_id')::uuid AND teacher_id = (p_metadata->>'teacher_id')::uuid;
    IF NOT FOUND THEN RAISE EXCEPTION 'NO_ACTIVE_LINK'; END IF;
    i.storage_path := p_student_id::text || '/' || p_client_submission_id::text || '.m4a';
    i.expected_size_bytes := p_size_bytes;
    i.duration_sec := p_duration_sec;
    i.metadata_json := p_metadata;
  END IF;
  PERFORM private.check_upload(i);
  IF i.status IS NULL THEN
    INSERT INTO upload_intents(client_submission_id,student_id,teacher_id,link_id,storage_path,
      expected_size_bytes,duration_sec,metadata_json) VALUES (i.client_submission_id,i.student_id,
      i.teacher_id,i.link_id,i.storage_path,i.expected_size_bytes,i.duration_sec,i.metadata_json);
  ELSIF i.status <> 'uploading' OR i.expires_at <= now() THEN
    -- An earlier quarantine DELETE may still be in flight. Never let it
    -- address the next generation of bytes for this idempotency key.
    IF i.status = 'failed' THEN
      i.storage_path := p_student_id::text || '/' || p_client_submission_id::text
        || '-' || gen_random_uuid()::text || '.m4a';
    END IF;
    UPDATE upload_intents SET storage_path = i.storage_path, status = 'uploading',
      expires_at = now() + interval '24 hours'
      WHERE client_submission_id = i.client_submission_id;
  END IF;
  RETURN jsonb_build_object('already_finalized',false,'storage_path',i.storage_path,
    'object_present',EXISTS (SELECT FROM storage.objects
      WHERE bucket_id = 'recitations' AND name = i.storage_path));
END $$;

CREATE FUNCTION public.internal_finalize_submission(p_student_id uuid, p_client_submission_id uuid,
  p_actual_size_bytes integer, p_object_version text) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  i upload_intents;
  m jsonb;
  meta jsonb;
  attempt integer;
  done uuid;
BEGIN
  SELECT * INTO i FROM upload_intents WHERE client_submission_id = p_client_submission_id
    AND student_id = p_student_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'INTENT_NOT_FOUND'; END IF;
  SELECT id INTO done FROM recitation_submissions
    WHERE client_submission_id = p_client_submission_id AND student_id = p_student_id;
  IF FOUND THEN RETURN jsonb_build_object('submission_id',done,'already_finalized',true); END IF;
  IF i.status <> 'uploading' OR i.expires_at <= now() THEN RAISE EXCEPTION 'INTENT_NOT_FOUND'; END IF;
  attempt := private.check_upload(i);
  -- Bind the range inspected by the Edge Function to the locked object version.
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
  -- A scheduled recomputation may already include the staged bytes.
  PERFORM public.internal_recompute_storage_bytes();
  INSERT INTO notifications(recipient_id,type,title_ar,body_ar,entity_type,entity_id,dedupe_key)
    VALUES(i.teacher_id,'submission_received','تسميع جديد','وصل تسميع جديد للمراجعة.',
      'submission',done,'submission_received:' || done);
  RETURN jsonb_build_object('submission_id',done,'already_finalized',false);
END $$;

CREATE FUNCTION public.internal_recompute_storage_bytes() RETURNS bigint
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE total bigint;
BEGIN
  PERFORM 1 FROM ops_heartbeat WHERE id = 1 FOR UPDATE;
  SELECT coalesce(sum((metadata->>'size')::bigint),0) INTO total
    FROM storage.objects WHERE bucket_id = 'recitations';
  UPDATE ops_heartbeat SET cached_storage_bytes = total,updated_at = now() WHERE id = 1;
  RETURN total;
END $$;

CREATE FUNCTION public.rpc_get_operator_health() RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
  IF auth.uid() IS NULL OR NOT EXISTS (SELECT FROM profiles WHERE id = auth.uid() AND is_operator)
    THEN RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN'; END IF;
  RETURN (SELECT jsonb_build_object('total_storage_bytes',cached_storage_bytes,
    'storage_pct',round(cached_storage_bytes * 100.0 / storage_limit_bytes,2),
    'circuit_breaker_state',CASE
      WHEN cached_storage_bytes * 100 >= storage_limit_bytes * circuit_breaker_pct THEN 'paused'
      WHEN cached_storage_bytes * 100 >= storage_limit_bytes * warning_threshold_pct THEN 'warning'
      ELSE 'normal' END,
    'pending_submissions',(SELECT count(*) FROM recitation_submissions WHERE status IN ('submitted','in_review')),
    'last_sweep_at',last_sweep_at) FROM ops_heartbeat JOIN quota_config USING(id) WHERE id = 1);
END $$;

CREATE FUNCTION private.dispatch_notification() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  endpoint text;
  credential text;
BEGIN
  SELECT decrypted_secret INTO endpoint FROM vault.decrypted_secrets WHERE name = 'project_url';
  SELECT decrypted_secret INTO credential FROM vault.decrypted_secrets WHERE name = 'internal_dispatch_secret';
  IF nullif(endpoint,'') IS NOT NULL AND nullif(credential,'') IS NOT NULL THEN
    PERFORM net.http_post(url := rtrim(endpoint,'/') || '/functions/v1/dispatch-push',
      headers := jsonb_build_object('Content-Type','application/json','X-Internal-Secret',credential),
      body := jsonb_build_object('notification_id',NEW.id));
  END IF;
  RETURN NEW;
EXCEPTION WHEN OTHERS THEN
  RAISE WARNING 'Notification enqueue failed (%)', SQLSTATE;
  RETURN NEW;
END $$;
CREATE TRIGGER trg_notifications_dispatch_push AFTER INSERT ON public.notifications
  FOR EACH ROW EXECUTE FUNCTION private.dispatch_notification();

REVOKE ALL ON ALL FUNCTIONS IN SCHEMA private FROM PUBLIC, anon, authenticated, service_role;
DO $$
DECLARE
  f record;
BEGIN
  FOR f IN SELECT oid::regprocedure AS signature, proname FROM pg_proc
    WHERE pronamespace = 'public'::regnamespace AND proname IN (
      'rpc_generate_invite_code','rpc_lookup_invite_code','rpc_redeem_invite_code',
      'rpc_respond_connection_request','rpc_cancel_connection_request','rpc_upsert_assignment',
      'rpc_cancel_assignment','rpc_start_submission_review','rpc_publish_evaluation',
      'rpc_edit_published_evaluation','rpc_get_operator_health','internal_prepare_upload',
      'internal_finalize_submission','internal_recompute_storage_bytes')
  LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated, service_role', f.signature);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO %I', f.signature,
      CASE WHEN left(f.proname,4) = 'rpc_' THEN 'authenticated' ELSE 'service_role' END);
  END LOOP;
END $$;

-- Keep storage.objects outside the exposed schemas. Only the Edge service
-- can snapshot a live object or quarantine the same version after inspection.
CREATE FUNCTION public.internal_upload_object(p_student_id uuid, p_client_submission_id uuid,
  p_reject_version text DEFAULT NULL) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  i upload_intents;
  obj storage.objects;
  done uuid;
BEGIN
  SELECT * INTO i FROM upload_intents WHERE student_id = p_student_id
    AND client_submission_id = p_client_submission_id FOR UPDATE;
  SELECT id INTO done FROM recitation_submissions WHERE student_id = p_student_id
    AND client_submission_id = p_client_submission_id;
  IF FOUND THEN RETURN jsonb_build_object('submission_id',done,'already_finalized',true); END IF;
  IF i.client_submission_id IS NULL OR i.status NOT IN ('uploading','failed') OR (i.status = 'uploading' AND i.expires_at <= now()) THEN
    RAISE EXCEPTION 'INTENT_NOT_FOUND';
  END IF;
  SELECT * INTO obj FROM storage.objects WHERE bucket_id = 'recitations' AND name = i.storage_path FOR UPDATE;
  IF NOT FOUND OR obj.version IS NULL THEN RAISE EXCEPTION 'OBJECT_NOT_FOUND'; END IF;
  IF p_reject_version IS NOT NULL THEN
    IF p_reject_version <> obj.version THEN RAISE EXCEPTION 'OBJECT_CHANGED'; END IF;
    UPDATE upload_intents SET status = 'failed' WHERE client_submission_id = p_client_submission_id;
  END IF;
  RETURN jsonb_build_object('storage_path',i.storage_path,'version',obj.version,'cleanup_required',i.status = 'failed',
    'size',(obj.metadata->>'size')::bigint,'expected',i.expected_size_bytes);
END $$;
REVOKE ALL ON FUNCTION public.internal_upload_object(uuid,uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.internal_upload_object(uuid,uuid,text) TO service_role;
