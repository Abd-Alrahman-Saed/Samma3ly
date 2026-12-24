BEGIN;
SET LOCAL search_path = public, extensions, pg_temp;
SELECT plan(5);
SELECT set_config('fixture.actor',gen_random_uuid()::text,true);
INSERT INTO auth.users(id) VALUES(current_setting('fixture.actor')::uuid);
INSERT INTO device_tokens(id,user_id,fcm_token)
  SELECT id,id,'synthetic-' || id FROM profiles WHERE id = current_setting('fixture.actor')::uuid;
SET LOCAL ROLE authenticated;
SELECT throws_ok('SELECT internal_prune_device_token(NULL,NULL,NULL)','42501',NULL,'no user token pruning');
SET LOCAL ROLE anon;
SELECT throws_ok('SELECT internal_prune_device_token(NULL,NULL,NULL)','42501',NULL,'no anonymous pruning');
SET LOCAL ROLE service_role;
SELECT is(internal_prune_device_token(id,user_id,'stale-' || fcm_token),false,'rotated token preserved')
  FROM device_tokens WHERE user_id = current_setting('fixture.actor')::uuid;
SELECT is(internal_prune_device_token(id,gen_random_uuid(),fcm_token),false,'new owner preserved')
  FROM device_tokens WHERE user_id = current_setting('fixture.actor')::uuid;
SELECT is(internal_prune_device_token(id,user_id,fcm_token),true,'exact match deleted')
  FROM device_tokens WHERE user_id = current_setting('fixture.actor')::uuid;
SELECT * FROM finish();
ROLLBACK;
