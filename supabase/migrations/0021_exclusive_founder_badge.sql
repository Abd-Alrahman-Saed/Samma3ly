-- Exclusive Founder Badge: Legend of Samma3ly
-- Permanent, non-transferable, backend-enforced application-level privilege
-- bound to the verified founder account (abdalrahmansaed2014@gmail.com).

-- 1. Add immutable backend-managed is_founder flag on public.profiles.
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS is_founder boolean NOT NULL DEFAULT false;

-- Helper trigger function: resolves founder status strictly from verified
-- auth.users email bound to NEW.id. Never trusts client input.
CREATE OR REPLACE FUNCTION private.enforce_founder_flag() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_is_verified_founder boolean := false;
BEGIN
  SELECT EXISTS (
    SELECT 1
    FROM auth.users u
    WHERE u.id = NEW.id
      AND lower(COALESCE(u.email, '')) = 'abdalrahmansaed2014@gmail.com'
      AND (u.email_confirmed_at IS NOT NULL OR u.confirmed_at IS NOT NULL)
  ) INTO v_is_verified_founder;

  NEW.is_founder := v_is_verified_founder;
  RETURN NEW;
END $$;

REVOKE ALL ON FUNCTION private.enforce_founder_flag()
  FROM PUBLIC, anon, authenticated;

-- Extend guard_profile so authenticated clients cannot attempt to mutate is_founder.
CREATE OR REPLACE FUNCTION public.guard_profile() RETURNS trigger
LANGUAGE plpgsql SET search_path = public, pg_temp AS $$
BEGIN
  IF current_user NOT IN ('postgres','service_role') AND (
    NEW.id IS DISTINCT FROM OLD.id OR NEW.created_at IS DISTINCT FROM OLD.created_at
    OR NEW.is_operator IS DISTINCT FROM OLD.is_operator
    OR NEW.is_founder IS DISTINCT FROM OLD.is_founder
    OR (OLD.is_minor AND (NEW.is_minor IS NOT TRUE OR NEW.guardian_consent_confirmed IS NOT TRUE
        OR NEW.guardian_consent_at IS DISTINCT FROM OLD.guardian_consent_at))
  ) THEN
    RAISE insufficient_privilege USING MESSAGE = 'PROFILE_FIELD_FORBIDDEN';
  END IF;
  RETURN NEW;
END $$;

REVOKE ALL ON FUNCTION public.guard_profile() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_profiles_founder_immutable ON public.profiles;
CREATE TRIGGER trg_profiles_founder_immutable
  BEFORE INSERT OR UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION private.enforce_founder_flag();

-- Idempotent backfill for existing founder profile (if already registered).
UPDATE public.profiles p
SET is_founder = true
FROM auth.users u
WHERE u.id = p.id
  AND lower(COALESCE(u.email, '')) = 'abdalrahmansaed2014@gmail.com'
  AND (u.email_confirmed_at IS NOT NULL OR u.confirmed_at IS NOT NULL);

-- 2. Extend badge_definitions to support exclusive 'founder' kind and seed Legend of Samma3ly.
ALTER TABLE public.badge_definitions
  DROP CONSTRAINT IF EXISTS badge_definitions_kind_check;

ALTER TABLE public.badge_definitions
  ADD CONSTRAINT badge_definitions_kind_check
    CHECK (kind IN ('streak', 'teacher_award', 'founder'));

ALTER TABLE public.badge_definitions
  DROP CONSTRAINT IF EXISTS chk_badge_definitions_streak_threshold;

ALTER TABLE public.badge_definitions
  ADD CONSTRAINT chk_badge_definitions_streak_threshold CHECK (
    (kind = 'streak' AND streak_threshold IS NOT NULL AND streak_threshold > 0)
    OR (kind IN ('teacher_award', 'founder') AND streak_threshold IS NULL)
  );

INSERT INTO public.badge_definitions
  (code, kind, title_ar, description_ar, icon_key, streak_threshold, sort_order)
VALUES (
  'founder_legend_of_samma3ly',
  'founder',
  'Legend of Samma3ly',
  'The one who started the journey.',
  'crown',
  NULL,
  0
)
ON CONFLICT (code) DO UPDATE SET
  kind             = EXCLUDED.kind,
  title_ar         = EXCLUDED.title_ar,
  description_ar   = EXCLUDED.description_ar,
  icon_key         = EXCLUDED.icon_key,
  streak_threshold = EXCLUDED.streak_threshold,
  sort_order       = EXCLUDED.sort_order;

-- 3. Update rpc_get_student_profile_summary to include is_founder and always
-- prepend the exclusive Founder Badge for the founder account.
CREATE OR REPLACE FUNCTION public.rpc_get_student_profile_summary(
  p_student_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid                 uuid := auth.uid();
  v_caller_is_teacher   boolean;
  v_caller_is_student   boolean;
  v_student_id          uuid;
  v_teacher_id          uuid;
  v_link_id             uuid;
  v_memorized_juz       smallint;
  v_student_name        text;
  v_student_is_founder  boolean := false;
  v_student_created_at  timestamptz;
  v_teacher_name        text;
  v_today               date := (now() AT TIME ZONE 'Africa/Cairo')::date;
  v_rank                integer := 0;
  v_total_peers         integer := 0;
  v_streak_days         integer := 0;
  v_longest_streak_days integer := 0;
  v_overall_score       numeric(3,1);
  v_total_evaluated     integer := 0;
  v_badge_count         integer := 0;
  v_earned_badges       jsonb;
  v_founder_badge       jsonb;
  v_locked_badges       jsonb;
  v_next_milestone      jsonb;
BEGIN
  IF v_uid IS NULL THEN
    RAISE insufficient_privilege USING MESSAGE = 'UNAUTHENTICATED';
  END IF;

  SELECT is_teacher, is_student
    INTO v_caller_is_teacher, v_caller_is_student
  FROM public.profiles
  WHERE id = v_uid;

  IF p_student_id IS NULL OR p_student_id = v_uid THEN
    IF NOT COALESCE(v_caller_is_student, false) THEN
      RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN';
    END IF;
    v_student_id := v_uid;
    SELECT l.id, l.teacher_id, l.memorized_juz_count
      INTO v_link_id, v_teacher_id, v_memorized_juz
    FROM public.teacher_student_links l
    WHERE l.student_id = v_student_id
      AND l.status = 'active'
    LIMIT 1;
    IF v_link_id IS NULL THEN
      RAISE insufficient_privilege USING MESSAGE = 'NO_ACTIVE_LINK';
    END IF;
  ELSE
    IF NOT COALESCE(v_caller_is_teacher, false) THEN
      RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN';
    END IF;
    v_student_id := p_student_id;
    v_teacher_id := v_uid;
    SELECT l.id, l.memorized_juz_count
      INTO v_link_id, v_memorized_juz
    FROM public.teacher_student_links l
    WHERE l.teacher_id = v_teacher_id
      AND l.student_id = v_student_id
      AND l.status = 'active';
    IF v_link_id IS NULL THEN
      RAISE insufficient_privilege USING MESSAGE = 'NO_ACTIVE_LINK';
    END IF;
  END IF;

  SELECT display_name, is_founder, created_at
    INTO v_student_name, v_student_is_founder, v_student_created_at
  FROM public.profiles
  WHERE id = v_student_id;

  SELECT display_name INTO v_teacher_name FROM public.profiles WHERE id = v_teacher_id;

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
      COUNT(*) OVER ()::int AS total_peers,
      a.student_id,
      COALESCE(st.streak_days, 0)::int AS streak_days,
      COALESCE(st.longest_streak_days, 0)::int AS longest_streak_days,
      ev.overall_score,
      COALESCE(ev.total_evaluated_count, 0)::int AS total_evaluated_count
    FROM active_students a
    LEFT JOIN streak_stats st ON st.student_id = a.student_id
    LEFT JOIN eval_stats ev ON ev.student_id = a.student_id
  )
  SELECT
    r.rank, r.total_peers, r.streak_days, r.longest_streak_days,
    r.overall_score, r.total_evaluated_count
  INTO
    v_rank, v_total_peers, v_streak_days, v_longest_streak_days,
    v_overall_score, v_total_evaluated
  FROM ranked r
  WHERE r.student_id = v_student_id;

  SELECT
    COUNT(*)::int,
    COALESCE(
      jsonb_agg(
        jsonb_build_object(
          'id', sb.id,
          'badge_code', bd.code,
          'kind', bd.kind,
          'title_ar', bd.title_ar,
          'description_ar', bd.description_ar,
          'icon_key', bd.icon_key,
          'streak_threshold', bd.streak_threshold,
          'awarded_by_name', aw.display_name,
          'note_ar', sb.note_ar,
          'earned_at', sb.earned_at
        )
        ORDER BY sb.earned_at DESC, bd.sort_order ASC
      ),
      '[]'::jsonb
    )
  INTO v_badge_count, v_earned_badges
  FROM public.student_badges sb
  JOIN public.badge_definitions bd ON bd.code = sb.badge_code
  LEFT JOIN public.profiles aw ON aw.id = sb.awarded_by
  WHERE sb.link_id = v_link_id;

  IF COALESCE(v_student_is_founder, false) THEN
    SELECT jsonb_build_object(
      'id', 'founder:' || v_student_id::text,
      'badge_code', bd.code,
      'kind', bd.kind,
      'title_ar', bd.title_ar,
      'description_ar', bd.description_ar,
      'icon_key', bd.icon_key,
      'streak_threshold', NULL,
      'awarded_by_name', NULL,
      'note_ar', NULL,
      'earned_at', COALESCE(v_student_created_at, now())
    )
    INTO v_founder_badge
    FROM public.badge_definitions bd
    WHERE bd.code = 'founder_legend_of_samma3ly';

    IF v_founder_badge IS NOT NULL THEN
      v_earned_badges := jsonb_build_array(v_founder_badge) || v_earned_badges;
      v_badge_count := v_badge_count + 1;
    END IF;
  END IF;

  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'code', bd.code,
        'kind', bd.kind,
        'title_ar', bd.title_ar,
        'description_ar', bd.description_ar,
        'icon_key', bd.icon_key,
        'streak_threshold', bd.streak_threshold,
        'sort_order', bd.sort_order
      )
      ORDER BY bd.streak_threshold ASC
    ),
    '[]'::jsonb
  )
  INTO v_locked_badges
  FROM public.badge_definitions bd
  WHERE bd.kind = 'streak'
    AND NOT EXISTS (
      SELECT 1
      FROM public.student_badges sb
      WHERE sb.link_id = v_link_id
        AND sb.badge_code = bd.code
        AND sb.awarded_by IS NULL
    );

  SELECT jsonb_build_object(
    'code', bd.code,
    'title_ar', bd.title_ar,
    'description_ar', bd.description_ar,
    'icon_key', bd.icon_key,
    'streak_threshold', bd.streak_threshold,
    'days_remaining', GREATEST(bd.streak_threshold - v_streak_days, 0)
  )
  INTO v_next_milestone
  FROM public.badge_definitions bd
  WHERE bd.kind = 'streak'
    AND NOT EXISTS (
      SELECT 1
      FROM public.student_badges sb
      WHERE sb.link_id = v_link_id
        AND sb.badge_code = bd.code
        AND sb.awarded_by IS NULL
    )
  ORDER BY bd.streak_threshold ASC
  LIMIT 1;

  RETURN jsonb_build_object(
    'student_id', v_student_id,
    'display_name', COALESCE(v_student_name, ''),
    'is_founder', COALESCE(v_student_is_founder, false),
    'teacher_id', v_teacher_id,
    'teacher_display_name', COALESCE(v_teacher_name, ''),
    'link_id', v_link_id,
    'rank', COALESCE(v_rank, 0),
    'total_peers', COALESCE(v_total_peers, 0),
    'streak_days', COALESCE(v_streak_days, 0),
    'longest_streak_days', COALESCE(v_longest_streak_days, 0),
    'overall_score', v_overall_score,
    'memorized_juz_count', COALESCE(v_memorized_juz, 0),
    'total_evaluated_count', COALESCE(v_total_evaluated, 0),
    'badge_count', COALESCE(v_badge_count, 0),
    'next_streak_milestone', v_next_milestone,
    'earned_badges', v_earned_badges,
    'locked_streak_badges', v_locked_badges
  );
END $$;

-- 4. Update rpc_get_teacher_leaderboard to expose is_founder and include the
-- founder badge in badge_count while keeping student_id stripped for students.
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
      l.id AS link_id,
      l.student_id,
      l.memorized_juz_count,
      p.display_name,
      p.is_founder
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
  badge_stats AS (
    SELECT
      sb.student_id,
      COUNT(*)::int AS badge_count
    FROM public.student_badges sb
    JOIN active_students a ON a.link_id = sb.link_id
    GROUP BY sb.student_id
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
      a.is_founder,
      COALESCE(st.streak_days, 0)::int AS streak_days,
      COALESCE(st.longest_streak_days, 0)::int AS longest_streak_days,
      ev.overall_score,
      a.memorized_juz_count,
      COALESCE(ev.total_evaluated_count, 0)::int AS total_evaluated_count,
      COALESCE(bg.badge_count, 0)::int + (CASE WHEN a.is_founder THEN 1 ELSE 0 END) AS badge_count
    FROM active_students a
    LEFT JOIN streak_stats st ON st.student_id = a.student_id
    LEFT JOIN eval_stats ev ON ev.student_id = a.student_id
    LEFT JOIN badge_stats bg ON bg.student_id = a.student_id
  )
  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'rank', r.rank,
        'student_id', CASE WHEN v_is_caller_teacher THEN r.student_id ELSE NULL END,
        'display_name', r.display_name,
        'is_me', (r.student_id = v_uid),
        'is_founder', r.is_founder,
        'streak_days', r.streak_days,
        'longest_streak_days', r.longest_streak_days,
        'overall_score', r.overall_score,
        'memorized_juz_count', r.memorized_juz_count,
        'total_evaluated_count', r.total_evaluated_count,
        'badge_count', r.badge_count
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
