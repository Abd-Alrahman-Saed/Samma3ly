BEGIN;
SET LOCAL search_path = public, extensions, pg_temp;
SELECT plan(7);
SET LOCAL ROLE authenticated;
SELECT throws_ok('SELECT internal_lifecycle(NULL,NULL,NULL)','42501',NULL,'no lifecycle impersonation');
SELECT throws_ok('SELECT internal_confirm_deletion(NULL)','42501',NULL,'no false confirmation');
SELECT throws_ok('SELECT * FROM private.audio_deletions','42501',NULL,'private queue');
SELECT throws_ok('SELECT * FROM private.closing_accounts','42501',NULL,'private account fence');
RESET ROLE;
INSERT INTO private.audio_deletions(path) VALUES ('closed.m4a');
SELECT throws_ok($$INSERT INTO storage.objects(bucket_id,name) VALUES ('recitations','closed.m4a')$$,
  'P0001','INTENT_CONFLICT','late signed upload cannot recreate deleted audio');
SET LOCAL ROLE anon;
SELECT throws_ok('SELECT internal_lifecycle(NULL,NULL,NULL)','42501',NULL,'anonymous lifecycle denied');
SELECT throws_ok('SELECT internal_confirm_deletion(NULL)','42501',NULL,'anonymous confirmation denied');
SELECT * FROM finish();
ROLLBACK;
