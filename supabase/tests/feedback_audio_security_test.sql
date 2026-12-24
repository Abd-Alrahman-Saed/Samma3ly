BEGIN;
SET LOCAL search_path = public, extensions, pg_temp;
SELECT plan(9);

-- Authenticated and anon roles must never execute service-only feedback upload RPCs.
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

-- Verify Forced RLS is enabled on feedback_upload_intents.
RESET ROLE;
SELECT ok(
  (SELECT relrowsecurity AND relforcerowsecurity FROM pg_class WHERE relname = 'feedback_upload_intents'),
  'feedback_upload_intents has forced RLS'
);

-- Verify service_role has SELECT on recitation_evaluations for get-audio-url.
SELECT ok(
  has_table_privilege('service_role', 'public.recitation_evaluations', 'SELECT'),
  'service_role can SELECT recitation_evaluations'
);

-- Verify authenticated cannot directly UPDATE feedback_audio_storage_path on recitation_evaluations.
SELECT ok(
  NOT has_column_privilege('authenticated', 'public.recitation_evaluations', 'feedback_audio_storage_path', 'UPDATE'),
  'authenticated cannot directly UPDATE feedback_audio_storage_path'
);

SELECT * FROM finish();
ROLLBACK;
