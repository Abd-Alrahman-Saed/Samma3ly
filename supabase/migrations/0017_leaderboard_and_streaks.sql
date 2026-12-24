-- Part 4: Unified Teacher–Students Leaderboard & Daily Streaks
-- Adds memorized_juz_count on teacher_student_links plus two SECURITY DEFINER RPCs:
--   1. public.rpc_set_student_memorized_juz(p_student_id uuid, p_juz_count smallint)
--   2. public.rpc_get_teacher_leaderboard(p_teacher_id uuid DEFAULT NULL)
-- Forced RLS on profiles, teacher_student_links, recitation_submissions, and
-- recitation_evaluations remains strictly unchanged.

ALTER TABLE public.teacher_student_links
  ADD COLUMN IF NOT EXISTS memorized_juz_count smallint NOT NULL DEFAULT 0
    CHECK (memorized_juz_count BETWEEN 0 AND 30);

CREATE OR REPLACE FUNCTION public.rpc_set_student_memorized_juz(
  p_student_id uuid,
  p_juz_count  smallint
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid        uuid := auth.uid();
  v_is_teacher boolean;
  v_link_id    uuid;
BEGIN
  IF v_uid IS NULL THEN
    RAISE insufficient_privilege USING MESSAGE = 'UNAUTHENTICATED';
  END IF;

  SELECT is_teacher INTO v_is_teacher
  FROM public.profiles
  WHERE id = v_uid;

  IF NOT COALESCE(v_is_teacher, false) THEN
    RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN';
  END IF;

  IF p_juz_count IS NULL OR p_juz_count < 0 OR p_juz_count > 30 THEN
    RAISE EXCEPTION 'INVALID_JUZ_COUNT' USING ERRCODE = '22023';
  END IF;

  IF p_student_id IS NULL OR p_student_id = v_uid THEN
    RAISE insufficient_privilege USING MESSAGE = 'NO_ACTIVE_LINK';
  END IF;

  UPDATE public.teacher_student_links
  SET memorized_juz_count = p_juz_count
  WHERE teacher_id = v_uid
    AND student_id = p_student_id
    AND status = 'active'
  RETURNING id INTO v_link_id;

  IF NOT FOUND THEN
    RAISE insufficient_privilege USING MESSAGE = 'NO_ACTIVE_LINK';
  END IF;

  RETURN jsonb_build_object(
    'link_id', v_link_id,
    'student_id', p_student_id,
    'memorized_juz_count', p_juz_count
  );
END $$;

CREATE OR REPLACE FUNCTION public.rpc_get_teacher_leaderboard(
  p_teacher_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid               uuid := auth.uid();
  v_caller_is_teacher boolean;
  v_caller_is_student boolean;
  v_teacher_id        uuid;
  v_is_caller_teacher boolean := false;
  v_teacher_name      text;
  v_today             date := (now() AT TIME ZONE 'Africa/Cairo')::date;
  v_entries           jsonb;
BEGIN
  IF v_uid IS NULL THEN
    RAISE insufficient_privilege USING MESSAGE = 'UNAUTHENTICATED';
  END IF;

  SELECT is_teacher, is_student
    INTO v_caller_is_teacher, v_caller_is_student
  FROM public.profiles
  WHERE id = v_uid;

  IF p_teacher_id IS NOT NULL THEN
    IF p_teacher_id = v_uid THEN
      IF NOT COALESCE(v_caller_is_teacher, false) THEN
        RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN';
      END IF;
      v_teacher_id := v_uid;
      v_is_caller_teacher := true;
    ELSE
      PERFORM 1
      FROM public.teacher_student_links
      WHERE teacher_id = p_teacher_id
        AND student_id = v_uid
        AND status = 'active';
      IF NOT FOUND THEN
        RAISE insufficient_privilege USING MESSAGE = 'NO_ACTIVE_LINK';
      END IF;
      v_teacher_id := p_teacher_id;
      v_is_caller_teacher := false;
    END IF;
  ELSE
    IF COALESCE(v_caller_is_teacher, false) THEN
      v_teacher_id := v_uid;
      v_is_caller_teacher := true;
    ELSIF COALESCE(v_caller_is_student, false) THEN
      SELECT teacher_id INTO v_teacher_id
      FROM public.teacher_student_links
      WHERE student_id = v_uid
        AND status = 'active'
      LIMIT 1;
      IF v_teacher_id IS NULL THEN
        RAISE insufficient_privilege USING MESSAGE = 'NO_ACTIVE_LINK';
      END IF;
      v_is_caller_teacher := false;
    ELSE
      RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN';
    END IF;
  END IF;

  SELECT display_name INTO v_teacher_name
  FROM public.profiles
  WHERE id = v_teacher_id;

  WITH active_students AS (
    SELECT
      l.student_id,
      l.memorized_juz_count,
      p.display_name
    FROM public.teacher_student_links l
    JOIN public.profiles p ON p.id = l.student_id
    WHERE l.teacher_id = v_teacher_id
      AND l.status = 'active'
  ),
  student_days AS (
    SELECT DISTINCT
      s.student_id,
      (s.submitted_at AT TIME ZONE 'Africa/Cairo')::date AS rec_date
    FROM public.recitation_submissions s
    JOIN active_students a ON a.student_id = s.student_id
    WHERE s.teacher_id = v_teacher_id
      AND s.status NOT IN ('withdrawn', 'cancelled')
  ),
  islands AS (
    SELECT
      student_id,
      rec_date,
      rec_date - (ROW_NUMBER() OVER (PARTITION BY student_id ORDER BY rec_date))::int AS grp
    FROM student_days
  ),
  streak_runs AS (
    SELECT
      student_id,
      COUNT(*)::int AS run_len,
      MAX(rec_date) AS run_end
    FROM islands
    GROUP BY student_id, grp
  ),
  streak_stats AS (
    SELECT
      student_id,
      COALESCE(
        MAX(run_len) FILTER (WHERE run_end IN (v_today, v_today - 1)),
        0
      )::int AS streak_days,
      COALESCE(MAX(run_len), 0)::int AS longest_streak_days
    FROM streak_runs
    GROUP BY student_id
  ),
  eval_stats AS (
    SELECT
      e.student_id,
      ROUND(AVG(e.final_score), 1)::numeric(3,1) AS overall_score,
      COUNT(*)::int AS total_evaluated_count
    FROM public.recitation_evaluations e
    JOIN active_students a ON a.student_id = e.student_id
    WHERE e.teacher_id = v_teacher_id
      AND e.status = 'published'
    GROUP BY e.student_id
  ),
  ranked AS (
    SELECT
      ROW_NUMBER() OVER (
        ORDER BY
          COALESCE(st.streak_days, 0) DESC,
          ev.overall_score DESC NULLS LAST,
          a.memorized_juz_count DESC,
          a.display_name ASC
      )::int AS rank,
      a.student_id,
      a.display_name,
      COALESCE(st.streak_days, 0)::int AS streak_days,
      COALESCE(st.longest_streak_days, 0)::int AS longest_streak_days,
      ev.overall_score,
      a.memorized_juz_count,
      COALESCE(ev.total_evaluated_count, 0)::int AS total_evaluated_count
    FROM active_students a
    LEFT JOIN streak_stats st ON st.student_id = a.student_id
    LEFT JOIN eval_stats ev ON ev.student_id = a.student_id
  )
  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'rank', r.rank,
        'student_id', CASE WHEN v_is_caller_teacher THEN r.student_id ELSE NULL END,
        'display_name', r.display_name,
        'is_me', (r.student_id = v_uid),
        'streak_days', r.streak_days,
        'longest_streak_days', r.longest_streak_days,
        'overall_score', r.overall_score,
        'memorized_juz_count', r.memorized_juz_count,
        'total_evaluated_count', r.total_evaluated_count
      )
      ORDER BY r.rank ASC
    ),
    '[]'::jsonb
  )
  INTO v_entries
  FROM ranked r;

  RETURN jsonb_build_object(
    'teacher_id', v_teacher_id,
    'teacher_display_name', COALESCE(v_teacher_name, ''),
    'generated_at', now(),
    'entries', v_entries
  );
END $$;

REVOKE ALL ON FUNCTION public.rpc_set_student_memorized_juz(uuid, smallint)
  FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.rpc_set_student_memorized_juz(uuid, smallint)
  TO authenticated;

REVOKE ALL ON FUNCTION public.rpc_get_teacher_leaderboard(uuid)
  FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.rpc_get_teacher_leaderboard(uuid)
  TO authenticated;
