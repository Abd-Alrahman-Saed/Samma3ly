-- Part 5 Follow-up: Allow students to update their own cloud memorized_juz_count
-- on their active teacher_student_links row via rpc_set_student_memorized_juz,
-- while keeping teacher updates intact and strictly blocking peer-student edits.

CREATE OR REPLACE FUNCTION public.rpc_set_student_memorized_juz(
  p_student_id uuid,
  p_juz_count  smallint
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid               uuid := auth.uid();
  v_caller_is_teacher boolean;
  v_caller_is_student boolean;
  v_target_student_id uuid;
  v_link_id           uuid;
BEGIN
  IF v_uid IS NULL THEN
    RAISE insufficient_privilege USING MESSAGE = 'UNAUTHENTICATED';
  END IF;

  IF p_juz_count IS NULL OR p_juz_count < 0 OR p_juz_count > 30 THEN
    RAISE EXCEPTION 'INVALID_JUZ_COUNT' USING ERRCODE = '22023';
  END IF;

  SELECT is_teacher, is_student
    INTO v_caller_is_teacher, v_caller_is_student
  FROM public.profiles
  WHERE id = v_uid;

  IF p_student_id IS NULL OR p_student_id = v_uid THEN
    IF NOT COALESCE(v_caller_is_student, false) THEN
      RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN';
    END IF;
    v_target_student_id := v_uid;
    UPDATE public.teacher_student_links
    SET memorized_juz_count = p_juz_count
    WHERE student_id = v_uid
      AND status = 'active'
    RETURNING id INTO v_link_id;
  ELSE
    IF NOT COALESCE(v_caller_is_teacher, false) THEN
      RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN';
    END IF;
    v_target_student_id := p_student_id;
    UPDATE public.teacher_student_links
    SET memorized_juz_count = p_juz_count
    WHERE teacher_id = v_uid
      AND student_id = p_student_id
      AND status = 'active'
    RETURNING id INTO v_link_id;
  END IF;

  IF v_link_id IS NULL THEN
    RAISE insufficient_privilege USING MESSAGE = 'NO_ACTIVE_LINK';
  END IF;

  RETURN jsonb_build_object(
    'link_id', v_link_id,
    'student_id', v_target_student_id,
    'memorized_juz_count', p_juz_count
  );
END $$;
