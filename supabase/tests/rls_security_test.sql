-- TS-006..009. Run with supabase test db against a disposable local stack.
-- All identities, objects and quota changes are synthetic and rolled back.
BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = public, extensions, pg_temp;
SELECT plan(222);

-- Session-local handles let negative tests target real rows hidden by RLS.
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
FROM unnest(ARRAY['teacher_a','teacher_b','student_a','student_b','upload','expired','retake']) k;

SELECT is((SELECT count(*) FROM pg_class WHERE relnamespace = 'public'::regnamespace
  AND relkind = 'r' AND relrowsecurity AND relforcerowsecurity), 24::bigint, '24 forced RLS tables');
SELECT is_empty($$SELECT relname FROM pg_class WHERE relnamespace = 'public'::regnamespace
  AND relkind = 'r' AND has_table_privilege('anon',oid,'SELECT,INSERT,UPDATE,DELETE,TRUNCATE,REFERENCES,TRIGGER')$$,
  'anonymous clients have no table grants');
SELECT is((SELECT array_agg(tablename::text) FROM pg_publication_tables
  WHERE pubname = 'supabase_realtime' AND schemaname = 'public'), ARRAY['notifications'], 'Realtime scope');
SELECT is((SELECT count(*) FROM public.surahs),114::bigint,'all surahs');
SELECT is((SELECT count(DISTINCT page_number) FROM public.mushaf_pages),604::bigint,'all pages');
SELECT is((SELECT count(DISTINCT global_quarter) FROM public.juz_quarters),240::bigint,'all quarters');
SELECT ok((SELECT NOT public AND file_size_limit = 10485760
  AND allowed_mime_types = ARRAY['audio/mp4','audio/x-m4a','audio/m4a']
  FROM storage.buckets WHERE id = 'recitations'),'private capped bucket');
SELECT is((SELECT count(*) FROM pg_proc WHERE pronamespace = 'public'::regnamespace
  AND left(proname,4) = 'rpc_' AND prosecdef AND 'search_path=public, pg_temp' = ANY(proconfig)
  AND has_function_privilege('authenticated',oid,'EXECUTE')
  AND NOT has_function_privilege('anon',oid,'EXECUTE')
  AND NOT has_function_privilege('service_role',oid,'EXECUTE')),18::bigint,'18 authenticated RPCs only');
SELECT is((SELECT count(*) FROM pg_proc WHERE pronamespace = 'public'::regnamespace
  AND left(proname,9) = 'internal_' AND prosecdef AND 'search_path=public, pg_temp' = ANY(proconfig)
  AND has_function_privilege('service_role',oid,'EXECUTE')
  AND NOT has_function_privilege('anon',oid,'EXECUTE')
  AND NOT has_function_privilege('authenticated',oid,'EXECUTE')),11::bigint,'service-only upload, accounting, lifecycle and retention');
SELECT is_empty($$SELECT proname FROM pg_proc WHERE pronamespace = 'private'::regnamespace
  AND has_function_privilege('authenticated',oid,'EXECUTE')$$,'private helpers inaccessible');

INSERT INTO auth.users (id,raw_user_meta_data) VALUES
  (pg_temp.uid('teacher_a'),'{"full_name":"  ","name":"Teacher A"}'),
  (pg_temp.uid('teacher_b'),jsonb_build_object('full_name',repeat('ب',90))),
  (pg_temp.uid('student_a'),NULL),(pg_temp.uid('student_b'),'{}');
SELECT is((SELECT display_name FROM profiles WHERE id = pg_temp.uid('student_a')),'مستخدم سمعلي','fallback name');
SELECT is((SELECT display_name FROM profiles WHERE id = pg_temp.uid('teacher_b')),repeat('ب',80),'Unicode name cap');
UPDATE profiles SET is_teacher = true WHERE id IN (pg_temp.uid('teacher_a'),pg_temp.uid('teacher_b'));
UPDATE profiles SET is_student = true WHERE id IN (pg_temp.uid('teacher_a'),pg_temp.uid('student_a'),pg_temp.uid('student_b'));
UPDATE profiles SET is_operator = true WHERE id = pg_temp.uid('teacher_b');

SET LOCAL ROLE anon;
SELECT throws_ok(format('SELECT * FROM public.%I',relname),'42501',NULL,'anon denied on ' || relname)
FROM pg_class WHERE relnamespace = 'public'::regnamespace AND relkind = 'r' ORDER BY relname;
SELECT throws_ok('SELECT rpc_generate_invite_code()','42501',NULL,'anon cannot call an authenticated RPC');

SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claims = '{}';
SELECT throws_ok('SELECT rpc_generate_invite_code()','42501','UNAUTHENTICATED','missing user identity');
SELECT pg_temp.login('teacher_a');
SELECT throws_ok($$UPDATE profiles SET is_operator = true WHERE id = auth.uid()$$,
  '42501','PROFILE_FIELD_FORBIDDEN','operator escalation');
SELECT throws_ok($$UPDATE profiles SET id = gen_random_uuid() WHERE id = auth.uid()$$,
  '42501','PROFILE_FIELD_FORBIDDEN','identity replacement');
SELECT throws_ok($$UPDATE profiles SET created_at = now() - interval '1 day' WHERE id = auth.uid()$$,
  '42501','PROFILE_FIELD_FORBIDDEN','creation timestamp immutable');
SELECT throws_ok('SELECT rpc_get_operator_health()','42501','FORBIDDEN','non-operator denied');
SELECT throws_ok('SELECT * FROM ops_heartbeat','42501',NULL,'direct usage access denied');
SELECT throws_ok('SELECT * FROM invite_redeem_attempts','42501',NULL,'attempt log hidden');
SELECT throws_ok('SELECT internal_recompute_storage_bytes()','42501',NULL,'no accounting access');
SELECT throws_ok('SELECT internal_prepare_upload(NULL,NULL,1,5,NULL)','42501',NULL,'no intent creation');
SELECT throws_ok('SELECT internal_finalize_submission(NULL,NULL,1,NULL)','42501',NULL,'no direct finalize');
SELECT throws_ok('SELECT internal_upload_object(NULL,NULL)','42501',NULL,'no direct object snapshot');
SELECT pg_temp.keep('old_code',rpc_generate_invite_code()->>'code');
SELECT pg_temp.keep('code_a',rpc_generate_invite_code()->>'code');
SELECT ok(pg_temp.val('code_a') ~ '^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}$'
  AND pg_temp.val('code_a') <> pg_temp.val('old_code'),'new unambiguous code');
SELECT is(rpc_redeem_invite_code(pg_temp.val('code_a'))->>'code','SELF_LINK_FORBIDDEN','dual-role self-link');
SELECT throws_ok($$SELECT rpc_upsert_assignment(NULL,auth.uid())$$,'P0001','SELF_LINK_FORBIDDEN','self-assignment');

SELECT pg_temp.login('teacher_b');
SELECT pg_temp.keep('code_b',rpc_generate_invite_code()->>'code');
SELECT throws_ok($$SELECT rpc_lookup_invite_code(pg_temp.val('code_a'))$$,'42501','FORBIDDEN','teacher-only preview');
SELECT is_empty($$SELECT FROM invite_codes WHERE teacher_id = pg_temp.uid('teacher_a')$$,'other teacher code hidden');
SELECT ok(rpc_get_operator_health() ?& ARRAY['total_storage_bytes','storage_pct','circuit_breaker_state',
  'pending_submissions','last_sweep_at'],'operator aggregates');

SELECT pg_temp.login('student_b');
SELECT is(rpc_lookup_invite_code(pg_temp.val('old_code'))->>'code','INVALID_INVITE_CODE','revoked preview');
SELECT is(rpc_redeem_invite_code(pg_temp.val('old_code'))->>'code','INVALID_INVITE_CODE','revoked redemption');
SELECT is((CASE WHEN n % 2 = 0 THEN rpc_lookup_invite_code('00000000')
  ELSE rpc_redeem_invite_code('00000000') END)->>'code','INVALID_INVITE_CODE','failed attempt ' || n)
FROM generate_series(3,10) n;
SELECT is(rpc_redeem_invite_code('00000000')->>'code','RATE_LIMITED','11th failed attempt');
SELECT is(current_setting('response.status'),'429','HTTP rate-limit status');
SELECT is(rpc_lookup_invite_code(pg_temp.val('code_a'))->>'code','RATE_LIMITED','shared lookup/redeem budget');
RESET ROLE;
SELECT is((SELECT count(*) FROM invite_redeem_attempts WHERE user_id = pg_temp.uid('student_b') AND NOT succeeded),
  10::bigint,'failed attempts persisted');
UPDATE invite_redeem_attempts SET attempted_at = now() - interval '61 minutes'
  WHERE user_id = pg_temp.uid('student_b');
SET LOCAL ROLE authenticated;
SELECT is(rpc_lookup_invite_code(pg_temp.val('code_a')),'{"teacher_display_name":"Teacher A"}'::jsonb,
  'preview after window returns name only');
SELECT pg_temp.keep('cancelled',rpc_redeem_invite_code(pg_temp.val('code_a'))->>'link_id');
SELECT is(rpc_cancel_connection_request(pg_temp.uid('cancelled'))->>'status','cancelled','student cancels');
SELECT is(rpc_cancel_connection_request(pg_temp.uid('cancelled'))->>'status','cancelled','idempotent cancel');
SELECT pg_temp.keep('rejected',rpc_redeem_invite_code(pg_temp.val('code_a'))->>'link_id');
SELECT pg_temp.login('teacher_a');
SELECT is(rpc_respond_connection_request(pg_temp.uid('rejected'),false,'declined')->>'status','rejected','teacher rejects');
SELECT pg_temp.login('student_a');
SELECT throws_ok('SELECT rpc_generate_invite_code()','42501','FORBIDDEN','student-only invite generation');
UPDATE profiles SET is_minor = true, guardian_consent_confirmed = true, guardian_consent_at = now()
  WHERE id = auth.uid();
SELECT throws_ok($$UPDATE profiles SET is_minor = false, guardian_consent_confirmed = false WHERE id = auth.uid()$$,
  '42501','PROFILE_FIELD_FORBIDDEN','minor consent cannot be removed');
SELECT pg_temp.keep('link',rpc_redeem_invite_code(pg_temp.val('code_a'))->>'link_id');
SELECT is(rpc_redeem_invite_code(pg_temp.val('code_b'))->>'code','ACTIVE_LINK_EXISTS','no second pending request');
SELECT pg_temp.login('student_b');
SELECT throws_ok($$SELECT rpc_cancel_connection_request(pg_temp.uid('link'))$$,
  'P0001','REQUEST_NOT_PENDING','cannot cancel another student request');
SELECT pg_temp.login('teacher_b');
SELECT throws_ok($$SELECT rpc_respond_connection_request(pg_temp.uid('link'),true)$$,
  'P0001','REQUEST_NOT_PENDING','wrong teacher approval');
SELECT pg_temp.login('teacher_a');
SELECT is((SELECT count(*) FROM notifications WHERE entity_id = pg_temp.uid('link')
  AND type = 'connection_requested'),1::bigint,'one teacher notification');
SELECT is(rpc_respond_connection_request(pg_temp.uid('link'),true)->>'status','active','teacher approves');
SELECT pg_temp.login('student_a');
SELECT is(rpc_redeem_invite_code(pg_temp.val('code_b'))->>'code','ACTIVE_LINK_EXISTS','no second active teacher');
SELECT throws_ok($$SELECT rpc_cancel_connection_request(pg_temp.uid('link'))$$,
  'P0001','REQUEST_NOT_PENDING','approved link cannot be cancelled as pending');

-- Test the physical constraints under the migration owner separately from client grants.
RESET ROLE;
SELECT throws_ok($$INSERT INTO teacher_student_links (teacher_id,student_id,status)
  VALUES (pg_temp.uid('teacher_a'),pg_temp.uid('teacher_a'),'pending')$$,'23514',NULL,'self-link check');
SELECT throws_ok($$INSERT INTO teacher_student_links (teacher_id,student_id,status)
  VALUES (pg_temp.uid('teacher_b'),pg_temp.uid('student_a'),'active')$$,'23505',NULL,'unique active teacher');
SELECT throws_ok($$INSERT INTO recitation_assignments
  (link_id,teacher_id,student_id,recitation_type,selection_mode,portion_label_ar)
  VALUES (pg_temp.uid('link'),pg_temp.uid('teacher_a'),pg_temp.uid('teacher_a'),
          'revision','full_surah','الفاتحة')$$,'23514',NULL,'self-assignment check');
SELECT throws_ok($$INSERT INTO upload_intents
  (client_submission_id,student_id,teacher_id,link_id,storage_path,expected_size_bytes,duration_sec,metadata_json)
  VALUES (pg_temp.uid('upload'),pg_temp.uid('teacher_a'),pg_temp.uid('teacher_a'),
          pg_temp.uid('link'),pg_temp.val('upload'),64,5,'{}')$$,'23514',NULL,'self-upload check');
SELECT throws_ok($$INSERT INTO recitation_submissions
  (client_submission_id,link_id,teacher_id,student_id,recitation_type,selection_mode,portion_label_ar,
   audio_storage_path,audio_size_bytes,audio_duration_sec,audio_expires_at)
  VALUES (pg_temp.uid('upload'),pg_temp.uid('link'),pg_temp.uid('teacher_a'),pg_temp.uid('teacher_a'),
          'revision','full_surah','الفاتحة',pg_temp.val('upload'),64,5,now()+interval '60 days')$$,
  '23514',NULL,'self-submission check');

-- T-008 assignment, ordered Quran portion and ownership.
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher_a');
SELECT pg_temp.keep('meta','{"portion_label_ar":"الفاتحة"}');
SELECT pg_temp.keep('segments','[{"segment_order":1,"surah_id":1,"from_ayah":1,"to_ayah":7,"is_full_surah":true}]');
SELECT throws_ok($$SELECT rpc_upsert_assignment(NULL,pg_temp.uid('student_b'))$$,
  'P0001','NO_ACTIVE_LINK','unlinked assignment');
SELECT throws_ok($$SELECT rpc_upsert_assignment(NULL,pg_temp.uid('student_a'),'revision','full_surah',
  pg_temp.val('meta')::jsonb,'[{"surah_id":1,"from_ayah":1,"to_ayah":8,"is_full_surah":true}]')$$,
  'P0001','INVALID_PORTION','ayah out of bounds');
SELECT throws_ok($$SELECT rpc_upsert_assignment(NULL,pg_temp.uid('student_a'),'revision','page_range',
  '{"portion_label_ar":"٦٠٤","from_page":604,"to_page":604}',pg_temp.val('segments')::jsonb)$$,
  'P0001','INVALID_PORTION','page cannot claim mismatched canonical segments');
SELECT throws_ok($$SELECT rpc_upsert_assignment(NULL,pg_temp.uid('student_a'),'revision','juz_quarter',
  '{"portion_label_ar":"١","juz_number":1,"from_quarter":1,"to_quarter":9}',pg_temp.val('segments')::jsonb)$$,
  'P0001','INVALID_PORTION','quarter out of bounds');
SELECT pg_temp.keep('assignment',rpc_upsert_assignment(NULL,pg_temp.uid('student_a'),'revision','full_surah',
  pg_temp.val('meta')::jsonb,pg_temp.val('segments')::jsonb)->>'assignment_id');
SELECT is(rpc_upsert_assignment(pg_temp.uid('assignment'),pg_temp.uid('student_a'),'revision','full_surah',
  pg_temp.val('meta')::jsonb,pg_temp.val('segments')::jsonb,NULL,'Updated')->>'status','assigned','open assignment edit');
SELECT is((SELECT instructions FROM recitation_assignments WHERE id = pg_temp.uid('assignment')),'Updated','edit stored');
SELECT pg_temp.keep('cancel_task',rpc_upsert_assignment(NULL,pg_temp.uid('student_a'),'revision','full_surah',
  pg_temp.val('meta')::jsonb,pg_temp.val('segments')::jsonb)->>'assignment_id');
SELECT is(rpc_cancel_assignment(pg_temp.uid('cancel_task'))->>'status','cancelled','cancel assigned task');
SELECT throws_ok($$SELECT rpc_cancel_assignment(pg_temp.uid('cancel_task'))$$,
  'P0001','ASSIGNMENT_NOT_CANCELLABLE','cancelled task is terminal');
SELECT pg_temp.login('student_a');
SELECT is((SELECT count(*) FROM notifications WHERE entity_id = pg_temp.uid('assignment')
  AND type = 'assignment_created'),1::bigint,'editing assignment did not notify twice');
SELECT throws_ok($$UPDATE notifications SET body_ar = 'tampered' WHERE entity_id = pg_temp.uid('assignment')$$,
  '42501','NOTIFICATION_FIELD_FORBIDDEN','notification content immutable');
UPDATE notifications SET read_at = now() WHERE entity_id = pg_temp.uid('assignment');
SELECT is((SELECT read_at FROM notifications WHERE entity_id = pg_temp.uid('assignment')),now(),'recipient marks as read');
INSERT INTO device_tokens(user_id,fcm_token) VALUES (auth.uid(),pg_temp.val('upload'));
SELECT throws_ok($$INSERT INTO device_tokens(user_id,fcm_token) VALUES (pg_temp.uid('student_b'),pg_temp.val('expired'))$$,
  '42501',NULL,'cannot register another user token');
SELECT throws_ok($$SELECT rpc_cancel_assignment(pg_temp.uid('assignment'))$$,
  '42501','ACCESS_DENIED','student cannot cancel teacher assignment');

-- Storage metadata fixtures exercise RLS, not actual bytes (T-010 covers Storage HTTP).
RESET ROLE;
UPDATE ops_heartbeat SET cached_storage_bytes = 0 WHERE id = 1;
SELECT pg_temp.keep('metadata',jsonb_build_object('link_id',pg_temp.uid('link'),
  'teacher_id',pg_temp.uid('teacher_a'),'assignment_id',pg_temp.uid('assignment'),
  'recitation_type','revision','selection_mode','full_surah','selection_meta',pg_temp.val('meta')::jsonb,
  'segments',pg_temp.val('segments')::jsonb)::text);
SET LOCAL ROLE service_role;
SELECT throws_ok($$SELECT internal_prepare_upload(pg_temp.uid('student_b'),pg_temp.uid('upload'),
  64,5,pg_temp.val('metadata')::jsonb)$$,'P0001','NO_ACTIVE_LINK','cannot borrow student link');
SELECT throws_ok($$SELECT internal_prepare_upload(pg_temp.uid('student_a'),pg_temp.uid('upload'),
  10485761,5,pg_temp.val('metadata')::jsonb)$$,'P0001','INVALID_SIZE','size limit');
SELECT throws_ok($$SELECT internal_prepare_upload(pg_temp.uid('student_a'),pg_temp.uid('upload'),
  64,901,pg_temp.val('metadata')::jsonb)$$,'P0001','INVALID_DURATION','duration limit');
SELECT pg_temp.keep('path',internal_prepare_upload(pg_temp.uid('student_a'),pg_temp.uid('upload'),
  64,5,pg_temp.val('metadata')::jsonb)->>'storage_path');
SELECT is(pg_temp.val('path'),pg_temp.val('student_a') || '/' || pg_temp.val('upload') || '.m4a','owner path');
SELECT throws_ok($$SELECT internal_prepare_upload(pg_temp.uid('student_b'),pg_temp.uid('upload'),
  64,5,pg_temp.val('metadata')::jsonb)$$,'P0001','INTENT_CONFLICT','cannot reuse another student intent');
SELECT pg_temp.keep('expired_path',internal_prepare_upload(pg_temp.uid('student_a'),pg_temp.uid('expired'),
  64,5,pg_temp.val('metadata')::jsonb)->>'storage_path');
RESET ROLE;
UPDATE upload_intents SET expires_at = now() WHERE client_submission_id = pg_temp.uid('expired');
SELECT is(internal_prepare_upload(pg_temp.uid('student_a'),pg_temp.uid('expired'),
  64,5,pg_temp.val('metadata')::jsonb)->>'storage_path',pg_temp.val('expired_path'),'expired retry reuses identity');
UPDATE upload_intents SET status = 'failed' WHERE client_submission_id = pg_temp.uid('expired');
SELECT isnt(internal_prepare_upload(pg_temp.uid('student_a'),pg_temp.uid('expired'),
  64,5,pg_temp.val('metadata')::jsonb)->>'storage_path',pg_temp.val('expired_path'),'failed retry rotates object path');
SELECT pg_temp.keep('expired_path',storage_path) FROM upload_intents WHERE client_submission_id=pg_temp.uid('expired');
UPDATE upload_intents SET expires_at = now() WHERE client_submission_id = pg_temp.uid('expired');
UPDATE quota_config SET max_submissions_per_day = 1 WHERE id = 1;
SELECT throws_ok($$SELECT internal_prepare_upload(pg_temp.uid('student_a'),pg_temp.uid('retake'),
  64,5,pg_temp.val('metadata')::jsonb)$$,'P0001','QUOTA_DAILY','live reservation holds final slot');
SELECT is(internal_prepare_upload(pg_temp.uid('student_a'),pg_temp.uid('upload'),
  64,5,pg_temp.val('metadata')::jsonb)->>'storage_path',pg_temp.val('path'),'retry excludes itself');
UPDATE quota_config SET max_submissions_per_day = 4 WHERE id = 1;
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('student_b');
SELECT is_empty($$SELECT FROM upload_intents WHERE client_submission_id = pg_temp.uid('upload')$$,'foreign intent hidden');
SELECT throws_ok($$INSERT INTO storage.objects(bucket_id,name) VALUES ('recitations',pg_temp.val('path'))$$,
  '42501',NULL,'foreign path insert denied');
SELECT pg_temp.login('student_a');
SELECT throws_ok($$INSERT INTO storage.objects(bucket_id,name) VALUES ('recitations',pg_temp.val('expired_path'))$$,
  '42501',NULL,'expired intent insert denied');
SELECT throws_ok($$INSERT INTO storage.objects(bucket_id,name) VALUES ('recitations',pg_temp.val('path') || 'x')$$,
  '42501',NULL,'unreserved path insert denied');
SELECT throws_ok($$INSERT INTO storage.objects(bucket_id,name) VALUES ('recitations',pg_temp.val('path'))$$,
  '42501',NULL,'ordinary owner JWT is not a signed upload');
RESET ROLE;
INSERT INTO storage.objects(bucket_id,name,metadata,version)
  VALUES ('recitations',pg_temp.val('path'),'{"size":32}','v1');
UPDATE storage.objects SET metadata = '{"size":64}', version = 'v2'
  WHERE bucket_id = 'recitations' AND name = pg_temp.val('path');
SET LOCAL ROLE authenticated;
SELECT is((SELECT version FROM storage.objects WHERE bucket_id = 'recitations'
  AND name = pg_temp.val('path')),'v2','live owner can inspect upload for resume');
SELECT is_empty($$UPDATE storage.objects SET name = pg_temp.val('path') || 'x'
  WHERE bucket_id = 'recitations' AND name = pg_temp.val('path') RETURNING id$$,'TUS path cannot be redirected');
SELECT is_empty($$UPDATE storage.objects SET version = 'tampered'
  WHERE bucket_id = 'recitations' AND name = pg_temp.val('path') RETURNING id$$,'unsigned replacement denied');
SELECT throws_ok($$DELETE FROM storage.objects WHERE bucket_id = 'recitations' AND name = pg_temp.val('path')$$,
  '42501',NULL,'direct Storage delete denied');
SELECT is_empty($$SELECT FROM pg_policies WHERE schemaname='storage' AND tablename='objects'
  AND cmd IN ('ALL','DELETE') AND roles && ARRAY['public','authenticated']::name[]$$,'no client delete policy');
SELECT pg_temp.login('teacher_a');
SELECT is_empty($$SELECT FROM storage.objects WHERE name = pg_temp.val('path')$$,'teacher cannot read upload');
SELECT is_empty($$UPDATE storage.objects SET version = 'tampered' WHERE name = pg_temp.val('path') RETURNING id$$,
  'teacher cannot change upload');
SELECT pg_temp.login('student_b');
SELECT is_empty($$SELECT FROM storage.objects WHERE name = pg_temp.val('path')$$,'student B cannot read upload');
SELECT is_empty($$UPDATE storage.objects SET version = 'tampered' WHERE name = pg_temp.val('path') RETURNING id$$,
  'student B cannot change upload');

SET LOCAL ROLE service_role;
SELECT throws_ok($$SELECT internal_upload_object(pg_temp.uid('student_b'),pg_temp.uid('upload'))$$,
  'P0001','INTENT_NOT_FOUND','wrong user snapshot refused');
SELECT is(internal_upload_object(pg_temp.uid('student_a'),pg_temp.uid('upload'))->>'version','v2','object snapshot');
SELECT throws_ok($$SELECT internal_upload_object(pg_temp.uid('student_a'),pg_temp.uid('upload'),'v1')$$,
  'P0001','OBJECT_CHANGED','stale rejection cannot quarantine replacement');
SELECT throws_ok($$SELECT internal_finalize_submission(pg_temp.uid('student_a'),pg_temp.uid('upload'),64,'v1')$$,
  'P0001','OBJECT_CHANGED','stale version rejected');
SELECT throws_ok($$SELECT internal_finalize_submission(pg_temp.uid('student_b'),pg_temp.uid('upload'),64,'v2')$$,
  'P0001','INTENT_NOT_FOUND','wrong student cannot finalize');
SELECT is(internal_recompute_storage_bytes(),64::bigint,'recompute counts staged bytes');
SELECT pg_temp.keep('submission',internal_finalize_submission(pg_temp.uid('student_a'),pg_temp.uid('upload'),
  64,'v2')->>'submission_id');
SELECT is(internal_finalize_submission(pg_temp.uid('student_a'),pg_temp.uid('upload'),64,'v2'),
  jsonb_build_object('submission_id',pg_temp.uid('submission'),'already_finalized',true),'idempotent finalize');
RESET ROLE;
SELECT is((SELECT cached_storage_bytes FROM ops_heartbeat WHERE id=1),64::bigint,'finalize counted bytes once');
SELECT is((SELECT status FROM recitation_assignments WHERE id = pg_temp.uid('assignment')),'submitted','task submitted');
SELECT is((SELECT count(*) FROM notifications WHERE entity_id = pg_temp.uid('submission')
  AND type = 'submission_received'),1::bigint,'one submission notification');
SELECT throws_ok($$INSERT INTO recitation_evaluations(submission_id,teacher_id,student_id)
  VALUES (pg_temp.uid('submission'),pg_temp.uid('teacher_a'),pg_temp.uid('teacher_a'))$$,
  '23514',NULL,'self-evaluation check');
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('student_a');
SELECT is_empty($$SELECT FROM storage.objects WHERE name = pg_temp.val('path')$$,'owner loses direct access after finalize');
SELECT is_empty($$UPDATE storage.objects SET version = 'tampered' WHERE name = pg_temp.val('path') RETURNING id$$,
  'finalized object is immutable to client');
SELECT is((SELECT audio_expires_at FROM recitation_submissions WHERE id = pg_temp.uid('submission')),
  now()+interval '60 days','unevaluated expiry');

-- Exercise quotas with this student's single submission and transaction-local caps.
RESET ROLE;
SELECT pg_temp.keep('free', (pg_temp.val('metadata')::jsonb - 'assignment_id')::text);
UPDATE quota_config SET max_submissions_per_day = 1 WHERE id = 1;
SELECT throws_ok($$SELECT internal_prepare_upload(pg_temp.uid('student_a'),pg_temp.uid('retake'),
  64,5,pg_temp.val('free')::jsonb)$$,'P0001','QUOTA_DAILY','daily cap');
UPDATE quota_config SET max_submissions_per_day = 4, max_submissions_per_30d = 1 WHERE id = 1;
SELECT throws_ok($$SELECT internal_prepare_upload(pg_temp.uid('student_a'),pg_temp.uid('retake'),
  64,5,pg_temp.val('free')::jsonb)$$,'P0001','QUOTA_MONTHLY','rolling cap');
UPDATE quota_config SET max_submissions_per_30d = 125, max_pending_submissions = 1 WHERE id = 1;
SELECT lives_ok($$SELECT internal_prepare_upload(pg_temp.uid('student_a'),pg_temp.uid('retake'),
  64,5,pg_temp.val('free')::jsonb)$$,'pending cap removed: allows upload even with pending >= max_pending_submissions');
DELETE FROM upload_intents WHERE student_id = pg_temp.uid('student_a') AND client_submission_id = pg_temp.uid('retake');
UPDATE quota_config SET max_pending_submissions = 5 WHERE id = 1;
UPDATE ops_heartbeat SET cached_storage_bytes = 900000000 WHERE id = 1;
SELECT throws_ok($$SELECT internal_prepare_upload(pg_temp.uid('student_a'),pg_temp.uid('retake'),
  64,5,pg_temp.val('free')::jsonb)$$,'P0001','STORAGE_CIRCUIT_BREAKER','90 percent breaker');
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher_b');
SELECT is(rpc_get_operator_health()->>'circuit_breaker_state','paused','operator sees pause');
SET LOCAL ROLE service_role;
SELECT ok(internal_recompute_storage_bytes() >= 64,'accounting includes fixture object');
RESET ROLE;
UPDATE ops_heartbeat SET cached_storage_bytes = 64 WHERE id = 1;

-- Both foreign accounts know the real IDs. Neither may read or mutate the rows.
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('student_b');
SELECT is_empty($$SELECT FROM profiles WHERE id = pg_temp.uid('student_a')$$,'foreign profile hidden');
SELECT is_empty($$UPDATE profiles SET display_name = 'tampered' WHERE id = pg_temp.uid('student_a') RETURNING id$$,
  'foreign profile immutable');
SELECT is_empty($$SELECT FROM teacher_student_links WHERE id = pg_temp.uid('link')$$,'foreign link hidden');
SELECT is_empty($$SELECT FROM device_tokens WHERE fcm_token = pg_temp.val('upload')$$,'foreign token hidden');
SELECT is_empty($$DELETE FROM device_tokens WHERE fcm_token = pg_temp.val('upload') RETURNING id$$,'foreign token immutable');
SELECT is_empty($$SELECT FROM notifications WHERE entity_id = pg_temp.uid('assignment')$$,'foreign notifications hidden');
SELECT is_empty($$UPDATE notifications SET read_at = NULL WHERE entity_id = pg_temp.uid('assignment') RETURNING id$$,
  'foreign notification immutable');
SELECT is_empty($$SELECT FROM recitation_assignments WHERE id = pg_temp.uid('assignment')$$,'foreign assignment hidden');
SELECT is_empty($$SELECT FROM recitation_assignment_segments WHERE assignment_id = pg_temp.uid('assignment')$$,
  'foreign assignment segments hidden');
SELECT is_empty($$SELECT FROM recitation_submissions WHERE id = pg_temp.uid('submission')$$,'foreign submission hidden');
SELECT is_empty($$SELECT FROM recitation_submission_segments WHERE submission_id = pg_temp.uid('submission')$$,
  'foreign submission segments hidden');
SELECT pg_temp.login('teacher_b');
SELECT is_empty($$SELECT FROM recitation_submissions WHERE id = pg_temp.uid('submission')$$,'other teacher submission hidden');
SELECT is_empty($$SELECT FROM recitation_assignments WHERE id = pg_temp.uid('assignment')$$,'other teacher assignment hidden');
SELECT throws_ok($$SELECT rpc_cancel_assignment(pg_temp.uid('assignment'))$$,'42501','ACCESS_DENIED','foreign cancellation');
SELECT throws_ok($$SELECT rpc_start_submission_review(pg_temp.uid('submission'))$$,'42501','FORBIDDEN','foreign review');
SELECT throws_ok($$SELECT rpc_publish_evaluation(pg_temp.uid('submission'),'اجتاز')$$,'42501','FORBIDDEN','foreign publish');
SELECT throws_ok($$INSERT INTO recitation_evaluations(submission_id,teacher_id,student_id)
  VALUES (pg_temp.uid('submission'),auth.uid(),pg_temp.uid('student_a'))$$,
  '42501',NULL,'unassigned teacher cannot draft');

-- Review locking, draft confidentiality and publication atomicity.
SELECT pg_temp.login('teacher_a');
SELECT throws_ok($$SELECT rpc_upsert_assignment(pg_temp.uid('assignment'),pg_temp.uid('student_a'),
  'revision','full_surah',pg_temp.val('meta')::jsonb,pg_temp.val('segments')::jsonb)$$,
  'P0001','ASSIGNMENT_NOT_EDITABLE','cannot edit a submitted assignment');
SELECT is(rpc_start_submission_review(pg_temp.uid('submission'))->>'status','in_review','teacher starts review');
SELECT is(rpc_start_submission_review(pg_temp.uid('submission'))->>'status','in_review','idempotent review');
SELECT throws_ok($$INSERT INTO recitation_evaluations(submission_id,teacher_id,student_id)
  VALUES (pg_temp.uid('submission'),auth.uid(),pg_temp.uid('student_b'))$$,
  '42501',NULL,'teacher cannot misattribute draft');
SELECT throws_ok($$INSERT INTO recitation_evaluations(submission_id,teacher_id,student_id,status,recitation_outcome)
  VALUES (pg_temp.uid('submission'),auth.uid(),pg_temp.uid('student_a'),'published','اجتاز')$$,
  '42501',NULL,'direct publish insert denied');
INSERT INTO recitation_evaluations(submission_id,teacher_id,student_id,memorization_score)
  VALUES (pg_temp.uid('submission'),auth.uid(),pg_temp.uid('student_a'),8);
SELECT pg_temp.keep('evaluation',id::text) FROM recitation_evaluations WHERE submission_id = pg_temp.uid('submission');
UPDATE recitation_evaluations SET general_notes = 'draft' WHERE id = pg_temp.uid('evaluation');
SELECT is((SELECT general_notes FROM recitation_evaluations WHERE id = pg_temp.uid('evaluation')),'draft','author draft update');
SELECT throws_ok($$UPDATE recitation_evaluations SET status='published' WHERE id = pg_temp.uid('evaluation')$$,
  '42501',NULL,'author cannot bypass publish RPC');
INSERT INTO evaluation_timestamp_notes(evaluation_id,timestamp_ms,note_text)
  VALUES (pg_temp.uid('evaluation'),1000,'draft note');
SELECT throws_ok($$INSERT INTO evaluation_timestamp_notes(evaluation_id,timestamp_ms,note_text)
  VALUES (pg_temp.uid('evaluation'),5001,'past end')$$,'42501',NULL,'draft timestamp respects duration');
SELECT pg_temp.login('student_a');
SELECT is_empty($$SELECT FROM recitation_evaluations WHERE id = pg_temp.uid('evaluation')$$,'student cannot see draft');
SELECT is_empty($$SELECT FROM evaluation_timestamp_notes WHERE evaluation_id = pg_temp.uid('evaluation')$$,
  'student cannot see draft notes');
SELECT throws_ok($$INSERT INTO recitation_evaluations(submission_id,teacher_id,student_id)
  VALUES (pg_temp.uid('submission'),pg_temp.uid('teacher_a'),auth.uid())$$,
  '42501',NULL,'student cannot insert evaluation');
SELECT is_empty($$UPDATE recitation_evaluations SET general_notes = 'tampered'
  WHERE id = pg_temp.uid('evaluation') RETURNING id$$,'student cannot edit draft');
SELECT throws_ok($$INSERT INTO evaluation_timestamp_notes(evaluation_id,timestamp_ms,note_text)
  VALUES (pg_temp.uid('evaluation'),1,'tampered')$$,'42501',NULL,'student cannot add notes');
SELECT throws_ok($$SELECT rpc_publish_evaluation(pg_temp.uid('submission'),'اجتاز')$$,'42501','FORBIDDEN','student publish denied');
SELECT throws_ok($$UPDATE recitation_submissions SET status = 'withdrawn' WHERE id = pg_temp.uid('submission')$$,
  '42501',NULL,'no direct student withdrawal during review');
SELECT pg_temp.login('teacher_a');
SELECT throws_ok($$SELECT rpc_publish_evaluation(pg_temp.uid('submission'),NULL)$$,
  'P0001','INVALID_OUTCOME','mandatory outcome');
SELECT throws_ok($$SELECT rpc_publish_evaluation(pg_temp.uid('submission'),'اجتاز',8)$$,
  'P0001','INVALID_SCORES','partial scores rejected');
SELECT throws_ok($$SELECT rpc_publish_evaluation(pg_temp.uid('submission'),'اجتاز',10.1,9,8,7)$$,
  'P0001','INVALID_SCORES','out-of-range score');
SELECT throws_ok($$SELECT rpc_publish_evaluation(pg_temp.uid('submission'),'اجتاز',
  p_timestamp_notes => '[{"timestamp_ms":5001,"note_text":"past end"}]')$$,
  'P0001','INVALID_TIMESTAMP_NOTE','publication timestamp exceeds duration');
SELECT throws_ok($$SELECT rpc_publish_evaluation(pg_temp.uid('submission'),'اجتاز',
  p_timestamp_notes => '[{"timestamp_ms":0,"note_text":"wrong ayah","surah_id":1,"ayah_number":8}]')$$,
  'P0001','INVALID_TIMESTAMP_NOTE','publication note outside assigned portion');
SELECT is((SELECT status FROM recitation_evaluations WHERE id = pg_temp.uid('evaluation')),'draft','failed publish rolled back');
SELECT is((SELECT note_text FROM evaluation_timestamp_notes WHERE evaluation_id = pg_temp.uid('evaluation')),
  'draft note','failed publish preserved draft note');
SELECT is(rpc_publish_evaluation(pg_temp.uid('submission'),'اجتاز',10,9,8,7.2,'published',
  '[{"timestamp_ms":5000,"note_text":"end","surah_id":1,"ayah_number":7}]')->>'edit_version',
  '1','publish draft at version one');
SELECT is(rpc_publish_evaluation(pg_temp.uid('submission'),'اجتاز')->>'evaluation_id',
  pg_temp.val('evaluation'),'retry returns original evaluation');
SELECT is((SELECT final_score FROM recitation_evaluations WHERE id = pg_temp.uid('evaluation')),8.6::numeric,'8.55 rounds to 8.6');
SELECT is((SELECT status FROM recitation_assignments WHERE id = pg_temp.uid('assignment')),'completed','pass completes task');
SELECT is((SELECT audio_expires_at FROM recitation_submissions WHERE id = pg_temp.uid('submission')),
  now()+interval '14 days','publication retention');
SELECT is_empty($$UPDATE recitation_evaluations SET general_notes='tampered'
  WHERE id=pg_temp.uid('evaluation') RETURNING id$$,'published text requires edit RPC');
SELECT is_empty($$DELETE FROM evaluation_timestamp_notes WHERE evaluation_id=pg_temp.uid('evaluation') RETURNING id$$,
  'published notes require edit RPC');
SELECT pg_temp.login('student_a');
SELECT is((SELECT general_notes FROM recitation_evaluations WHERE id = pg_temp.uid('evaluation')),
  'published','student now sees publication');
SELECT is((SELECT note_text FROM evaluation_timestamp_notes WHERE evaluation_id = pg_temp.uid('evaluation')),
  'end','student sees replacement note');
SELECT is((SELECT count(*) FROM notifications WHERE entity_id=pg_temp.uid('evaluation')
  AND type='evaluation_published'),1::bigint,'exactly one publish notification');
SELECT throws_ok($$SELECT rpc_edit_published_evaluation(pg_temp.uid('evaluation'),1,'يُعاد')$$,
  '42501','FORBIDDEN','student cannot edit published evaluation');
SELECT pg_temp.login('student_b');
SELECT is_empty($$SELECT FROM recitation_evaluations WHERE id = pg_temp.uid('evaluation')$$,'other student publication hidden');
SELECT is_empty($$SELECT FROM evaluation_timestamp_notes WHERE evaluation_id = pg_temp.uid('evaluation')$$,
  'other student published notes hidden');
SELECT pg_temp.login('teacher_b');
SELECT is_empty($$SELECT FROM recitation_evaluations WHERE id = pg_temp.uid('evaluation')$$,'other teacher publication hidden');
SELECT throws_ok($$SELECT rpc_edit_published_evaluation(pg_temp.uid('evaluation'),1,'يُعاد')$$,
  '42501','FORBIDDEN','foreign edit denied');
SELECT pg_temp.login('teacher_a');
SELECT throws_ok($$SELECT rpc_edit_published_evaluation(pg_temp.uid('evaluation'),1,'يُعاد',10)$$,
  'P0001','INVALID_SCORES','edit rejects partial scores too');
SELECT is(rpc_edit_published_evaluation(pg_temp.uid('evaluation'),1,'يُعاد')->>'edit_version','2','edit increments version');
SELECT is((SELECT status FROM recitation_assignments WHERE id=pg_temp.uid('assignment')),'needs_repeat','repeat reopens task');
SELECT throws_ok($$SELECT rpc_edit_published_evaluation(pg_temp.uid('evaluation'),1,'اجتاز')$$,
  'P0001','VERSION_CONFLICT','stale edit refused');
SELECT is((SELECT recitation_outcome FROM recitation_evaluations WHERE id=pg_temp.uid('evaluation')),
  'يُعاد','stale edit preserved outcome');
SELECT is(rpc_edit_published_evaluation(pg_temp.uid('evaluation'),2,'اجتاز')->>'edit_version','3','reverse edit');
SELECT is((SELECT status FROM recitation_assignments WHERE id=pg_temp.uid('assignment')),'completed','reverse edit completes task');
SELECT pg_temp.login('student_a');
SELECT is((SELECT count(*) FROM notifications WHERE entity_id=pg_temp.uid('evaluation')
  AND type='evaluation_edited'),2::bigint,'one notification per accepted edit');

-- A linked retake reuses its original task. Edits to older attempts must not
-- replace the newer attempt's state.
SELECT pg_temp.keep('retry_meta',(pg_temp.val('metadata')::jsonb ||
  jsonb_build_object('parent_submission_id',pg_temp.uid('submission')))::text);
SET LOCAL ROLE service_role;
SELECT throws_ok($$SELECT internal_prepare_upload(pg_temp.uid('student_a'),pg_temp.uid('retake'),
  64,5,pg_temp.val('retry_meta')::jsonb)$$,'P0001','INVALID_PARENT','a passing outcome cannot be retried');
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher_a');
SELECT is(rpc_edit_published_evaluation(pg_temp.uid('evaluation'),3,'يُعاد')->>'edit_version','4','retake authorized');
SET LOCAL ROLE service_role;
SELECT pg_temp.keep('retry_path',internal_prepare_upload(pg_temp.uid('student_a'),pg_temp.uid('retake'),
  64,5,pg_temp.val('retry_meta')::jsonb)->>'storage_path');
RESET ROLE;
INSERT INTO storage.objects(bucket_id,name,metadata,version)
  VALUES ('recitations',pg_temp.val('retry_path'),'{"size":64}','retry');
UPDATE ops_heartbeat SET cached_storage_bytes = 900000000 WHERE id = 1;
SET LOCAL ROLE service_role;
SELECT throws_ok($$SELECT internal_finalize_submission(pg_temp.uid('student_a'),pg_temp.uid('retake'),64,'retry')$$,
  'P0001','STORAGE_CIRCUIT_BREAKER','breaker rechecked on finalize');
RESET ROLE;
UPDATE ops_heartbeat SET cached_storage_bytes = 64 WHERE id = 1;
SET LOCAL ROLE service_role;
SELECT pg_temp.keep('second',internal_finalize_submission(pg_temp.uid('student_a'),pg_temp.uid('retake'),64,'retry')->>'submission_id');
SET LOCAL ROLE authenticated;
SELECT ok((SELECT parent_submission_id = pg_temp.uid('submission') AND assignment_id = pg_temp.uid('assignment')
  AND attempt_number = 2 FROM recitation_submissions WHERE id=pg_temp.uid('second')),'linked retry is attempt two');
SELECT is(rpc_edit_published_evaluation(pg_temp.uid('evaluation'),4,'اجتاز')->>'edit_version','5','older evaluation edited');
SELECT is((SELECT status FROM recitation_assignments WHERE id=pg_temp.uid('assignment')),'submitted','retake still pending review');
SELECT pg_temp.keep('second_eval',rpc_publish_evaluation(pg_temp.uid('second'),'يُعاد')->>'evaluation_id');
SELECT ok((SELECT final_score IS NULL AND edit_version = 1 AND recitation_outcome='يُعاد'
  FROM recitation_evaluations WHERE id=pg_temp.uid('second_eval')),'publish repeat without numeric scores');
SELECT pg_temp.login('student_a');
SELECT is((SELECT type FROM notifications WHERE entity_id = pg_temp.uid('second_eval')),
  'retake_requested','repeat notification');

-- Simulate lifecycle completion without invoking T-011. Old text stays readable
-- but the former teacher must not see new assignments or submissions.
RESET ROLE;
INSERT INTO teacher_student_links(teacher_id,student_id,status)
  VALUES (pg_temp.uid('teacher_a'),pg_temp.uid('student_b'),'pending');
SELECT throws_ok($$INSERT INTO teacher_student_links(teacher_id,student_id,status)
  VALUES (pg_temp.uid('teacher_b'),pg_temp.uid('student_b'),'pending')$$,'23505',NULL,'unique pending request');
UPDATE teacher_student_links SET status = 'ended', ended_at = now() WHERE id = pg_temp.uid('link');
UPDATE recitation_assignments SET status = 'cancelled' WHERE id = pg_temp.uid('assignment');
SET LOCAL ROLE authenticated;
SELECT pg_temp.keep('new_link',rpc_redeem_invite_code(pg_temp.val('code_b'))->>'link_id');
SELECT pg_temp.login('teacher_b');
SELECT is(rpc_respond_connection_request(pg_temp.uid('new_link'),true)->>'status','active','teacher switch');
SELECT pg_temp.keep('new_assignment',rpc_upsert_assignment(NULL,pg_temp.uid('student_a'),'revision','full_surah',
  pg_temp.val('meta')::jsonb,pg_temp.val('segments')::jsonb)->>'assignment_id');
SELECT is_empty($$SELECT FROM recitation_evaluations WHERE id = pg_temp.uid('second_eval')$$,
  'new teacher cannot see old evaluation');
RESET ROLE;
SELECT pg_temp.keep('new_submission',gen_random_uuid()::text);
INSERT INTO recitation_submissions
  (id,client_submission_id,link_id,teacher_id,student_id,assignment_id,recitation_type,selection_mode,
   portion_label_ar,audio_storage_path,audio_size_bytes,audio_duration_sec,audio_expires_at)
  VALUES (pg_temp.uid('new_submission'),gen_random_uuid(),pg_temp.uid('new_link'),pg_temp.uid('teacher_b'),
          pg_temp.uid('student_a'),pg_temp.uid('new_assignment'),'revision','full_surah','الفاتحة',
          pg_temp.val('new_submission'),64,5,now()+interval '60 days');
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher_a');
SELECT is((SELECT status FROM recitation_evaluations WHERE id = pg_temp.uid('second_eval')),
  'published','former teacher retains published history');
SELECT throws_ok($$SELECT rpc_edit_published_evaluation(pg_temp.uid('second_eval'),1,'اجتاز')$$,
  '42501','FORBIDDEN','ended history is read-only');
SELECT is_empty($$SELECT FROM teacher_student_links WHERE id = pg_temp.uid('new_link')$$,'former teacher new link hidden');
SELECT is_empty($$SELECT FROM recitation_assignments WHERE id = pg_temp.uid('new_assignment')$$,
  'former teacher new assignment hidden');
SELECT is_empty($$SELECT FROM recitation_submissions WHERE id = pg_temp.uid('new_submission')$$,
  'former teacher new submission hidden');
SELECT throws_ok($$SELECT rpc_start_submission_review(pg_temp.uid('new_submission'))$$,
  '42501','FORBIDDEN','former teacher cannot review new submission');
SELECT throws_ok($$SELECT rpc_upsert_assignment(NULL,pg_temp.uid('student_a'))$$,
  'P0001','NO_ACTIVE_LINK','former teacher cannot assign');
RESET ROLE;

SELECT * FROM finish();
ROLLBACK;
