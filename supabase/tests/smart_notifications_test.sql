-- pgTAP tests for 0023_smart_notifications.sql
-- Verifies message pools, anti-repetition (last 3 + LRU fallback), Arabic count grammar,
-- dynamic achievement placeholders & milestone accuracy, student/teacher scheduling,
-- streak-at-risk detection, pending-evaluation checks, teacher completion achievement,
-- timezone handling, duplicate prevention, and Forced RLS / auth denial paths.
BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = public, extensions, pg_temp;
SELECT plan(41);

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
FROM unnest(ARRAY[
  'teacher_1', 'teacher_2', 'student_1', 'student_2',
  'link_1', 'link_2', 'sub_1', 'sub_2', 'sub_3', 'sub_other'
]) k;

-- Seed synthetic teachers & students.
INSERT INTO auth.users (id, raw_user_meta_data) VALUES
  (pg_temp.uid('teacher_1'), '{"full_name":"الشيخ عمر"}'),
  (pg_temp.uid('teacher_2'), '{"full_name":"الشيخ حسن"}'),
  (pg_temp.uid('student_1'), '{"full_name":"يوسف علي"}'),
  (pg_temp.uid('student_2'), '{"full_name":"كريم طارق"}');

UPDATE public.profiles SET is_teacher = true WHERE id IN (pg_temp.uid('teacher_1'), pg_temp.uid('teacher_2'));
UPDATE public.profiles SET is_student = true WHERE id IN (pg_temp.uid('student_1'), pg_temp.uid('student_2'));

-- Active teacher-student links.
INSERT INTO public.teacher_student_links (id, teacher_id, student_id, status) VALUES
  (pg_temp.uid('link_1'), pg_temp.uid('teacher_1'), pg_temp.uid('student_1'), 'active'),
  (pg_temp.uid('link_2'), pg_temp.uid('teacher_1'), pg_temp.uid('student_2'), 'active');

-- ==================== 1. TEMPLATE POOLS & ENGINE ====================
SELECT is(
  (SELECT count(*) FROM public.notification_message_templates WHERE is_active = true),
  53::bigint,
  'all 53 Student & Teacher message templates are seeded and active'
);

-- Arabic count grammar helper: singular, dual, plural 3-10, 11+
SELECT is(private.format_arabic_count(1, 'recitation'), 'تسميع واحد', 'Arabic singular recitation');
SELECT is(private.format_arabic_count(2, 'recitation'), 'تسميعين', 'Arabic dual recitation');
SELECT is(private.format_arabic_count(5, 'recitation'), '5 تسميعات', 'Arabic plural 3-10 recitation');
SELECT is(private.format_arabic_count(12, 'recitation'), '12 تسميع', 'Arabic 11+ recitation');
SELECT is(private.format_arabic_count(1, 'student_waiting'), 'طالب واحد مستني', 'Arabic singular student waiting');
SELECT is(private.format_arabic_count(2, 'student_waiting'), 'طالبين مستنيين', 'Arabic dual student waiting');
SELECT is(private.format_arabic_count(4, 'student_waiting'), '4 طلاب مستنيين', 'Arabic plural student waiting');

-- Last-3 anti-repetition across 10 consecutive draws for student_1 / memorization_reminder.
DO $$
DECLARE
  v_ids text[] := ARRAY[]::text[];
  v_rec record;
  i integer;
BEGIN
  FOR i IN 1..10 LOOP
    SELECT * INTO v_rec
    FROM private.pick_notification_message(pg_temp.uid('student_1'), 'student', 'memorization_reminder');
    IF i > 1 AND v_rec.template_id = v_ids[i - 1] THEN
      RAISE EXCEPTION 'REPEATED_PREV_1';
    END IF;
    IF i > 2 AND v_rec.template_id = v_ids[i - 2] THEN
      RAISE EXCEPTION 'REPEATED_PREV_2';
    END IF;
    IF i > 3 AND v_rec.template_id = v_ids[i - 3] THEN
      RAISE EXCEPTION 'REPEATED_PREV_3';
    END IF;
    v_ids := array_append(v_ids, v_rec.template_id);
  END LOOP;
  PERFORM pg_temp.keep('no_repeat_ok', 'true');
END $$;

SELECT is(pg_temp.val('no_repeat_ok'), 'true', 'pick_notification_message never repeats last 3 in same category');

-- LRU fallback when pool size == 3 (student_achievement_award has 3 templates):
-- Draws 1, 2, 3 must be all 3 distinct templates, and draw 4 MUST equal draw 1 (LRU).
DO $$
DECLARE
  v_1 text;
  v_2 text;
  v_3 text;
  v_4 text;
BEGIN
  SELECT template_id INTO v_1 FROM private.pick_notification_message(
    pg_temp.uid('student_1'), 'student', 'student_achievement_award', '{"achievementName":"إتقان التجويد"}'::jsonb
  );
  SELECT template_id INTO v_2 FROM private.pick_notification_message(
    pg_temp.uid('student_1'), 'student', 'student_achievement_award', '{"achievementName":"إتقان التجويد"}'::jsonb
  );
  SELECT template_id INTO v_3 FROM private.pick_notification_message(
    pg_temp.uid('student_1'), 'student', 'student_achievement_award', '{"achievementName":"إتقان التجويد"}'::jsonb
  );
  SELECT template_id INTO v_4 FROM private.pick_notification_message(
    pg_temp.uid('student_1'), 'student', 'student_achievement_award', '{"achievementName":"إتقان التجويد"}'::jsonb
  );
  PERFORM pg_temp.keep('lru_distinct_3', ((v_1 <> v_2) AND (v_2 <> v_3) AND (v_1 <> v_3))::text);
  PERFORM pg_temp.keep('lru_4th_is_1st', (v_4 = v_1)::text);
END $$;

SELECT is(pg_temp.val('lru_distinct_3'), 'true', '3-item pool exhausts all 3 distinct templates first');
SELECT is(pg_temp.val('lru_4th_is_1st'), 'true', '4th draw falls back to least-recently-used template');

-- Dynamic achievement milestone accuracy: 7/14/30 match exact milestone; 3-day never mentions 7/14/30.
SELECT ok(
  (SELECT title_ar = 'مين الجامد ده؟' AND body_ar LIKE '%7 أيام%' AND body_ar LIKE '%ابن الهمة%'
   FROM private.pick_notification_message(
     pg_temp.uid('student_1'), 'student', 'student_achievement_streak',
     '{"achievementName":"ابن الهمة","days":"7"}'::jsonb, 7::smallint
   )),
  '7-day milestone picks exact 7-day template with dynamic achievementName'
);

SELECT ok(
  (SELECT title_ar = 'صنديد رسمي!' AND body_ar LIKE '%14 يوم%' AND body_ar LIKE '%صنديد%'
   FROM private.pick_notification_message(
     pg_temp.uid('student_1'), 'student', 'student_achievement_streak',
     '{"achievementName":"صنديد","days":"14"}'::jsonb, 14::smallint
   )),
  '14-day milestone picks exact 14-day template with dynamic achievementName'
);

SELECT ok(
  (SELECT title_ar = 'ضرغام يا معلم!' AND body_ar LIKE '%30 يوم%' AND body_ar LIKE '%ضرغام%'
   FROM private.pick_notification_message(
     pg_temp.uid('student_1'), 'student', 'student_achievement_streak',
     '{"achievementName":"ضرغام","days":"30"}'::jsonb, 30::smallint
   )),
  '30-day milestone picks exact 30-day template with dynamic achievementName'
);

SELECT ok(
  (SELECT body_ar LIKE '%ولّع البداية%' AND body_ar NOT LIKE '%7 أيام%' AND body_ar NOT LIKE '%14 يوم%' AND body_ar NOT LIKE '%30 يوم%'
   FROM private.pick_notification_message(
     pg_temp.uid('student_1'), 'student', 'student_achievement_streak',
     '{"achievementName":"ولّع البداية","days":"3"}'::jsonb, 3::smallint
   )),
  '3-day milestone never hardcodes 7/14/30 days and includes dynamic achievementName'
);

-- ==================== 2. PREFERENCES RPC & RLS ====================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', '{}', true);
SELECT throws_ok(
  $$SELECT public.rpc_get_notification_preferences()$$,
  'UNAUTHENTICATED',
  'unauthenticated caller cannot read notification preferences'
);

SELECT pg_temp.login('student_1');
SELECT is(
  (public.rpc_get_notification_preferences()->>'timezone'),
  'Africa/Cairo',
  'rpc_get_notification_preferences provisions default Africa/Cairo timezone'
);

-- Invalid timezone, time, and reminder days are rejected.
SELECT throws_ok(
  $$SELECT public.rpc_update_notification_preferences('{"timezone":"Mars/Olympus"}'::jsonb)$$,
  'INVALID_TIMEZONE',
  'invalid IANA timezone is rejected'
);
SELECT throws_ok(
  $$SELECT public.rpc_update_notification_preferences('{"student_memorization_time":"25:99"}'::jsonb)$$,
  'INVALID_TIME',
  'invalid HH:MM time is rejected'
);
SELECT throws_ok(
  $$SELECT public.rpc_update_notification_preferences('{"teacher_reminder_days":[0,7]}'::jsonb)$$,
  'INVALID_REMINDER_DAYS',
  'out-of-range weekday is rejected'
);

-- Valid update for student_1: Asia/Riyadh (UTC+3), mem at 18:00, rev at 20:00, streak at 21:00.
SELECT is(
  (public.rpc_update_notification_preferences('{
    "timezone": "Asia/Riyadh",
    "student_memorization_enabled": true,
    "student_memorization_time": "18:00",
    "student_revision_enabled": true,
    "student_revision_time": "20:00",
    "student_streak_warning_enabled": true,
    "student_streak_warning_time": "21:00"
  }'::jsonb)->>'timezone'),
  'Asia/Riyadh',
  'student_1 updates timezone and reminder times successfully'
);

-- RLS isolation: student_2 cannot see student_1's preferences row.
SELECT pg_temp.login('student_2');
SELECT is(
  (SELECT count(*) FROM public.notification_preferences WHERE user_id = pg_temp.uid('student_1')),
  0::bigint,
  'Forced RLS blocks student_2 from reading student_1 preferences'
);

-- Direct client access to templates & history is denied.
SELECT ok(
  NOT has_table_privilege('authenticated', 'public.notification_message_templates', 'SELECT')
  AND NOT has_table_privilege('authenticated', 'public.notification_message_history', 'SELECT'),
  'authenticated role has zero direct access to templates and history tables'
);

-- Teacher 1 sets evaluation time 19:00 Africa/Cairo (UTC+2 in Dec) on Fridays only (dow = 5).
SELECT pg_temp.login('teacher_1');
SELECT is(
  (public.rpc_update_notification_preferences('{
    "timezone": "Africa/Cairo",
    "teacher_evaluation_enabled": true,
    "teacher_evaluation_time": "19:00",
    "teacher_reminder_days": [5],
    "teacher_pending_enabled": true,
    "teacher_achievement_enabled": true
  }'::jsonb)->'teacher_reminder_days'),
  '[5]'::jsonb,
  'teacher_1 saves reminder days and time'
);

-- ==================== 3. STUDENT SMART SCHEDULING & TIMEZONE ====================
RESET ROLE;

-- 2026-12-25 is a Friday (dow = 5).
-- 15:05 UTC = 18:05 Asia/Riyadh (inside student_1 18:00-18:15 window)
--           = 17:05 Africa/Cairo (outside student_2 default 18:00 window).
SELECT is(
  (private.run_smart_notification_reminders('2026-12-25 15:05:00+00'::timestamptz)->>'memorization_sent')::int,
  1,
  'student_1 in Asia/Riyadh receives memorization reminder at 18:05 local (15:05 UTC)'
);

-- Re-running within same window does NOT duplicate (dedupe_key prevents duplicates).
SELECT is(
  (private.run_smart_notification_reminders('2026-12-25 15:10:00+00'::timestamptz)->>'memorization_sent')::int,
  0,
  'duplicate memorization reminder prevented on same local day'
);

-- If student_1 already submitted a revision today (2026-12-25), revision reminder is skipped!
INSERT INTO public.recitation_submissions (
  id, client_submission_id, link_id, teacher_id, student_id,
  recitation_type, selection_mode, from_page, to_page, portion_label_ar,
  status, audio_storage_path, audio_size_bytes, audio_duration_sec,
  audio_status, audio_expires_at, submitted_at
) VALUES (
  pg_temp.uid('sub_1'), gen_random_uuid(), pg_temp.uid('link_1'), pg_temp.uid('teacher_1'), pg_temp.uid('student_1'),
  'revision', 'page_range', 1, 1, 'صفحة 1',
  'submitted', 'recitations/sub_1.m4a', 1024, 30,
  'available', '2027-02-01 00:00:00+00'::timestamptz, '2026-12-25 10:00:00+00'::timestamptz
);

-- 17:05 UTC = 20:05 Asia/Riyadh (student_1's revision window). Should be 0 because student_1 already revised today!
SELECT is(
  (private.run_smart_notification_reminders('2026-12-25 17:05:00+00'::timestamptz)->>'revision_sent')::int,
  0,
  'revision reminder skipped when student already submitted revision today'
);

-- ==================== 4. STREAK PROTECTION CHECKS ====================
-- student_1 already submitted today (2026-12-25) -> streak warning MUST NOT fire at 21:05 Riyadh (18:05 UTC).
SELECT is(
  (private.run_smart_notification_reminders('2026-12-25 18:05:00+00'::timestamptz)->>'streak_sent')::int,
  0,
  'streak warning NOT sent when student_1 already completed activity today'
);

-- student_2 has 0 submissions -> streak is 0 -> streak warning MUST NOT fire at 21:05 Cairo (19:05 UTC).
SELECT is(
  (private.run_smart_notification_reminders('2026-12-25 19:05:00+00'::timestamptz)->>'streak_sent')::int,
  0,
  'streak warning NOT sent when student_2 has 0 active streak'
);

-- Give student_2 a submission yesterday (2026-12-24 12:00 UTC) so streak = 1 and AT RISK on 2026-12-25!
INSERT INTO public.recitation_submissions (
  id, client_submission_id, link_id, teacher_id, student_id,
  recitation_type, selection_mode, from_page, to_page, portion_label_ar,
  status, audio_storage_path, audio_size_bytes, audio_duration_sec,
  audio_status, audio_expires_at, submitted_at
) VALUES (
  pg_temp.uid('sub_2'), gen_random_uuid(), pg_temp.uid('link_2'), pg_temp.uid('teacher_1'), pg_temp.uid('student_2'),
  'new_memorization', 'page_range', 2, 2, 'صفحة 2',
  'evaluated', 'recitations/sub_2.m4a', 1024, 30,
  'available', '2027-02-01 00:00:00+00'::timestamptz, '2026-12-24 12:00:00+00'::timestamptz
);

SELECT is(
  (private.run_smart_notification_reminders('2026-12-25 19:05:00+00'::timestamptz)->>'streak_sent')::int,
  1,
  'streak warning SENT when student_2 has streak ending yesterday and zero activity today'
);

-- ==================== 5. TEACHER PENDING & EVALUATION REMINDERS ====================
-- Right now teacher_1 has 1 fresh pending submission (sub_1, submitted 2026-12-25 10:00 UTC);
-- sub_2 is already 'evaluated' so it MUST NOT count!
-- First check wrong weekday: 2026-12-26 is Saturday (dow = 6); teacher_1 only enabled Friday (5).
SELECT is(
  (private.run_smart_notification_reminders('2026-12-26 17:05:00+00'::timestamptz)->>'teacher_eval_sent')::int
  + (private.run_smart_notification_reminders('2026-12-26 17:05:00+00'::timestamptz)->>'teacher_pending_sent')::int,
  0,
  'teacher_1 receives 0 reminders on non-configured weekday'
);

-- On Friday 2026-12-25 17:05 UTC (= 19:05 Africa/Cairo):
-- teacher_2 has 0 pending -> 0 notifications.
-- teacher_1 has 1 fresh pending -> receives teacher_evaluation_reminder!
SELECT is(
  (SELECT count(*) FROM public.notifications
   WHERE recipient_id = pg_temp.uid('teacher_2')
     AND type IN ('teacher_evaluation_reminder', 'teacher_pending_reminder')),
  0::bigint,
  'teacher_2 with 0 pending evaluations receives 0 reminders'
);

SELECT is(
  (SELECT count(*) FROM public.notifications
   WHERE recipient_id = pg_temp.uid('teacher_1')
     AND type = 'teacher_evaluation_reminder'),
  1::bigint,
  'teacher_1 with 1 fresh pending receives teacher_evaluation_reminder at configured Friday 19:00'
);

-- Delete teacher_1's Friday reminder dedupe row so we can test 2 pending evaluations on same Friday!
DELETE FROM public.notifications
WHERE recipient_id = pg_temp.uid('teacher_1')
  AND type IN ('teacher_evaluation_reminder', 'teacher_pending_reminder');

-- Add a 2nd pending submission (sub_3) for teacher_1 AND a withdrawn submission that must be excluded.
INSERT INTO public.recitation_submissions (
  id, client_submission_id, link_id, teacher_id, student_id,
  recitation_type, selection_mode, from_page, to_page, portion_label_ar,
  status, audio_storage_path, audio_size_bytes, audio_duration_sec,
  audio_status, audio_expires_at, submitted_at
) VALUES
  (pg_temp.uid('sub_3'), gen_random_uuid(), pg_temp.uid('link_2'), pg_temp.uid('teacher_1'), pg_temp.uid('student_2'),
   'new_memorization', 'page_range', 3, 3, 'صفحة 3',
   'submitted', 'recitations/sub_3.m4a', 1024, 30,
   'available', '2027-02-01 00:00:00+00'::timestamptz, '2026-12-25 11:00:00+00'::timestamptz),
  (pg_temp.uid('sub_other'), gen_random_uuid(), pg_temp.uid('link_2'), pg_temp.uid('teacher_1'), pg_temp.uid('student_2'),
   'new_memorization', 'page_range', 4, 4, 'صفحة 4',
   'withdrawn', 'recitations/sub_other.m4a', 1024, 30,
   'available', '2027-02-01 00:00:00+00'::timestamptz, '2026-12-25 11:00:00+00'::timestamptz);

SELECT is(
  (private.run_smart_notification_reminders('2026-12-25 17:05:00+00'::timestamptz)->>'teacher_pending_sent')::int,
  1,
  'teacher_1 with 2 eligible pending evaluations receives teacher_pending_reminder'
);

SELECT is(
  (private.run_smart_notification_reminders('2026-12-25 17:10:00+00'::timestamptz)->>'teacher_pending_sent')::int,
  0,
  'duplicate teacher pending reminder prevented on same local day'
);

-- ==================== 6. TEACHER COMPLETION ACHIEVEMENT ====================
-- Teacher 1 evaluates sub_1 (1 of 2 pending remaining) -> NO teacher_achievement yet!
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher_1');

SELECT public.rpc_publish_evaluation(
  pg_temp.uid('sub_1'), 'اجتاز', 9.0, 9.0, 9.0, 9.0, 'ممتاز', '[]'::jsonb
);

RESET ROLE;
SELECT is(
  (SELECT count(*) FROM public.notifications
   WHERE recipient_id = pg_temp.uid('teacher_1') AND type = 'teacher_achievement'),
  0::bigint,
  'teacher_achievement NOT sent while 1 pending evaluation still remains'
);

-- Teacher 1 evaluates sub_3 (0 pending remaining!) -> teacher_achievement MUST fire!
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher_1');

SELECT pg_temp.keep('eval_3_id', (public.rpc_publish_evaluation(
  pg_temp.uid('sub_3'), 'اجتاز', 9.5, 9.5, 9.5, 9.5, 'أحسنت', '[]'::jsonb
)->>'evaluation_id'));

RESET ROLE;
SELECT is(
  (SELECT count(*) FROM public.notifications
   WHERE recipient_id = pg_temp.uid('teacher_1') AND type = 'teacher_achievement'),
  1::bigint,
  'teacher_achievement SENT when teacher completes all remaining pending evaluations'
);

-- Editing an already-published evaluation does NOT emit a duplicate teacher_achievement.
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher_1');
SELECT public.rpc_edit_published_evaluation(
  pg_temp.uid('eval_3_id'), 1, 'اجتاز', 10.0, 10.0, 10.0, 10.0, 'تعديل', '[]'::jsonb
);

RESET ROLE;
SELECT is(
  (SELECT count(*) FROM public.notifications
   WHERE recipient_id = pg_temp.uid('teacher_1') AND type = 'teacher_achievement'),
  1::bigint,
  'editing evaluation does not duplicate teacher_achievement'
);

-- ==================== 7. STUDENT ACHIEVEMENT PREFERENCE RESPECTED ====================
-- Disable student_achievement_enabled for student_1 -> awarding a badge inserts badge but skips notification.
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('student_1');
SELECT public.rpc_update_notification_preferences('{"student_achievement_enabled": false}'::jsonb);

SELECT pg_temp.login('teacher_1');
SELECT public.rpc_award_student_badge(pg_temp.uid('student_1'), 'award_tajweed_master', 'أداء مميز');

RESET ROLE;
SELECT is(
  (SELECT count(*) FROM public.notifications
   WHERE recipient_id = pg_temp.uid('student_1') AND type = 'badge_earned'),
  0::bigint,
  'badge_earned notification skipped when student_achievement_enabled is false'
);

-- Re-enable student_achievement_enabled -> awarding another badge DOES send randomized Egyptian Arabic notification!
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('student_1');
SELECT public.rpc_update_notification_preferences('{"student_achievement_enabled": true}'::jsonb);

SELECT pg_temp.login('teacher_1');
SELECT public.rpc_award_student_badge(pg_temp.uid('student_1'), 'award_star_of_week', NULL);

RESET ROLE;
SELECT ok(
  (SELECT body_ar LIKE '%نجم الحلقة%'
   FROM public.notifications
   WHERE recipient_id = pg_temp.uid('student_1') AND type = 'badge_earned'
   ORDER BY created_at DESC LIMIT 1),
  'badge_earned notification sent with dynamic badge title_ar when enabled'
);

-- Verify private functions are not executable by authenticated role.
SELECT ok(
  NOT has_function_privilege('authenticated', 'private.run_smart_notification_reminders(timestamptz)', 'EXECUTE')
  AND NOT has_function_privilege('authenticated', 'private.pick_notification_message(uuid, text, text, jsonb, smallint)', 'EXECUTE'),
  'private smart notification functions are not executable by authenticated'
);

SELECT * FROM finish();
ROLLBACK;
