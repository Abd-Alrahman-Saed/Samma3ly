-- Part 5 pgTAP tests: Streak Milestone Badges, Teacher-Awarded Badges & Student Profile Summary.
BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = public, extensions, pg_temp;
SELECT plan(50);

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

SELECT pg_temp.keep(k, gen_random_uuid()::text)
FROM unnest(ARRAY['teacher_a','teacher_b','student_1','student_2','student_unlinked']) k;

INSERT INTO auth.users (id, raw_user_meta_data) VALUES
  (pg_temp.uid('teacher_a'), '{"full_name":"الشيخ أحمد"}'),
  (pg_temp.uid('teacher_b'), '{"full_name":"الشيخ خالد"}'),
  (pg_temp.uid('student_1'), '{"full_name":"عمر"}'),
  (pg_temp.uid('student_2'), '{"full_name":"يوسف"}'),
  (pg_temp.uid('student_unlinked'), '{"full_name":"سعيد"}');

UPDATE public.profiles SET is_teacher = true WHERE id IN (pg_temp.uid('teacher_a'), pg_temp.uid('teacher_b'));
UPDATE public.profiles SET is_student = true WHERE id IN (
  pg_temp.uid('student_1'), pg_temp.uid('student_2'), pg_temp.uid('student_unlinked')
);

INSERT INTO public.teacher_student_links (id, teacher_id, student_id, status, responded_at, memorized_juz_count)
VALUES
  (gen_random_uuid(), pg_temp.uid('teacher_a'), pg_temp.uid('student_1'), 'active', now(), 10),
  (gen_random_uuid(), pg_temp.uid('teacher_a'), pg_temp.uid('student_2'), 'active', now(), 5);

SELECT pg_temp.keep('link_1', (SELECT id::text FROM public.teacher_student_links WHERE student_id = pg_temp.uid('student_1')));
SELECT pg_temp.keep('link_2', (SELECT id::text FROM public.teacher_student_links WHERE student_id = pg_temp.uid('student_2')));

-- 1-3. Catalog seeding & constraints (6 streak + 12 teacher awards + 1 founder = 19).
SELECT is((SELECT count(*) FROM public.badge_definitions), 19::bigint, '19 badge definitions seeded');
SELECT is((SELECT count(*) FROM public.badge_definitions WHERE kind = 'streak'), 6::bigint, '6 streak milestones seeded');
SELECT is((SELECT count(*) FROM public.badge_definitions WHERE kind = 'teacher_award'), 12::bigint, '12 teacher awards seeded');

-- 4-6. Anon access denied on new tables and RPCs.
SET LOCAL ROLE anon;
SELECT throws_ok('SELECT * FROM public.badge_definitions', '42501', NULL, 'anon denied on badge_definitions');
SELECT throws_ok('SELECT * FROM public.student_badges', '42501', NULL, 'anon denied on student_badges');
SELECT throws_ok(
  format('SELECT rpc_award_student_badge(%L::uuid, %L)', pg_temp.uid('student_1'), 'award_star_of_week'),
  '42501', NULL, 'anon cannot call rpc_award_student_badge'
);

-- 7-11. Automatic streak badge unlocking via rpc_publish_live_evaluation (2 historical days + 1 live today = 3 days -> streak_3).
RESET ROLE;
INSERT INTO public.recitation_submissions (
  client_submission_id, link_id, teacher_id, student_id,
  submission_mode, recitation_type, selection_mode, portion_label_ar,
  status, audio_status, submitted_at, evaluated_at
) VALUES
  (gen_random_uuid(), pg_temp.uid('link_1'), pg_temp.uid('teacher_a'), pg_temp.uid('student_1'),
   'live_call', 'revision', 'full_surah', 'الفاتحة', 'evaluated', 'none',
   ((now() AT TIME ZONE 'Africa/Cairo')::date - 2)::timestamp AT TIME ZONE 'Africa/Cairo' + interval '10 hours',
   now() - interval '2 days'),
  (gen_random_uuid(), pg_temp.uid('link_1'), pg_temp.uid('teacher_a'), pg_temp.uid('student_1'),
   'live_call', 'revision', 'full_surah', 'الفاتحة', 'evaluated', 'none',
   ((now() AT TIME ZONE 'Africa/Cairo')::date - 1)::timestamp AT TIME ZONE 'Africa/Cairo' + interval '10 hours',
   now() - interval '1 day');

SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher_a');
SELECT ok(
  (rpc_publish_live_evaluation(
    gen_random_uuid(), pg_temp.uid('student_1'), 'revision', 'full_surah',
    '{"portion_label_ar":"سورة الفاتحة"}'::jsonb,
    '[{"surah_id":1,"from_ayah":1,"to_ayah":7,"is_full_surah":true}]'::jsonb,
    'اجتاز', 9.0, 9.0, 9.0, 9.0, 'أحسنت', '[]'::jsonb
  )->>'evaluation_id') IS NOT NULL,
  'live evaluation publishes and triggers streak badge sync'
);

RESET ROLE;
SELECT is(
  (SELECT count(*) FROM public.student_badges
   WHERE student_id = pg_temp.uid('student_1') AND badge_code = 'streak_3' AND awarded_by IS NULL),
  1::bigint,
  'streak_3 badge unlocked automatically on 3-day streak'
);
SELECT is(
  (SELECT count(*) FROM public.notifications
   WHERE recipient_id = pg_temp.uid('student_1') AND type = 'badge_earned' AND entity_type = 'badge'),
  1::bigint,
  'badge_earned notification enqueued for streak_3'
);

-- Calling live evaluation again on same day does NOT duplicate streak_3 or notification.
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher_a');
SELECT ok(
  (rpc_publish_live_evaluation(
    gen_random_uuid(), pg_temp.uid('student_1'), 'revision', 'full_surah',
    '{"portion_label_ar":"سورة الفاتحة"}'::jsonb,
    '[{"surah_id":1,"from_ayah":1,"to_ayah":7,"is_full_surah":true}]'::jsonb,
    'اجتاز', 9.5, 9.5, 9.5, 9.5, 'ممتاز', '[]'::jsonb
  )->>'evaluation_id') IS NOT NULL,
  'second live evaluation same day succeeds'
);

RESET ROLE;
SELECT is(
  (SELECT count(*) FROM public.student_badges
   WHERE student_id = pg_temp.uid('student_1') AND badge_code = 'streak_3' AND awarded_by IS NULL),
  1::bigint,
  'streak_3 badge is idempotent and not duplicated'
);
SELECT is(
  (SELECT count(*) FROM public.notifications
   WHERE recipient_id = pg_temp.uid('student_1') AND type = 'badge_earned'),
  1::bigint,
  'badge_earned notification is not duplicated'
);

-- 12-13. Permanence: even if student_1 streak resets (submissions moved 10 days back), streak_3 badge remains!
UPDATE public.recitation_submissions
SET submitted_at = submitted_at - interval '10 days'
WHERE student_id = pg_temp.uid('student_1');

SET LOCAL ROLE authenticated;
SELECT pg_temp.login('student_1');
SELECT is(
  (rpc_get_student_profile_summary()->>'streak_days')::int,
  0,
  'current streak resets to 0 after missed days'
);
SELECT is(
  jsonb_array_length(rpc_get_student_profile_summary()->'earned_badges'),
  1,
  'earned streak_3 badge is permanently preserved even after streak resets'
);

-- 14-21. rpc_award_student_badge happy path & denial paths.
SELECT throws_ok(
  format('SELECT rpc_award_student_badge(%L::uuid, %L)', pg_temp.uid('student_2'), 'award_star_of_week'),
  '42501', 'FORBIDDEN', 'student cannot award badges'
);

SELECT pg_temp.login('teacher_b');
SELECT throws_ok(
  format('SELECT rpc_award_student_badge(%L::uuid, %L)', pg_temp.uid('student_1'), 'award_star_of_week'),
  '42501', 'NO_ACTIVE_LINK', 'unlinked teacher cannot award badge'
);

SELECT pg_temp.login('teacher_a');
SELECT throws_ok(
  format('SELECT rpc_award_student_badge(%L::uuid, %L)', pg_temp.uid('student_1'), 'streak_3'),
  '22023', 'INVALID_BADGE', 'teacher cannot manually award streak badge'
);
SELECT throws_ok(
  format('SELECT rpc_award_student_badge(%L::uuid, %L)', pg_temp.uid('student_1'), 'nonexistent_badge'),
  '22023', 'INVALID_BADGE', 'unknown badge code rejected'
);
SELECT throws_ok(
  format('SELECT rpc_award_student_badge(%L::uuid, %L, %L)',
    pg_temp.uid('student_1'), 'award_tajweed_master', repeat('أ', 201)),
  '22023', 'INVALID_NOTE', 'note over 200 chars rejected'
);
SELECT throws_ok(
  format('SELECT rpc_award_student_badge(%L::uuid, %L)', pg_temp.uid('teacher_a'), 'award_star_of_week'),
  '42501', 'NO_ACTIVE_LINK', 'teacher cannot self-award badge'
);

SELECT pg_temp.keep(
  'award_res',
  rpc_award_student_badge(pg_temp.uid('student_1'), 'award_tajweed_master', 'أحسنت في أحكام المد')::text
);
SELECT is(
  (pg_temp.val('award_res')::jsonb)->>'badge_code',
  'award_tajweed_master',
  'teacher awards motivational badge successfully'
);
SELECT is(
  (pg_temp.val('award_res')::jsonb)->>'note_ar',
  'أحسنت في أحكام المد',
  'teacher award note stored cleanly'
);

-- 22-24. RLS isolation on student_badges.
SELECT pg_temp.login('student_1');
SELECT is((SELECT count(*) FROM public.student_badges), 2::bigint, 'student_1 sees own 2 badges');

SELECT pg_temp.login('student_2');
SELECT is((SELECT count(*) FROM public.student_badges), 0::bigint, 'student_2 cannot see student_1 badges via RLS');

SELECT pg_temp.login('teacher_a');
SELECT is((SELECT count(*) FROM public.student_badges WHERE student_id = pg_temp.uid('student_1')), 2::bigint, 'teacher_a sees linked student badges');

-- 25-33. rpc_get_student_profile_summary authorization & payload.
SELECT pg_temp.login('student_1');
SELECT pg_temp.keep('summary_s1', rpc_get_student_profile_summary()::text);
SELECT is((pg_temp.val('summary_s1')::jsonb)->>'badge_count', '2', 'student_1 summary reports badge_count = 2');
SELECT is((pg_temp.val('summary_s1')::jsonb)->>'memorized_juz_count', '10', 'student_1 summary reports memorized_juz_count = 10');
SELECT is((pg_temp.val('summary_s1')::jsonb)->>'total_peers', '2', 'student_1 summary reports total_peers = 2');
SELECT is((pg_temp.val('summary_s1')::jsonb)->'next_streak_milestone'->>'code', 'streak_7', 'next locked streak milestone is streak_7');
SELECT is(jsonb_array_length((pg_temp.val('summary_s1')::jsonb)->'locked_streak_badges'), 5, '5 remaining locked streak badges');

-- Peer student cannot read another student profile summary.
SELECT throws_ok(
  format('SELECT rpc_get_student_profile_summary(%L::uuid)', pg_temp.uid('student_2')),
  '42501', 'FORBIDDEN', 'peer student cannot read another student profile summary'
);

-- Unlinked student gets NO_ACTIVE_LINK.
SELECT pg_temp.login('student_unlinked');
SELECT throws_ok(
  'SELECT rpc_get_student_profile_summary()',
  '42501', 'NO_ACTIVE_LINK', 'unlinked student gets NO_ACTIVE_LINK'
);

-- Owning teacher can read linked student summary; other teacher cannot.
SELECT pg_temp.login('teacher_a');
SELECT is(
  (rpc_get_student_profile_summary(pg_temp.uid('student_1'))->>'badge_count')::int,
  2,
  'owning teacher can read linked student profile summary'
);
SELECT pg_temp.login('teacher_b');
SELECT throws_ok(
  format('SELECT rpc_get_student_profile_summary(%L::uuid)', pg_temp.uid('student_1')),
  '42501', 'NO_ACTIVE_LINK', 'other teacher cannot read student profile summary'
);

-- 34-36. Leaderboard includes badge_count while keeping student_id stripped for student callers.
SELECT pg_temp.login('student_1');
SELECT pg_temp.keep('lb_s1', rpc_get_teacher_leaderboard(pg_temp.uid('teacher_a'))::text);
SELECT is(
  (SELECT (e->>'badge_count')::int
   FROM jsonb_array_elements((pg_temp.val('lb_s1')::jsonb)->'entries') e
   WHERE (e->>'is_me')::boolean),
  2,
  'leaderboard returns badge_count = 2 for student_1'
);
SELECT is(
  (SELECT (e->>'badge_count')::int
   FROM jsonb_array_elements((pg_temp.val('lb_s1')::jsonb)->'entries') e
   WHERE NOT (e->>'is_me')::boolean),
  0,
  'leaderboard returns badge_count = 0 for student_2'
);
SELECT is(
  (SELECT count(*)
   FROM jsonb_array_elements((pg_temp.val('lb_s1')::jsonb)->'entries') e
   WHERE e->>'student_id' IS NOT NULL),
  0::bigint,
  'leaderboard still strips student_id for student callers'
);

-- 38-40. Automatic streak badge unlocking via internal_finalize_submission (audio path).
RESET ROLE;
INSERT INTO public.recitation_submissions (
  client_submission_id, link_id, teacher_id, student_id,
  submission_mode, recitation_type, selection_mode, portion_label_ar,
  status, audio_status, submitted_at, evaluated_at
) VALUES
  (gen_random_uuid(), pg_temp.uid('link_2'), pg_temp.uid('teacher_a'), pg_temp.uid('student_2'),
   'live_call', 'revision', 'full_surah', 'الفاتحة', 'evaluated', 'none',
   ((now() AT TIME ZONE 'Africa/Cairo')::date - 2)::timestamp AT TIME ZONE 'Africa/Cairo' + interval '10 hours',
   now() - interval '2 days'),
  (gen_random_uuid(), pg_temp.uid('link_2'), pg_temp.uid('teacher_a'), pg_temp.uid('student_2'),
   'live_call', 'revision', 'full_surah', 'الفاتحة', 'evaluated', 'none',
   ((now() AT TIME ZONE 'Africa/Cairo')::date - 1)::timestamp AT TIME ZONE 'Africa/Cairo' + interval '10 hours',
   now() - interval '1 day');

UPDATE ops_heartbeat SET cached_storage_bytes = 0 WHERE id = 1;
SELECT pg_temp.keep('s2_upload', gen_random_uuid()::text);
SET LOCAL ROLE service_role;
SELECT pg_temp.keep(
  's2_path',
  internal_prepare_upload(
    pg_temp.uid('student_2'),
    pg_temp.uid('s2_upload'),
    64,
    30,
    jsonb_build_object(
      'link_id', pg_temp.uid('link_2'),
      'teacher_id', pg_temp.uid('teacher_a'),
      'recitation_type', 'revision',
      'selection_mode', 'full_surah',
      'selection_meta', jsonb_build_object('portion_label_ar', 'سورة الفاتحة'),
      'segments', jsonb_build_array(
        jsonb_build_object('surah_id', 1, 'from_ayah', 1, 'to_ayah', 7, 'is_full_surah', true)
      )
    )
  )->>'storage_path'
);
RESET ROLE;
INSERT INTO storage.objects (bucket_id, name, metadata, version)
VALUES ('recitations', pg_temp.val('s2_path'), '{"size":64}', 'v1');

SET LOCAL ROLE service_role;
SELECT ok(
  (internal_finalize_submission(
    pg_temp.uid('student_2'),
    pg_temp.uid('s2_upload'),
    64,
    'v1'
  )->>'submission_id') IS NOT NULL,
  'internal_finalize_submission finalizes audio submission and triggers streak sync'
);

RESET ROLE;
SELECT is(
  (SELECT count(*) FROM public.student_badges
   WHERE link_id = pg_temp.uid('link_2') AND badge_code = 'streak_3' AND awarded_by IS NULL),
  1::bigint,
  'streak_3 badge unlocked automatically via internal_finalize_submission'
);
SELECT is(
  (SELECT count(*) FROM public.notifications
   WHERE recipient_id = pg_temp.uid('student_2') AND type = 'badge_earned' AND entity_type = 'badge'),
  1::bigint,
  'badge_earned notification enqueued via internal_finalize_submission'
);

-- 41-42. Student can edit own memorized_juz_count, but cannot edit peer student's.
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('student_1');
SELECT is(
  (rpc_set_student_memorized_juz(pg_temp.uid('student_1'), 14::smallint)->>'memorized_juz_count')::int,
  14,
  'student_1 can update own memorized_juz_count'
);
SELECT throws_ok(
  format('SELECT rpc_set_student_memorized_juz(%L::uuid, 20::smallint)', pg_temp.uid('student_2')),
  '42501', 'FORBIDDEN', 'student_1 cannot update peer student memorized_juz_count'
);

-- 43-50. Exclusive Founder Badge (Legend of Samma3ly) security & automatic assignment.
RESET ROLE;
SELECT pg_temp.keep('founder_u', gen_random_uuid()::text);

-- Unverified founder email does NOT get founder status.
INSERT INTO auth.users (id, email, email_confirmed_at, raw_user_meta_data) VALUES
  (pg_temp.uid('founder_u'), 'abdalrahmansaed2014@gmail.com', NULL, '{"full_name":"عبدالرحمن"}');

SELECT is(
  (SELECT is_founder FROM public.profiles WHERE id = pg_temp.uid('founder_u')),
  false,
  'unverified email does NOT receive founder status'
);

-- Once verified, profile automatically receives is_founder = true.
UPDATE auth.users SET email_confirmed_at = now() WHERE id = pg_temp.uid('founder_u');
UPDATE public.profiles SET display_name = 'عبدالرحمن' WHERE id = pg_temp.uid('founder_u');

SELECT is(
  (SELECT is_founder FROM public.profiles WHERE id = pg_temp.uid('founder_u')),
  true,
  'verified founder email automatically receives is_founder = true'
);
SELECT is(
  (SELECT is_founder FROM public.profiles WHERE id = pg_temp.uid('student_1')),
  false,
  'regular user does NOT receive founder status'
);

-- Even direct UPDATE cannot strip founder or grant founder to another user.
UPDATE public.profiles SET is_founder = false WHERE id = pg_temp.uid('founder_u');
SELECT is(
  (SELECT is_founder FROM public.profiles WHERE id = pg_temp.uid('founder_u')),
  true,
  'founder status is immutable and cannot be revoked'
);
UPDATE public.profiles SET is_founder = true WHERE id = pg_temp.uid('student_1');
SELECT is(
  (SELECT is_founder FROM public.profiles WHERE id = pg_temp.uid('student_1')),
  false,
  'founder status cannot be granted to non-founder user'
);

-- Teacher cannot manually award founder badge via rpc_award_student_badge.
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher_a');
SELECT throws_ok(
  format('SELECT rpc_award_student_badge(%L::uuid, %L)', pg_temp.uid('student_1'), 'founder_legend_of_samma3ly'),
  '22023', 'INVALID_BADGE', 'teacher cannot award exclusive founder badge'
);

-- Founder linked as student automatically gets Legend of Samma3ly in summary & leaderboard.
RESET ROLE;
UPDATE public.profiles SET is_student = true WHERE id = pg_temp.uid('founder_u');
INSERT INTO public.teacher_student_links (id, teacher_id, student_id, status, responded_at)
VALUES (gen_random_uuid(), pg_temp.uid('teacher_a'), pg_temp.uid('founder_u'), 'active', now());

SET LOCAL ROLE authenticated;
SELECT pg_temp.login('founder_u');
SELECT is(
  (rpc_get_student_profile_summary()->'earned_badges'->0->>'badge_code'),
  'founder_legend_of_samma3ly',
  'founder summary automatically includes Legend of Samma3ly as first badge'
);
SELECT is(
  (SELECT (e->>'is_founder')::boolean
   FROM jsonb_array_elements((rpc_get_teacher_leaderboard(pg_temp.uid('teacher_a')))->'entries') e
   WHERE (e->>'is_me')::boolean),
  true,
  'leaderboard marks founder entry with is_founder = true'
);

SELECT * FROM finish();
ROLLBACK;
