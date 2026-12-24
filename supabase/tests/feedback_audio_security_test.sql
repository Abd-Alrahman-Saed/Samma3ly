-- Teacher voice feedback security, lifecycle, and retention tests (AC-2, AC-3, AC-5, AC-6).
-- Run with `supabase test db` against a disposable local stack; all fixtures roll back.
BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = public, extensions, pg_temp;
SELECT plan(25);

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
  'teacher_a','teacher_b','student_a','link_a','sub_a',
  'fb_1','fb_2','fb_orphan','fb_other'
]) k;

-- 1. Static privilege & Forced RLS checks (9 assertions).
SET LOCAL ROLE authenticated;
SELECT throws_ok(
  'SELECT internal_prepare_feedback_upload(gen_random_uuid(), gen_random_uuid(), gen_random_uuid(), 1000, 10)',
  '42501', NULL, 'no authenticated internal_prepare_feedback_upload'
);
SELECT throws_ok(
  'SELECT internal_feedback_upload_object(gen_random_uuid(), gen_random_uuid(), NULL)',
  '42501', NULL, 'no authenticated internal_feedback_upload_object'
);
SELECT throws_ok(
  'SELECT internal_verify_feedback_upload(gen_random_uuid(), gen_random_uuid(), 1000, ''v1'')',
  '42501', NULL, 'no authenticated internal_verify_feedback_upload'
);

SET LOCAL ROLE anon;
SELECT throws_ok(
  'SELECT internal_prepare_feedback_upload(gen_random_uuid(), gen_random_uuid(), gen_random_uuid(), 1000, 10)',
  '42501', NULL, 'no anon internal_prepare_feedback_upload'
);
SELECT throws_ok(
  'SELECT internal_feedback_upload_object(gen_random_uuid(), gen_random_uuid(), NULL)',
  '42501', NULL, 'no anon internal_feedback_upload_object'
);
SELECT throws_ok(
  'SELECT internal_verify_feedback_upload(gen_random_uuid(), gen_random_uuid(), 1000, ''v1'')',
  '42501', NULL, 'no anon internal_verify_feedback_upload'
);

RESET ROLE;
SELECT ok(
  (SELECT relrowsecurity AND relforcerowsecurity FROM pg_class WHERE relname = 'feedback_upload_intents'),
  'feedback_upload_intents has forced RLS'
);
SELECT ok(
  has_table_privilege('service_role', 'public.recitation_evaluations', 'SELECT'),
  'service_role can SELECT recitation_evaluations'
);
SELECT ok(
  NOT has_column_privilege('authenticated', 'public.recitation_evaluations', 'feedback_audio_storage_path', 'UPDATE'),
  'authenticated cannot directly UPDATE feedback_audio_storage_path'
);

-- 2. Synthetic fixtures: Teacher A <-> Student A (active link), Teacher B (unrelated).
INSERT INTO auth.users (id, raw_user_meta_data) VALUES
  (pg_temp.uid('teacher_a'), '{"name":"Teacher A"}'),
  (pg_temp.uid('teacher_b'), '{"name":"Teacher B"}'),
  (pg_temp.uid('student_a'), '{"name":"Student A"}');
UPDATE profiles SET is_teacher = true WHERE id IN (pg_temp.uid('teacher_a'), pg_temp.uid('teacher_b'));
UPDATE profiles SET is_student = true WHERE id = pg_temp.uid('student_a');

INSERT INTO teacher_student_links (id, teacher_id, student_id, status)
VALUES (pg_temp.uid('link_a'), pg_temp.uid('teacher_a'), pg_temp.uid('student_a'), 'active');

INSERT INTO recitation_submissions (
  id, client_submission_id, link_id, teacher_id, student_id,
  recitation_type, selection_mode, portion_label_ar,
  audio_storage_path, audio_size_bytes, audio_duration_sec,
  audio_status, audio_expires_at, status
) VALUES (
  pg_temp.uid('sub_a'), gen_random_uuid(), pg_temp.uid('link_a'),
  pg_temp.uid('teacher_a'), pg_temp.uid('student_a'),
  'new_memorization', 'full_surah', 'سورة الإخلاص',
  pg_temp.uid('student_a')::text || '/sub.m4a', 10240, 30,
  'available', now() + interval '60 days', 'submitted'
);

-- 3. AC-5 Denial paths on internal_prepare_feedback_upload (student, unrelated teacher, size/duration bounds).
SELECT throws_ok(
  format('SELECT internal_prepare_feedback_upload(%L, %L, %L, 4096, 15)',
    pg_temp.uid('student_a'), pg_temp.uid('sub_a'), pg_temp.uid('fb_other')),
  '42501', 'ACCESS_DENIED', 'student cannot prepare feedback upload'
);
SELECT throws_ok(
  format('SELECT internal_prepare_feedback_upload(%L, %L, %L, 4096, 15)',
    pg_temp.uid('teacher_b'), pg_temp.uid('sub_a'), pg_temp.uid('fb_other')),
  '42501', 'ACCESS_DENIED', 'unrelated teacher cannot prepare feedback upload'
);
SELECT throws_ok(
  format('SELECT internal_prepare_feedback_upload(%L, %L, %L, 5242881, 15)',
    pg_temp.uid('teacher_a'), pg_temp.uid('sub_a'), pg_temp.uid('fb_other')),
  'P0001', 'INVALID_SIZE', 'feedback upload > 5 MB rejected'
);
SELECT throws_ok(
  format('SELECT internal_prepare_feedback_upload(%L, %L, %L, 4096, 301)',
    pg_temp.uid('teacher_a'), pg_temp.uid('sub_a'), pg_temp.uid('fb_other')),
  'P0001', 'INVALID_DURATION', 'feedback upload > 300s rejected'
);

-- 4. AC-2: 2-phase prepare -> staged storage object -> verify -> rpc_publish_evaluation attaches audio.
SELECT pg_temp.keep('fb1_path',
  internal_prepare_feedback_upload(
    pg_temp.uid('teacher_a'), pg_temp.uid('sub_a'), pg_temp.uid('fb_1'), 4096, 20
  )->>'storage_path'
);
INSERT INTO storage.objects (bucket_id, name, version, metadata)
VALUES ('recitations', pg_temp.val('fb1_path'), 'v1', '{"size": 4096}'::jsonb);

SELECT is(
  (internal_verify_feedback_upload(pg_temp.uid('teacher_a'), pg_temp.uid('fb_1'), 4096, 'v1')->>'already_verified')::boolean,
  false, 'first feedback verification marks intent verified'
);

SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher_a');
SELECT pg_temp.keep('eval_id',
  rpc_publish_evaluation(
    pg_temp.uid('sub_a'), 'اجتاز', 9.0, 9.0, 9.0, 9.0, 'أحسنت', '[]'::jsonb, pg_temp.uid('fb_1')
  )->>'evaluation_id'
);
RESET ROLE;

SELECT is(
  (SELECT feedback_audio_status FROM recitation_evaluations WHERE id = pg_temp.uid('eval_id')),
  'available', 'published evaluation attaches verified feedback audio'
);
SELECT is(
  (SELECT status FROM feedback_upload_intents WHERE client_feedback_id = pg_temp.uid('fb_1')),
  'attached', 'attached feedback intent status updated to attached'
);
SELECT ok(
  EXISTS (
    SELECT 1 FROM notifications
    WHERE entity_id = pg_temp.uid('eval_id')
      AND body_ar LIKE '%ملاحظة المعلم الصوتية%'
  ),
  'student notification mentions teacher voice feedback'
);

-- 5. AC-6: Live feedback audio older than orphan threshold is NEVER queued as an aged orphan.
UPDATE storage.objects SET created_at = now() - interval '48 hours'
WHERE bucket_id = 'recitations' AND name = pg_temp.val('fb1_path');
SELECT internal_retention_plan(50);
SELECT ok(
  NOT EXISTS (SELECT 1 FROM private.audio_deletions WHERE path = pg_temp.val('fb1_path')),
  'live feedback audio is protected from aged_orphans deletion'
);

-- 6. AC-3: Edit published evaluation to replace feedback audio -> old path queued in private.audio_deletions.
SELECT pg_temp.keep('fb2_path',
  internal_prepare_feedback_upload(
    pg_temp.uid('teacher_a'), pg_temp.uid('sub_a'), pg_temp.uid('fb_2'), 8192, 35
  )->>'storage_path'
);
INSERT INTO storage.objects (bucket_id, name, version, metadata)
VALUES ('recitations', pg_temp.val('fb2_path'), 'v2', '{"size": 8192}'::jsonb);
SELECT internal_verify_feedback_upload(pg_temp.uid('teacher_a'), pg_temp.uid('fb_2'), 8192, 'v2');

SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher_a');
SELECT rpc_edit_published_evaluation(
  pg_temp.uid('eval_id'), 1, 'اجتاز', 9.5, 9.0, 9.0, 9.0, 'تم التحديث', '[]'::jsonb,
  pg_temp.uid('fb_2'), false
);
RESET ROLE;

SELECT is(
  (SELECT feedback_audio_storage_path FROM recitation_evaluations WHERE id = pg_temp.uid('eval_id')),
  pg_temp.val('fb2_path'), 'edit replaces feedback_audio_storage_path with new verified audio'
);
SELECT ok(
  EXISTS (SELECT 1 FROM private.audio_deletions WHERE path = pg_temp.val('fb1_path')),
  'superseded feedback audio path is queued in private.audio_deletions'
);

-- 7. AC-6: 14-day retention expiry marks feedback_audio_status = 'expired' and queues deletion;
--    24h orphaned feedback_upload_intents are expired and queued.
UPDATE recitation_evaluations
SET feedback_audio_expires_at = now() - interval '1 minute'
WHERE id = pg_temp.uid('eval_id');

SELECT pg_temp.keep('orphan_path',
  internal_prepare_feedback_upload(
    pg_temp.uid('teacher_a'), pg_temp.uid('sub_a'), pg_temp.uid('fb_orphan'), 2048, 5
  )->>'storage_path'
);
INSERT INTO storage.objects (bucket_id, name, version, metadata)
VALUES ('recitations', pg_temp.val('orphan_path'), 'v3', '{"size": 2048}'::jsonb);
UPDATE feedback_upload_intents SET expires_at = now() - interval '1 hour'
WHERE client_feedback_id = pg_temp.uid('fb_orphan');

SELECT pg_temp.keep('ret_res', internal_retention_plan(50)::text);

SELECT is(
  (SELECT feedback_audio_status FROM recitation_evaluations WHERE id = pg_temp.uid('eval_id')),
  'expired', 'retention sweep expires 14d feedback audio'
);
SELECT ok(
  EXISTS (SELECT 1 FROM private.audio_deletions WHERE path = pg_temp.val('fb2_path')),
  'expired feedback audio path is queued in private.audio_deletions'
);
SELECT is(
  (SELECT status FROM feedback_upload_intents WHERE client_feedback_id = pg_temp.uid('fb_orphan')),
  'expired', 'retention sweep expires 24h orphaned feedback intent'
);
SELECT ok(
  EXISTS (SELECT 1 FROM private.audio_deletions WHERE path = pg_temp.val('orphan_path')),
  'orphaned feedback intent storage object is queued in private.audio_deletions'
);

-- 8. AC-3: Removing feedback audio resets status to 'none' and nulls metadata cleanly.
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher_a');
SELECT rpc_edit_published_evaluation(
  pg_temp.uid('eval_id'), 2, 'اجتاز', 9.5, 9.0, 9.0, 9.0, 'تم حذف الصوت', '[]'::jsonb,
  NULL, true
);
RESET ROLE;

SELECT is(
  (SELECT feedback_audio_status FROM recitation_evaluations WHERE id = pg_temp.uid('eval_id')),
  'none', 'removing feedback audio resets feedback_audio_status to none'
);

SELECT * FROM finish();
ROLLBACK;
