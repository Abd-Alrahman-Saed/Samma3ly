-- Unified Teacher-Students Leaderboard & Streaks tests (AC-1..AC-5).
-- Run with `supabase test db` against a disposable local stack; all fixtures roll back.
BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = public, extensions, pg_temp;
SELECT plan(35);

CREATE FUNCTION pg_temp.keep(k text, v text) RETURNS void LANGUAGE sql AS $$
  SELECT set_config('fixture.' || k, v, true);
$$;
CREATE FUNCTION pg_temp.val(k text) RETURNS text LANGUAGE sql AS $$
  SELECT current_setting('fixture.' || k);
$$;
CREATE FUNCTION pg_temp.uid(k text) RETURNS uuid LANGUAGE sql AS $$
  SELECT pg_temp.val(k)::uuid;
$$;
CREATE FUNCTION pg_temp.login(k text) RETURNS void LANGUAGE sql AS $$
  SELECT set_config('request.jwt.claims',
    jsonb_build_object('sub', pg_temp.uid(k), 'role', 'authenticated')::text, true);
$$;

-- Helper: timestamp at a given Cairo local date + HH:MM:SS.
CREATE FUNCTION pg_temp.cairo_ts(days_offset int, hhmmss text DEFAULT '12:00:00')
RETURNS timestamptz LANGUAGE sql AS $$
  SELECT (((now() AT TIME ZONE 'Africa/Cairo')::date + days_offset)::text
          || ' ' || hhmmss)::timestamp AT TIME ZONE 'Africa/Cairo';
$$;

SELECT pg_temp.keep(k, gen_random_uuid()::text)
FROM unnest(ARRAY[
  'teacher_a','teacher_b','dual_user',
  's1','s2','s3','s4','s_ended','s_unlinked',
  'link_1','link_2','link_3','link_4','link_ended','link_dual_as_student',
  'sub_1a','sub_1b','sub_1c','sub_2a','sub_2b','sub_3a','sub_4a','sub_4b','sub_4c','sub_4d'
]) k;

-- Synthetic users with sensitive columns (phone, is_minor) that MUST NEVER leak.
INSERT INTO auth.users (id, raw_user_meta_data) VALUES
  (pg_temp.uid('teacher_a'), '{"name":"الشيخ أحمد"}'),
  (pg_temp.uid('teacher_b'), '{"name":"الشيخ بلال"}'),
  (pg_temp.uid('dual_user'), '{"name":"معلم وطالب"}'),
  (pg_temp.uid('s1'), '{"name":"أحمد"}'),
  (pg_temp.uid('s2'), '{"name":"باسم"}'),
  (pg_temp.uid('s3'), '{"name":"جهاد"}'),
  (pg_temp.uid('s4'), '{"name":"داليا"}'),
  (pg_temp.uid('s_ended'), '{"name":"منتهي"}'),
  (pg_temp.uid('s_unlinked'), '{"name":"غير مرتبط"}');

UPDATE profiles SET is_teacher = true, phone = '+201000000001'
  WHERE id IN (pg_temp.uid('teacher_a'), pg_temp.uid('teacher_b'));
UPDATE profiles SET is_teacher = true, is_student = true
  WHERE id = pg_temp.uid('dual_user');
UPDATE profiles SET is_student = true, phone = '+201099999999',
  is_minor = true, guardian_consent_confirmed = true, guardian_consent_at = now()
  WHERE id = pg_temp.uid('s1');
UPDATE profiles SET is_student = true, phone = '+201088888888'
  WHERE id IN (pg_temp.uid('s2'), pg_temp.uid('s3'), pg_temp.uid('s4'),
               pg_temp.uid('s_ended'), pg_temp.uid('s_unlinked'));

INSERT INTO teacher_student_links (id, teacher_id, student_id, status) VALUES
  (pg_temp.uid('link_1'), pg_temp.uid('teacher_a'), pg_temp.uid('s1'), 'active'),
  (pg_temp.uid('link_2'), pg_temp.uid('teacher_a'), pg_temp.uid('s2'), 'active'),
  (pg_temp.uid('link_3'), pg_temp.uid('teacher_a'), pg_temp.uid('s3'), 'active'),
  (pg_temp.uid('link_4'), pg_temp.uid('teacher_a'), pg_temp.uid('s4'), 'active'),
  (pg_temp.uid('link_ended'), pg_temp.uid('teacher_a'), pg_temp.uid('s_ended'), 'ended'),
  (pg_temp.uid('link_dual_as_student'), pg_temp.uid('teacher_b'), pg_temp.uid('dual_user'), 'active');

-- 1. AC-1: Schema default & CHECK (0..30) on memorized_juz_count.
SELECT is(
  (SELECT memorized_juz_count FROM teacher_student_links WHERE id = pg_temp.uid('link_1')),
  0::smallint,
  'AC-1: memorized_juz_count defaults to 0'
);
SELECT throws_ok(
  format('UPDATE teacher_student_links SET memorized_juz_count = -1 WHERE id = %L', pg_temp.uid('link_1')),
  '23514', NULL, 'AC-1: negative memorized_juz_count rejected by CHECK'
);
SELECT throws_ok(
  format('UPDATE teacher_student_links SET memorized_juz_count = 31 WHERE id = %L', pg_temp.uid('link_1')),
  '23514', NULL, 'AC-1: memorized_juz_count > 30 rejected by CHECK'
);

-- 2. AC-2: rpc_set_student_memorized_juz authorization & validation.
SET LOCAL ROLE anon;
SELECT throws_ok(
  format('SELECT rpc_set_student_memorized_juz(%L, 5::smallint)', pg_temp.uid('s1')),
  '42501', NULL, 'AC-2: anon cannot call rpc_set_student_memorized_juz'
);

SET LOCAL ROLE authenticated;
SELECT pg_temp.login('s1');
SELECT throws_ok(
  format('SELECT rpc_set_student_memorized_juz(%L, 5::smallint)', pg_temp.uid('s2')),
  '42501', 'FORBIDDEN', 'AC-2: student cannot call rpc_set_student_memorized_juz'
);

SELECT pg_temp.login('teacher_b');
SELECT throws_ok(
  format('SELECT rpc_set_student_memorized_juz(%L, 5::smallint)', pg_temp.uid('s1')),
  '42501', 'NO_ACTIVE_LINK', 'AC-2: unrelated teacher rejected with NO_ACTIVE_LINK'
);

SELECT pg_temp.login('teacher_a');
SELECT throws_ok(
  format('SELECT rpc_set_student_memorized_juz(%L, 5::smallint)', pg_temp.uid('s_ended')),
  '42501', 'NO_ACTIVE_LINK', 'AC-2: ended link rejected with NO_ACTIVE_LINK'
);
SELECT throws_ok(
  format('SELECT rpc_set_student_memorized_juz(%L, 31::smallint)', pg_temp.uid('s1')),
  '22023', 'INVALID_JUZ_COUNT', 'AC-2: out-of-range juz (>30) rejected'
);
SELECT throws_ok(
  format('SELECT rpc_set_student_memorized_juz(%L, (-1)::smallint)', pg_temp.uid('s1')),
  '22023', 'INVALID_JUZ_COUNT', 'AC-2: out-of-range juz (<0) rejected'
);

-- Happy path: Teacher A sets memorized_juz_count for s1=10, s2=15, s3=5, s4=20.
SELECT is(
  (rpc_set_student_memorized_juz(pg_temp.uid('s1'), 10::smallint)->>'memorized_juz_count')::int,
  10,
  'AC-2: teacher updates active student memorized_juz_count'
);
SELECT rpc_set_student_memorized_juz(pg_temp.uid('s2'), 15::smallint);
SELECT rpc_set_student_memorized_juz(pg_temp.uid('s3'), 5::smallint);
SELECT rpc_set_student_memorized_juz(pg_temp.uid('s4'), 20::smallint);

-- Seed submissions & evaluations (as postgres) to test streak edge cases & 4-level tie-breaking:
-- s1 ("أحمد"): 2-day active streak (yesterday + today, including a live_call & duplicate same-day submission),
--              plus Cairo midnight boundary (yesterday 23:30 Cairo & today 00:15 Cairo), overall_score = 9.0.
-- s2 ("باسم"): 2-day active streak (2 days ago + yesterday — still active because latest is yesterday!),
--              plus withdrawn submission today (must be ignored), overall_score = 9.0, memorized_juz_count = 15 (> s1's 10!).
--              => s2 must rank #1 above s1 (#2) via memorized_juz_count tie-breaker!
-- s3 ("جهاد"): 0 active streak (3-day historical streak ending 3 days ago => longest=3, active=0),
--              overall_score = 9.5 (highest score, but streak=0 ranks below streak=2!).
-- s4 ("داليا"): 0 active streak, cancelled submission today (ignored), overall_score = NULL, memorized_juz_count = 20.
--              => ranks #4 below s3 (#3) because NULLS LAST on overall_score.
RESET ROLE;

INSERT INTO recitation_submissions (
  id, client_submission_id, link_id, teacher_id, student_id,
  submission_mode, recitation_type, selection_mode, portion_label_ar,
  audio_storage_path, audio_size_bytes, audio_duration_sec, audio_status, audio_expires_at,
  status, submitted_at
) VALUES
  -- s1: yesterday 23:30 Cairo (audio) + today 00:15 Cairo (live_call) + today 14:00 Cairo (duplicate day, يُعاد)
  (pg_temp.uid('sub_1a'), gen_random_uuid(), pg_temp.uid('link_1'), pg_temp.uid('teacher_a'), pg_temp.uid('s1'),
   'audio_recording', 'revision', 'full_surah', 'سورة الإخلاص',
   'u/s1/1.m4a', 1024, 30, 'available', now() + interval '14 days',
   'evaluated', pg_temp.cairo_ts(-1, '23:30:00')),
  (pg_temp.uid('sub_1b'), gen_random_uuid(), pg_temp.uid('link_1'), pg_temp.uid('teacher_a'), pg_temp.uid('s1'),
   'live_call', 'revision', 'full_surah', 'سورة الفلق',
   NULL, NULL, NULL, 'none', NULL,
   'evaluated', pg_temp.cairo_ts(0, '00:15:00')),
  (pg_temp.uid('sub_1c'), gen_random_uuid(), pg_temp.uid('link_1'), pg_temp.uid('teacher_a'), pg_temp.uid('s1'),
   'audio_recording', 'new_memorization', 'full_surah', 'سورة الناس',
   'u/s1/2.m4a', 1024, 30, 'available', now() + interval '14 days',
   'evaluated', pg_temp.cairo_ts(0, '14:00:00')),

  -- s2: -2 days + -1 day (active streak = 2 because latest is yesterday) + withdrawn today (must NOT make streak 3)
  (pg_temp.uid('sub_2a'), gen_random_uuid(), pg_temp.uid('link_2'), pg_temp.uid('teacher_a'), pg_temp.uid('s2'),
   'live_call', 'revision', 'full_surah', 'سورة الإخلاص',
   NULL, NULL, NULL, 'none', NULL,
   'evaluated', pg_temp.cairo_ts(-2, '10:00:00')),
  (pg_temp.uid('sub_2b'), gen_random_uuid(), pg_temp.uid('link_2'), pg_temp.uid('teacher_a'), pg_temp.uid('s2'),
   'live_call', 'revision', 'full_surah', 'سورة الفلق',
   NULL, NULL, NULL, 'none', NULL,
   'evaluated', pg_temp.cairo_ts(-1, '10:00:00')),
  (gen_random_uuid(), gen_random_uuid(), pg_temp.uid('link_2'), pg_temp.uid('teacher_a'), pg_temp.uid('s2'),
   'audio_recording', 'revision', 'full_surah', 'سورة الناس',
   'u/s2/w.m4a', 1024, 30, 'available', now() + interval '14 days',
   'withdrawn', pg_temp.cairo_ts(0, '10:00:00')),

  -- s3: 3 consecutive days ending 3 days ago (-5, -4, -3) => active streak = 0, longest = 3
  (pg_temp.uid('sub_3a'), gen_random_uuid(), pg_temp.uid('link_3'), pg_temp.uid('teacher_a'), pg_temp.uid('s3'),
   'live_call', 'revision', 'full_surah', 'سورة الإخلاص',
   NULL, NULL, NULL, 'none', NULL,
   'evaluated', pg_temp.cairo_ts(-5, '12:00:00')),
  (gen_random_uuid(), gen_random_uuid(), pg_temp.uid('link_3'), pg_temp.uid('teacher_a'), pg_temp.uid('s3'),
   'live_call', 'revision', 'full_surah', 'سورة الفلق',
   NULL, NULL, NULL, 'none', NULL,
   'evaluated', pg_temp.cairo_ts(-4, '12:00:00')),
  (gen_random_uuid(), gen_random_uuid(), pg_temp.uid('link_3'), pg_temp.uid('teacher_a'), pg_temp.uid('s3'),
   'live_call', 'revision', 'full_surah', 'سورة الناس',
   NULL, NULL, NULL, 'none', NULL,
   'evaluated', pg_temp.cairo_ts(-3, '12:00:00')),

  -- s4: cancelled submission today (must NOT count toward streak)
  (pg_temp.uid('sub_4a'), gen_random_uuid(), pg_temp.uid('link_4'), pg_temp.uid('teacher_a'), pg_temp.uid('s4'),
   'audio_recording', 'revision', 'full_surah', 'سورة الإخلاص',
   'u/s4/c.m4a', 1024, 30, 'available', now() + interval '14 days',
   'cancelled', pg_temp.cairo_ts(0, '11:00:00'));

INSERT INTO recitation_evaluations (
  submission_id, teacher_id, student_id, status, recitation_outcome,
  memorization_score, tajweed_score, fluency_score, accuracy_score, final_score, published_at
) VALUES
  -- s1: 9.0 + 9.0 (including a يُعاد outcome) => avg 9.0, total_evaluated = 2
  (pg_temp.uid('sub_1a'), pg_temp.uid('teacher_a'), pg_temp.uid('s1'), 'published', 'اجتاز', 9.0, 9.0, 9.0, 9.0, 9.0, now()),
  (pg_temp.uid('sub_1c'), pg_temp.uid('teacher_a'), pg_temp.uid('s1'), 'published', 'يُعاد', 9.0, 9.0, 9.0, 9.0, 9.0, now()),
  -- s2: 9.0 => avg 9.0, total_evaluated = 1
  (pg_temp.uid('sub_2a'), pg_temp.uid('teacher_a'), pg_temp.uid('s2'), 'published', 'اجتاز', 9.0, 9.0, 9.0, 9.0, 9.0, now()),
  -- s3: 9.5 => avg 9.5, total_evaluated = 1
  (pg_temp.uid('sub_3a'), pg_temp.uid('teacher_a'), pg_temp.uid('s3'), 'published', 'اجتاز', 9.5, 9.5, 9.5, 9.5, 9.5, now());

-- 3. AC-3: Authorization checks on rpc_get_teacher_leaderboard.
SET LOCAL ROLE anon;
SELECT throws_ok(
  'SELECT rpc_get_teacher_leaderboard()',
  '42501', NULL, 'AC-3: anon cannot call rpc_get_teacher_leaderboard'
);

SET LOCAL ROLE authenticated;
SELECT pg_temp.login('s_unlinked');
SELECT throws_ok(
  'SELECT rpc_get_teacher_leaderboard()',
  '42501', 'NO_ACTIVE_LINK', 'AC-3: unlinked student gets NO_ACTIVE_LINK'
);
SELECT throws_ok(
  format('SELECT rpc_get_teacher_leaderboard(%L)', pg_temp.uid('teacher_a')),
  '42501', 'NO_ACTIVE_LINK', 'AC-3: unlinked student passing teacher_id gets NO_ACTIVE_LINK'
);

SELECT pg_temp.login('s_ended');
SELECT throws_ok(
  'SELECT rpc_get_teacher_leaderboard()',
  '42501', 'NO_ACTIVE_LINK', 'AC-3: ended-link student gets NO_ACTIVE_LINK'
);

SELECT pg_temp.login('s1');
SELECT throws_ok(
  format('SELECT rpc_get_teacher_leaderboard(%L)', pg_temp.uid('teacher_b')),
  '42501', 'NO_ACTIVE_LINK', 'AC-3: student cannot view another teacher leaderboard'
);

SELECT pg_temp.login('teacher_b');
SELECT throws_ok(
  format('SELECT rpc_get_teacher_leaderboard(%L)', pg_temp.uid('teacher_a')),
  '42501', 'NO_ACTIVE_LINK', 'AC-3: teacher cannot view another teacher leaderboard'
);

-- 4. AC-3 Privacy: Student caller sees circle, NO phone/is_minor/submissions, student_id IS NULL, is_me accurate,
--    and direct profiles RLS still blocks peer student rows.
SELECT pg_temp.login('s1');
SELECT is(
  (SELECT count(*) FROM profiles WHERE id = pg_temp.uid('s2')),
  0::bigint,
  'AC-3: Forced RLS on profiles still blocks peer student direct SELECT'
);

SELECT pg_temp.keep('student_lb', rpc_get_teacher_leaderboard()::text);
SELECT is(
  jsonb_array_length((pg_temp.val('student_lb')::jsonb)->'entries'),
  4,
  'AC-3: active student sees all 4 active students in teacher circle (ended excluded)'
);
SELECT is(
  (SELECT count(*) FROM jsonb_array_elements((pg_temp.val('student_lb')::jsonb)->'entries') e
   WHERE e->>'student_id' IS NOT NULL),
  0::bigint,
  'AC-3: student caller never receives student_id UUIDs'
);
SELECT is(
  (SELECT count(*) FROM jsonb_array_elements((pg_temp.val('student_lb')::jsonb)->'entries') e
   WHERE e ? 'phone' OR e ? 'is_minor' OR e ? 'submissions'),
  0::bigint,
  'AC-3: leaderboard entries never expose phone, is_minor, or submissions'
);
SELECT is(
  (SELECT e->>'display_name' FROM jsonb_array_elements((pg_temp.val('student_lb')::jsonb)->'entries') e
   WHERE (e->>'is_me')::boolean = true),
  'أحمد',
  'AC-3: is_me accurately identifies the calling student row'
);

-- 5. AC-4 & AC-5: Teacher caller sees student_id + exact streak edge cases + strict 4-level ranking order.
SELECT pg_temp.login('teacher_a');
SELECT pg_temp.keep('teacher_lb', rpc_get_teacher_leaderboard()::text);

SELECT is(
  (SELECT count(*) FROM jsonb_array_elements((pg_temp.val('teacher_lb')::jsonb)->'entries') e
   WHERE e->>'student_id' IS NOT NULL),
  4::bigint,
  'AC-3: teacher caller receives student_id for all active students'
);

-- Ranking order check: #1 باسم (streak 2, score 9.0, juz 15), #2 أحمد (streak 2, score 9.0, juz 10),
--                      #3 جهاد (streak 0, score 9.5, juz 5),  #4 داليا (streak 0, score NULL, juz 20).
SELECT is(
  (SELECT array_agg(e->>'display_name' ORDER BY (e->>'rank')::int)
   FROM jsonb_array_elements((pg_temp.val('teacher_lb')::jsonb)->'entries') e),
  ARRAY['باسم', 'أحمد', 'جهاد', 'داليا'],
  'AC-5: strict ranking order (streak DESC, score DESC NULLS LAST, juz DESC, name ASC)'
);

-- Rank #1 باسم: yesterday-ending streak stays active (=2), withdrawn today ignored.
SELECT is(
  (((pg_temp.val('teacher_lb')::jsonb)->'entries'->0)->>'streak_days')::int,
  2,
  'AC-4: yesterday-ending streak remains active and withdrawn submission excluded'
);
SELECT is(
  (((pg_temp.val('teacher_lb')::jsonb)->'entries'->0)->>'memorized_juz_count')::int,
  15,
  'AC-5: rank #1 reflects updated memorized_juz_count (15)'
);

-- Rank #2 أحمد: Cairo midnight boundary (23:30 yesterday + 00:15 today live_call) + same-day duplicate = streak 2.
SELECT is(
  (((pg_temp.val('teacher_lb')::jsonb)->'entries'->1)->>'streak_days')::int,
  2,
  'AC-4: Cairo midnight boundary, live_call, and same-day dedup yield streak_days = 2'
);
SELECT is(
  (((pg_temp.val('teacher_lb')::jsonb)->'entries'->1)->>'overall_score')::numeric,
  9.0,
  'AC-4: overall_score averages published evaluations including يُعاد'
);
SELECT is(
  (((pg_temp.val('teacher_lb')::jsonb)->'entries'->1)->>'total_evaluated_count')::int,
  2,
  'AC-4: total_evaluated_count counts published evaluations'
);

-- Rank #3 جهاد: 3-day streak ended 3 days ago => active streak 0, longest_streak_days 3.
SELECT is(
  (((pg_temp.val('teacher_lb')::jsonb)->'entries'->2)->>'streak_days')::int,
  0,
  'AC-4: streak older than yesterday resets active streak_days to 0'
);
SELECT is(
  (((pg_temp.val('teacher_lb')::jsonb)->'entries'->2)->>'longest_streak_days')::int,
  3,
  'AC-4: longest_streak_days preserved after active streak resets'
);

-- Rank #4 داليا: cancelled submission excluded (streak 0), NULL overall_score sorted last.
SELECT is(
  (((pg_temp.val('teacher_lb')::jsonb)->'entries'->3)->>'streak_days')::int,
  0,
  'AC-4: cancelled submission excluded from streak'
);
SELECT is(
  ((pg_temp.val('teacher_lb')::jsonb)->'entries'->3)->'overall_score',
  'null'::jsonb,
  'AC-5: NULL overall_score sorts after scored students (NULLS LAST)'
);

-- 6. AC-3 Dual-role user: default (NULL) returns own teacher leaderboard; passing teacher_b returns teacher_b leaderboard.
SELECT pg_temp.login('dual_user');
SELECT is(
  (rpc_get_teacher_leaderboard()->>'teacher_id')::uuid,
  pg_temp.uid('dual_user'),
  'AC-3: dual-role user with NULL p_teacher_id views own teacher leaderboard'
);
SELECT is(
  (rpc_get_teacher_leaderboard(pg_temp.uid('teacher_b'))->>'teacher_id')::uuid,
  pg_temp.uid('teacher_b'),
  'AC-3: dual-role user passing teacher_b views teacher_b leaderboard as student'
);
SELECT is(
  (rpc_get_teacher_leaderboard(pg_temp.uid('teacher_b'))->'entries'->0->>'student_id'),
  NULL,
  'AC-3: dual-role user viewing teacher_b leaderboard does not receive student_id'
);

SELECT * FROM finish();
ROLLBACK;
