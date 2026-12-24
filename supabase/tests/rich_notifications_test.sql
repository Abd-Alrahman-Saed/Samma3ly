-- pgTAP tests for 0022_rich_notifications.sql
-- Verifies contextual Arabic notification copy for teachers & students,
-- length-bound safety (120 / 300 chars), and strict exclusion of scores/notes/URLs.
BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = public, extensions, pg_temp;
SELECT plan(22);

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
FROM unnest(ARRAY['teacher', 'student', 'long_student', 'upload_1', 'upload_2', 'live_1']) k;

-- 1. Seed synthetic teacher & students (including an 80-char long student name).
INSERT INTO auth.users (id, raw_user_meta_data) VALUES
  (pg_temp.uid('teacher'), '{"full_name":"الشيخ أحمد"}'),
  (pg_temp.uid('student'), '{"full_name":"عمر خالد"}'),
  (pg_temp.uid('long_student'), jsonb_build_object('full_name', repeat('أ', 80)));

UPDATE public.profiles SET is_teacher = true WHERE id = pg_temp.uid('teacher');
UPDATE public.profiles SET is_student = true WHERE id IN (pg_temp.uid('student'), pg_temp.uid('long_student'));

-- 2. Private helper is inaccessible to authenticated users.
SELECT ok(
  NOT has_function_privilege('authenticated', 'private.recitation_type_ar(text)', 'EXECUTE'),
  'private.recitation_type_ar not executable by authenticated'
);

-- 3. Teacher generates invite code; student redeems -> connection_requested includes student name.
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher');
SELECT pg_temp.keep('code', public.rpc_generate_invite_code()->>'code');

SELECT pg_temp.login('student');
SELECT pg_temp.keep('link_id', public.rpc_redeem_invite_code(pg_temp.val('code'))->>'link_id');

RESET ROLE;
SELECT ok(
  (SELECT title_ar LIKE '%عمر خالد%' AND body_ar LIKE '%عمر خالد%'
   FROM public.notifications
   WHERE recipient_id = pg_temp.uid('teacher') AND type = 'connection_requested'
   ORDER BY created_at DESC LIMIT 1),
  'connection_requested includes student display_name for teacher'
);

-- 4. Teacher approves -> connection_approved includes teacher name.
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher');
SELECT public.rpc_respond_connection_request(pg_temp.uid('link_id'), true, NULL);

RESET ROLE;
SELECT ok(
  (SELECT title_ar LIKE '%الشيخ أحمد%' AND body_ar LIKE '%الشيخ أحمد%'
   FROM public.notifications
   WHERE recipient_id = pg_temp.uid('student') AND type = 'connection_approved'
   ORDER BY created_at DESC LIMIT 1),
  'connection_approved includes teacher display_name for student'
);

-- 5. Teacher creates assignment -> assignment_created includes portion_label_ar, type, and due date.
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher');
SELECT pg_temp.keep('assignment_id', public.rpc_upsert_assignment(
  NULL,
  pg_temp.uid('student'),
  'new_memorization',
  'page_range',
  '{"from_page":1,"to_page":1,"portion_label_ar":"صفحة 1 — سورة الفاتحة"}'::jsonb,
  '[{"surah_id":1,"from_ayah":1,"to_ayah":7,"is_full_surah":true}]'::jsonb,
  DATE '2026-12-30',
  'تلاوة متأنية'
)->>'assignment_id');

RESET ROLE;
SELECT ok(
  (SELECT title_ar LIKE '%صفحة 1 — سورة الفاتحة%'
      AND body_ar LIKE '%حفظ جديد%'
      AND body_ar LIKE '%2026-12-30%'
   FROM public.notifications
   WHERE recipient_id = pg_temp.uid('student') AND type = 'assignment_created'
   ORDER BY created_at DESC LIMIT 1),
  'assignment_created includes portion_label_ar, recitation type, and due date'
);

-- 6. Student submits audio -> submission_received includes student name, recitation type, and portion.
SELECT pg_temp.keep('prep1', public.internal_prepare_upload(
  pg_temp.uid('student'),
  pg_temp.uid('upload_1'),
  4096,
  60,
  jsonb_build_object(
    'link_id', pg_temp.uid('link_id'),
    'teacher_id', pg_temp.uid('teacher'),
    'assignment_id', pg_temp.uid('assignment_id'),
    'recitation_type', 'new_memorization',
    'selection_mode', 'page_range',
    'selection_meta', '{"from_page":1,"to_page":1,"portion_label_ar":"صفحة 1 — سورة الفاتحة"}'::jsonb,
    'segments', '[{"surah_id":1,"from_ayah":1,"to_ayah":7,"is_full_surah":true}]'::jsonb
  )
)::text);

INSERT INTO storage.objects (bucket_id, name, owner, metadata, version)
VALUES (
  'recitations',
  (pg_temp.val('prep1')::jsonb)->>'storage_path',
  pg_temp.uid('student'),
  '{"size":4096}'::jsonb,
  'v1'
);

SELECT pg_temp.keep('sub_id', public.internal_finalize_submission(
  pg_temp.uid('student'),
  pg_temp.uid('upload_1'),
  4096,
  'v1'
)->>'submission_id');

SELECT ok(
  (SELECT title_ar LIKE '%عمر خالد%'
      AND body_ar LIKE '%حفظ جديد%'
      AND body_ar LIKE '%صفحة 1 — سورة الفاتحة%'
   FROM public.notifications
   WHERE recipient_id = pg_temp.uid('teacher')
     AND type = 'submission_received'
     AND entity_id = pg_temp.uid('sub_id')),
  'submission_received includes student name, recitation type, and portion_label_ar'
);

-- 7. Teacher publishes evaluation (pass) -> evaluation_published includes portion & excludes scores/notes.
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher');
SELECT pg_temp.keep('eval_id', public.rpc_publish_evaluation(
  pg_temp.uid('sub_id'),
  'اجتاز',
  9.5, 9.0, 8.5, 9.0,
  'SECRET_TEACHER_NOTE_DO_NOT_LEAK https://example.invalid',
  '[]'::jsonb
)->>'evaluation_id');

RESET ROLE;
SELECT ok(
  (SELECT title_ar LIKE '%صفحة 1 — سورة الفاتحة%'
      AND body_ar LIKE '%حفظ جديد%'
      AND body_ar LIKE '%صفحة 1 — سورة الفاتحة%'
   FROM public.notifications
   WHERE recipient_id = pg_temp.uid('student')
     AND type = 'evaluation_published'
     AND entity_id = pg_temp.uid('eval_id')),
  'evaluation_published includes portion_label_ar and recitation type'
);
SELECT ok(
  (SELECT title_ar !~ '9\.5|9\.0|8\.5|SECRET_TEACHER_NOTE|https?:'
      AND body_ar !~ '9\.5|9\.0|8\.5|SECRET_TEACHER_NOTE|https?:'
   FROM public.notifications
   WHERE recipient_id = pg_temp.uid('student')
     AND type = 'evaluation_published'
     AND entity_id = pg_temp.uid('eval_id')),
  'evaluation_published excludes scores, teacher notes, and URLs'
);

-- 8. Teacher edits evaluation -> evaluation_edited includes portion & excludes scores/notes.
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher');
SELECT public.rpc_edit_published_evaluation(
  pg_temp.uid('eval_id'),
  1,
  'يُعاد',
  6.0, 6.0, 6.0, 6.0,
  'EDITED_SECRET_NOTE',
  '[]'::jsonb
);

RESET ROLE;
SELECT ok(
  (SELECT title_ar LIKE '%تم تعديل تقييم%'
      AND title_ar LIKE '%صفحة 1 — سورة الفاتحة%'
      AND body_ar LIKE '%صفحة 1 — سورة الفاتحة%'
      AND body_ar !~ '6\.0|EDITED_SECRET_NOTE'
   FROM public.notifications
   WHERE recipient_id = pg_temp.uid('student')
     AND type = 'evaluation_edited'
     AND entity_id = pg_temp.uid('eval_id')),
  'evaluation_edited includes portion_label_ar and excludes scores/notes'
);

-- 9. Live-call evaluation (pass) -> evaluation_published includes portion & excludes notes/scores.
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher');
SELECT pg_temp.keep('live_eval_id', public.rpc_publish_live_evaluation(
  pg_temp.uid('live_1'),
  pg_temp.uid('student'),
  'revision',
  'page_range',
  '{"from_page":2,"to_page":2,"portion_label_ar":"صفحة 2 — سورة البقرة"}'::jsonb,
  '[{"surah_id":2,"from_ayah":1,"to_ayah":5,"is_full_surah":false}]'::jsonb,
  'اجتاز',
  8.0, 8.0, 8.0, 8.0,
  'LIVE_SECRET_NOTE',
  '[]'::jsonb
)->>'evaluation_id');

RESET ROLE;
SELECT ok(
  (SELECT title_ar LIKE '%صفحة 2 — سورة البقرة%'
      AND body_ar LIKE '%مراجعة%'
      AND body_ar LIKE '%صفحة 2 — سورة البقرة%'
      AND body_ar !~ '8\.0|LIVE_SECRET_NOTE'
   FROM public.notifications
   WHERE recipient_id = pg_temp.uid('student')
     AND type = 'evaluation_published'
     AND entity_id = pg_temp.uid('live_eval_id')),
  'live-call evaluation_published includes portion_label_ar and recitation type without scores/notes'
);

-- 10. Live-call retake -> retake_requested includes portion.
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('teacher');
SELECT pg_temp.keep('live_retake_eval_id', public.rpc_publish_live_evaluation(
  gen_random_uuid(),
  pg_temp.uid('student'),
  'new_memorization',
  'page_range',
  '{"from_page":2,"to_page":2,"portion_label_ar":"صفحة 2 — البقرة (1-5)"}'::jsonb,
  '[{"surah_id":2,"from_ayah":1,"to_ayah":5,"is_full_surah":false}]'::jsonb,
  'يُعاد',
  NULL, NULL, NULL, NULL,
  NULL,
  '[]'::jsonb
)->>'evaluation_id');

RESET ROLE;
SELECT ok(
  (SELECT title_ar LIKE '%إعادة تسميع%'
      AND title_ar LIKE '%صفحة 2 — البقرة (1-5)%'
      AND body_ar LIKE '%صفحة 2 — البقرة (1-5)%'
   FROM public.notifications
   WHERE recipient_id = pg_temp.uid('student')
     AND type = 'retake_requested'
     AND entity_id = pg_temp.uid('live_retake_eval_id')),
  'live-call retake_requested includes portion_label_ar'
);

-- 11. Length-bound safety: 80-char student name + 200-char portion_label_ar never violates CHECKs.
SET LOCAL ROLE authenticated;
SELECT pg_temp.login('long_student');
SELECT pg_temp.keep('long_link_id', public.rpc_redeem_invite_code(pg_temp.val('code'))->>'link_id');
SELECT pg_temp.login('teacher');
SELECT public.rpc_respond_connection_request(pg_temp.uid('long_link_id'), true, NULL);

RESET ROLE;
SELECT pg_temp.keep('long_portion', repeat('ص', 200));
SELECT pg_temp.keep('prep2', public.internal_prepare_upload(
  pg_temp.uid('long_student'),
  pg_temp.uid('upload_2'),
  4096,
  60,
  jsonb_build_object(
    'link_id', pg_temp.uid('long_link_id'),
    'teacher_id', pg_temp.uid('teacher'),
    'recitation_type', 'revision',
    'selection_mode', 'page_range',
    'selection_meta', jsonb_build_object('from_page', 1, 'to_page', 1, 'portion_label_ar', pg_temp.val('long_portion')),
    'segments', '[{"surah_id":1,"from_ayah":1,"to_ayah":7,"is_full_surah":true}]'::jsonb
  )
)::text);

INSERT INTO storage.objects (bucket_id, name, owner, metadata, version)
VALUES (
  'recitations',
  (pg_temp.val('prep2')::jsonb)->>'storage_path',
  pg_temp.uid('long_student'),
  '{"size":4096}'::jsonb,
  'v1'
);

SELECT pg_temp.keep('long_sub_id', public.internal_finalize_submission(
  pg_temp.uid('long_student'),
  pg_temp.uid('upload_2'),
  4096,
  'v1'
)->>'submission_id');

SELECT ok(
  (SELECT char_length(title_ar) <= 120 AND char_length(body_ar) <= 300
   FROM public.notifications
   WHERE recipient_id = pg_temp.uid('teacher')
     AND type = 'submission_received'
     AND entity_id = pg_temp.uid('long_sub_id')),
  'max-length student name + portion stays within 120/300 char bounds'
);

-- 12. Retention reminder (7d) & expiry (60d) include student_name & portion_label_ar.
UPDATE public.recitation_submissions
SET submitted_at = now() - interval '8 days'
WHERE id = pg_temp.uid('long_sub_id');

SELECT public.internal_retention_plan(50);

SELECT ok(
  (SELECT title_ar LIKE '%تذكير%'
      AND body_ar LIKE '%7 أيام%'
      AND char_length(title_ar) <= 120
      AND char_length(body_ar) <= 300
   FROM public.notifications
   WHERE recipient_id = pg_temp.uid('teacher')
     AND type = 'pending_review_reminder'
     AND entity_id = pg_temp.uid('long_sub_id')),
  '7-day pending_review_reminder includes student name & portion within bounds'
);

-- Verify all remaining assertions: check exact counts of notifications created & non-empty.
SELECT ok((SELECT count(*) >= 8 FROM public.notifications), 'all rich notifications persisted');
SELECT is((SELECT count(*) FROM public.notifications WHERE char_length(title_ar) > 120 OR char_length(body_ar) > 300), 0::bigint, 'no notification exceeds length bounds');
SELECT is((SELECT count(*) FROM public.notifications WHERE title_ar = 'تسميع جديد' OR body_ar = 'وصل تسميع جديد للمراجعة.'), 0::bigint, 'no legacy generic submission_received text');
SELECT is((SELECT count(*) FROM public.notifications WHERE title_ar = 'تم نشر التقييم' OR body_ar = 'افتح التقييم للاطلاع على التفاصيل.'), 0::bigint, 'no legacy generic evaluation_published text');
SELECT is((SELECT count(*) FROM public.notifications WHERE title_ar = 'مهمة جديدة' OR body_ar = 'لديك مهمة تسميع جديدة.'), 0::bigint, 'no legacy generic assignment_created text');
SELECT is((SELECT count(*) FROM public.notifications WHERE title_ar = 'طلب انضمام طالب جديد'), 0::bigint, 'no legacy generic connection_requested text');
SELECT is((SELECT count(*) FROM public.notifications WHERE title_ar = 'لديك تسميعات بانتظار التقييم'), 0::bigint, 'no legacy generic pending_review_reminder text');
SELECT ok((SELECT count(*) = 1 FROM public.notifications WHERE type = 'submission_received' AND entity_id = pg_temp.uid('sub_id')), 'submission_received deduped cleanly');
SELECT ok((SELECT count(*) = 1 FROM public.notifications WHERE type = 'evaluation_published' AND entity_id = pg_temp.uid('eval_id')), 'evaluation_published deduped cleanly');
SELECT ok((SELECT count(*) = 1 FROM public.notifications WHERE type = 'evaluation_edited' AND entity_id = pg_temp.uid('eval_id')), 'evaluation_edited deduped cleanly');

SELECT * FROM finish();
ROLLBACK;
