-- Live / phone-call evaluation schema, RPC, authorization, and edit tests (AC-1..AC-4).
-- Run with `supabase test db` against a disposable local stack; all fixtures roll back.
BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = public, extensions, pg_temp;
SELECT plan(27);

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
  'teacher_a','teacher_b','student_a','student_b','link_a','link_ended',
  'live_rev_cid','live_mem_cid','live_deny_cid'
]) k;

-- 1. Synthetic fixtures: Teacher A <-> Student A (active), Teacher A <-> Student B (ended), Teacher B (unrelated).
INSERT INTO auth.users (id, raw_user_meta_data) VALUES
  (pg_temp.uid('teacher_a'), '{"name":"Teacher A"}'),
  (pg_temp.uid('teacher_b'), '{"name":"Teacher B"}'),
  (pg_temp.uid('student_a'), '{"name":"Student A"}'),
  (pg_temp.uid('student_b'), '{"name":"Student B"}');
UPDATE profiles SET is_teacher = true WHERE id IN (pg_temp.uid('teacher_a'), pg_temp.uid('teacher_b'));
UPDATE profiles SET is_student = true WHERE id IN (pg_temp.uid('student_a'), pg_temp.uid('student_b'));

INSERT INTO teacher_student_links (id, teacher_id, student_id, status) VALUES
  (pg_temp.uid('link_a'), pg_temp.uid('teacher_a'), pg_temp.uid('student_a'), 'active'),
  (pg_temp.uid('link_ended'), pg_temp.uid('teacher_a'), pg_temp.uid('student_b'), 'ended');

-- 2. AC-1 Schema CHECK constraints: reject mixed/invalid submission_mode + audio combinations.
SELECT throws_ok(
  format($q$
    INSERT INTO recitation_submissions (
      client_submission_id, link_id, teacher_id, student_id,
      submission_mode, recitation_type, selection_mode, portion_label_ar,
      audio_storage_path, audio_size_bytes, audio_duration_sec,
      audio_status, audio_expires_at, status
    ) VALUES (
      gen_random_uuid(), %L, %L, %L,
      'live_call', 'revision', 'full_surah', 'سورة الإخلاص',
      'some/path.m4a', 1024, 20,
      'available', now() + interval '14 days', 'evaluated'
    )
  $q$, pg_temp.uid('link_a'), pg_temp.uid('teacher_a'), pg_temp.uid('student_a')),
  '23514', NULL, 'AC-1: live_call with audio metadata violates CHECK'
);

SELECT throws_ok(
  format($q$
    INSERT INTO recitation_submissions (
      client_submission_id, link_id, teacher_id, student_id,
      submission_mode, recitation_type, selection_mode, portion_label_ar,
      audio_storage_path, audio_size_bytes, audio_duration_sec,
      audio_status, audio_expires_at, status
    ) VALUES (
      gen_random_uuid(), %L, %L, %L,
      'audio_recording', 'revision', 'full_surah', 'سورة الإخلاص',
      NULL, NULL, NULL,
      'none', NULL, 'submitted'
    )
  $q$, pg_temp.uid('link_a'), pg_temp.uid('teacher_a'), pg_temp.uid('student_a')),
  '23514', NULL, 'AC-1: audio_recording with NULL audio violates CHECK'
);

-- 3. AC-3 Authorization & denial paths on rpc_publish_live_evaluation.
SET LOCAL ROLE anon;
SELECT throws_ok(
  format($q$
    SELECT rpc_publish_live_evaluation(
      %L, %L, 'revision', 'full_surah',
      '{"portion_label_ar":"سورة الإخلاص"}'::jsonb,
      '[{"surah_id":112,"from_ayah":1,"to_ayah":4,"is_full_surah":true}]'::jsonb,
      'اجتاز', 9.0, 9.0, 9.0, 9.0, 'ممتاز', '[]'::jsonb
    )
  $q$, pg_temp.uid('live_deny_cid'), pg_temp.uid('student_a')),
  '42501', NULL, 'AC-3: anon cannot execute rpc_publish_live_evaluation'
);

SET LOCAL ROLE authenticated;
SELECT pg_temp.login('student_a');
SELECT throws_ok(
  format($q$
    SELECT rpc_publish_live_evaluation(
      %L, %L, 'revision', 'full_surah',
      '{"portion_label_ar":"سورة الإخلاص"}'::jsonb,
      '[{"surah_id":112,"from_ayah":1,"to_ayah":4,"is_full_surah":true}]'::jsonb,
      'اجتاز', 9.0, 9.0, 9.0, 9.0, 'ممتاز', '[]'::jsonb
    )
  $q$, pg_temp.uid('live_deny_cid'), pg_temp.uid('student_a')),
  '42501', 'ACCESS_DENIED', 'AC-3: student cannot publish live evaluation'
);

SELECT pg_temp.login('teacher_b');
SELECT throws_ok(
  format($q$
    SELECT rpc_publish_live_evaluation(
      %L, %L, 'revision', 'full_surah',
      '{"portion_label_ar":"سورة الإخلاص"}'::jsonb,
      '[{"surah_id":112,"from_ayah":1,"to_ayah":4,"is_full_surah":true}]'::jsonb,
      'اجتاز', 9.0, 9.0, 9.0, 9.0, 'ممتاز', '[]'::jsonb
    )
  $q$, pg_temp.uid('live_deny_cid'), pg_temp.uid('student_a')),
  NULL, 'NO_ACTIVE_LINK', 'AC-3: unrelated teacher rejected with NO_ACTIVE_LINK'
);

SELECT pg_temp.login('teacher_a');
SELECT throws_ok(
  format($q$
    SELECT rpc_publish_live_evaluation(
      %L, %L, 'revision', 'full_surah',
      '{"portion_label_ar":"سورة الإخلاص"}'::jsonb,
      '[{"surah_id":112,"from_ayah":1,"to_ayah":4,"is_full_surah":true}]'::jsonb,
      'اجتاز', 9.0, 9.0, 9.0, 9.0, 'ممتاز', '[]'::jsonb
    )
  $q$, pg_temp.uid('live_deny_cid'), pg_temp.uid('student_b')),
  NULL, 'NO_ACTIVE_LINK', 'AC-3: ended link rejected with NO_ACTIVE_LINK'
);

SELECT throws_ok(
  format($q$
    SELECT rpc_publish_live_evaluation(
      %L, %L, 'revision', 'full_surah',
      '{"portion_label_ar":"سورة الإخلاص"}'::jsonb,
      '[{"surah_id":112,"from_ayah":1,"to_ayah":4,"is_full_surah":true}]'::jsonb,
      'اجتاز', 9.0, 9.0, 9.0, 9.0, 'ممتاز', '[]'::jsonb
    )
  $q$, pg_temp.uid('live_deny_cid'), pg_temp.uid('teacher_a')),
  NULL, 'SELF_LINK_FORBIDDEN', 'AC-3: self-evaluation rejected'
);

SELECT throws_ok(
  format($q$
    SELECT rpc_publish_live_evaluation(
      %L, %L, 'revision', 'full_surah',
      '{"portion_label_ar":"سورة الإخلاص"}'::jsonb,
      '[{"surah_id":112,"from_ayah":1,"to_ayah":4,"is_full_surah":true}]'::jsonb,
      'اجتاز', 9.0, 9.0, 9.0, 9.0, NULL,
      '[{"timestamp_ms":1500,"note_text":"ملاحظة","category":"تجويد"}]'::jsonb
    )
  $q$, pg_temp.uid('live_deny_cid'), pg_temp.uid('student_a')),
  NULL, 'INVALID_TIMESTAMP_NOTE', 'AC-3: non-null timestamp_ms rejected on live_call'
);

SELECT throws_ok(
  format($q$
    SELECT rpc_publish_live_evaluation(
      %L, %L, 'revision', 'full_surah',
      '{"portion_label_ar":"سورة الإخلاص"}'::jsonb,
      '[{"surah_id":112,"from_ayah":1,"to_ayah":4,"is_full_surah":true}]'::jsonb,
      'اجتاز', 9.0, 9.0, 9.0, 9.0, NULL,
      '[{"timestamp_ms":null,"note_text":"ملاحظة","category":"تجويد","surah_id":112,"ayah_number":9}]'::jsonb
    )
  $q$, pg_temp.uid('live_deny_cid'), pg_temp.uid('student_a')),
  NULL, 'INVALID_TIMESTAMP_NOTE', 'AC-3: out-of-segment ayah_number rejected'
);

-- 4. AC-2 Happy path: revision live call with categorized notes + optional surah/ayah.
SELECT pg_temp.keep('rev_res', (
  SELECT rpc_publish_live_evaluation(
    pg_temp.uid('live_rev_cid'),
    pg_temp.uid('student_a'),
    'revision',
    'full_surah',
    '{"portion_label_ar":"سورة الإخلاص"}'::jsonb,
    '[{"surah_id":112,"from_ayah":1,"to_ayah":4,"is_full_surah":true}]'::jsonb,
    'اجتاز',
    9.5, 9.0, 8.5, 9.0,
    'أداء ممتاز خلال المكالمة',
    '[{"timestamp_ms":null,"note_text":"انتبه لقلقلة الدال","category":"تجويد","surah_id":112,"ayah_number":3},{"timestamp_ms":null,"note_text":"استرسال جميل","category":"طلاقة"}]'::jsonb
  )::text
));

SELECT ok((pg_temp.val('rev_res')::jsonb->>'submission_id') IS NOT NULL, 'AC-2: revision live call returns submission_id');
SELECT ok((pg_temp.val('rev_res')::jsonb->>'evaluation_id') IS NOT NULL, 'AC-2: revision live call returns evaluation_id');

-- Idempotency: re-calling with same client_submission_id returns identical IDs.
SELECT is(
  (rpc_publish_live_evaluation(
    pg_temp.uid('live_rev_cid'),
    pg_temp.uid('student_a'),
    'revision',
    'full_surah',
    '{"portion_label_ar":"سورة الإخلاص"}'::jsonb,
    '[{"surah_id":112,"from_ayah":1,"to_ayah":4,"is_full_surah":true}]'::jsonb,
    'اجتاز',
    9.5, 9.0, 8.5, 9.0,
    'أداء ممتاز خلال المكالمة',
    '[]'::jsonb
  )->>'evaluation_id'),
  (pg_temp.val('rev_res')::jsonb->>'evaluation_id'),
  'AC-2: idempotent retry returns same evaluation_id'
);

-- 5. AC-2 Happy path: new_memorization live call with يُعاد outcome.
SELECT pg_temp.keep('mem_res', (
  SELECT rpc_publish_live_evaluation(
    pg_temp.uid('live_mem_cid'),
    pg_temp.uid('student_a'),
    'new_memorization',
    'surah_ayah',
    '{"portion_label_ar":"الفاتحة 1-7","surah_id":1,"from_ayah":1,"to_ayah":7}'::jsonb,
    '[{"surah_id":1,"from_ayah":1,"to_ayah":7,"is_full_surah":true}]'::jsonb,
    'يُعاد',
    6.5, 7.0, 6.0, 6.5,
    'يحتاج مراجعة الآية 6',
    '[{"timestamp_ms":null,"note_text":"تردد في اهدنا","category":"حفظ","surah_id":1,"ayah_number":6}]'::jsonb
  )::text
));

RESET ROLE;
SELECT is(
  (SELECT submission_mode || ':' || audio_status || ':' || status
   FROM recitation_submissions WHERE id = (pg_temp.val('rev_res')::jsonb->>'submission_id')::uuid),
  'live_call:none:evaluated',
  'AC-2: live_call submission stored with audio_status=none and status=evaluated'
);
SELECT ok(
  (SELECT audio_storage_path IS NULL AND audio_size_bytes IS NULL
          AND audio_duration_sec IS NULL AND audio_expires_at IS NULL
   FROM recitation_submissions WHERE id = (pg_temp.val('rev_res')::jsonb->>'submission_id')::uuid),
  'AC-2: live_call submission has all audio columns NULL'
);
SELECT is(
  (SELECT count(*)::int FROM evaluation_timestamp_notes
   WHERE evaluation_id = (pg_temp.val('rev_res')::jsonb->>'evaluation_id')::uuid
     AND timestamp_ms IS NULL),
  2,
  'AC-2: live_call notes stored with NULL timestamp_ms'
);
SELECT is(
  (SELECT type FROM notifications
   WHERE entity_id = (pg_temp.val('rev_res')::jsonb->>'evaluation_id')::uuid
   ORDER BY created_at ASC LIMIT 1),
  'evaluation_published',
  'AC-2: passed live_call enqueues evaluation_published notification'
);
SELECT is(
  (SELECT type FROM notifications
   WHERE entity_id = (pg_temp.val('mem_res')::jsonb->>'evaluation_id')::uuid
   ORDER BY created_at ASC LIMIT 1),
  'retake_requested',
  'AC-2: repeat live_call enqueues retake_requested notification'
);

-- 6. AC-3 Product Decision #5: reject voice feedback upload on live_call submission.
SELECT throws_ok(
  format('SELECT internal_prepare_feedback_upload(%L, %L, gen_random_uuid(), 4096, 15)',
    pg_temp.uid('teacher_a'),
    (pg_temp.val('rev_res')::jsonb->>'submission_id')::uuid),
  NULL, 'INVALID_STATE', 'AC-3: internal_prepare_feedback_upload rejects live_call'
);

-- 7. AC-4 Edit published live_call evaluation without available audio.
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher_a');

-- Reject feedback audio removal/attach on live_call edit.
SELECT throws_ok(
  format($q$
    SELECT rpc_edit_published_evaluation(
      %L, 1, 'اجتاز', 9.5, 9.5, 9.0, 9.5, 'تعديل', '[]'::jsonb, NULL, true
    )
  $q$, (pg_temp.val('rev_res')::jsonb->>'evaluation_id')::uuid),
  NULL, 'INVALID_FEEDBACK_AUDIO', 'AC-3: live_call edit rejects feedback audio flag'
);

-- Reject non-null timestamp_ms on live_call edit.
SELECT throws_ok(
  format($q$
    SELECT rpc_edit_published_evaluation(
      %L, 1, 'اجتاز', 9.5, 9.5, 9.0, 9.5, 'تعديل',
      '[{"timestamp_ms":500,"note_text":"خطأ","category":"عام"}]'::jsonb
    )
  $q$, (pg_temp.val('rev_res')::jsonb->>'evaluation_id')::uuid),
  NULL, 'INVALID_TIMESTAMP_NOTE', 'AC-4: live_call edit rejects non-null timestamp_ms'
);

-- Valid edit succeeds, bumps edit_version to 2, updates notes with NULL timestamp_ms.
SELECT is(
  (rpc_edit_published_evaluation(
    (pg_temp.val('rev_res')::jsonb->>'evaluation_id')::uuid,
    1,
    'اجتاز',
    10.0, 9.5, 9.5, 9.5,
    'ملاحظة محدثة بعد المكالمة',
    '[{"timestamp_ms":null,"note_text":"تحسن ملحوظ","category":"عام"}]'::jsonb
  )->>'edit_version')::int,
  2,
  'AC-4: rpc_edit_published_evaluation succeeds on live_call and bumps edit_version'
);

RESET ROLE;
SELECT is(
  (SELECT count(*)::int FROM evaluation_timestamp_notes
   WHERE evaluation_id = (pg_temp.val('rev_res')::jsonb->>'evaluation_id')::uuid
     AND timestamp_ms IS NULL AND note_text = 'تحسن ملحوظ'),
  1,
  'AC-4: edited live_call note persisted with NULL timestamp_ms'
);

-- 8. Student RLS: Student A can read their own published live_call submission & evaluation.
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('student_a');
SELECT is(
  (SELECT count(*)::int FROM recitation_submissions WHERE submission_mode = 'live_call'),
  2,
  'AC-2: student sees own live_call submissions via RLS'
);

-- Unrelated teacher cannot see Student A's live_call submissions.
SELECT pg_temp.login('teacher_b');
SELECT is(
  (SELECT count(*)::int FROM recitation_submissions WHERE submission_mode = 'live_call'),
  0,
  'AC-3: unrelated teacher sees 0 live_call submissions via RLS'
);

-- 9. AC-2 Quota isolation: >= max_submissions_per_day (3) live_call evaluations
-- must not block Student A from preparing an audio_recording upload.
SELECT pg_temp.login('teacher_a');
SELECT rpc_publish_live_evaluation(
  gen_random_uuid(),
  pg_temp.uid('student_a'),
  'revision',
  'full_surah',
  '{"portion_label_ar":"سورة الإخلاص"}'::jsonb,
  '[{"surah_id":112,"from_ayah":1,"to_ayah":4,"is_full_surah":true}]'::jsonb,
  'اجتاز',
  9.0, 9.0, 9.0, 9.0,
  NULL,
  '[]'::jsonb
);
RESET ROLE;
SELECT is(
  (internal_prepare_upload(
    pg_temp.uid('student_a'),
    gen_random_uuid(),
    2048,
    30,
    jsonb_build_object(
      'teacher_id', pg_temp.uid('teacher_a'),
      'link_id', pg_temp.uid('link_a'),
      'recitation_type', 'revision',
      'selection_mode', 'full_surah',
      'selection_meta', '{"portion_label_ar":"سورة الإخلاص"}'::jsonb,
      'segments', '[{"surah_id":112,"from_ayah":1,"to_ayah":4,"is_full_surah":true}]'::jsonb
    )
  )->>'already_finalized')::boolean,
  false,
  'AC-2: live_call evaluations do not consume student daily audio-upload quota'
);

-- 10. RF-1 Lifecycle safety: delete_cloud_account succeeds when user has live_call rows.
SELECT lives_ok(
  format('SELECT internal_lifecycle(%L, ''delete_cloud_account'', NULL)', pg_temp.uid('student_a')),
  'RF-1: delete_cloud_account succeeds with live_call submissions'
);
SELECT is(
  (SELECT count(*)::int FROM recitation_submissions
   WHERE student_id = pg_temp.uid('student_a')
     AND submission_mode = 'live_call'
     AND audio_status = 'none'),
  3,
  'RF-1: live_call rows preserve audio_status=none after account deletion'
);

SELECT * FROM finish();
ROLLBACK;
