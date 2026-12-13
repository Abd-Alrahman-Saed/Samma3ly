-- Client grants and row visibility are independent requirements.
REVOKE CREATE ON SCHEMA public FROM PUBLIC, anon, authenticated;
DO $$
DECLARE
  t text;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'profiles','invite_codes','invite_redeem_attempts','teacher_student_links',
    'surahs','mushaf_pages','juz_quarters','recitation_assignments',
    'recitation_assignment_segments','upload_intents','recitation_submissions',
    'recitation_submission_segments','recitation_evaluations','evaluation_timestamp_notes',
    'notifications','device_tokens','quota_config','ops_heartbeat'
  ] LOOP
    EXECUTE format('REVOKE ALL ON public.%I FROM PUBLIC, anon, authenticated', t);
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE public.%I FORCE ROW LEVEL SECURITY', t);
    IF t NOT IN ('invite_redeem_attempts','ops_heartbeat') THEN
      EXECUTE format('GRANT SELECT ON public.%I TO authenticated', t);
    END IF;
  END LOOP;
END $$;

GRANT UPDATE ON public.profiles, public.notifications TO authenticated;
GRANT INSERT, UPDATE, DELETE ON public.device_tokens TO authenticated;
GRANT INSERT (submission_id, teacher_id, student_id, status, recitation_outcome,
  memorization_score, tajweed_score, fluency_score, accuracy_score, general_notes),
  UPDATE (recitation_outcome, memorization_score, tajweed_score, fluency_score,
  accuracy_score, general_notes, updated_at)
  ON public.recitation_evaluations TO authenticated;
GRANT INSERT (evaluation_id, timestamp_ms, note_text, surah_id, ayah_number, category),
  UPDATE (timestamp_ms, note_text, surah_id, ayah_number, category, updated_at), DELETE
  ON public.evaluation_timestamp_notes TO authenticated;

CREATE OR REPLACE FUNCTION public.guard_profile() RETURNS trigger
LANGUAGE plpgsql SET search_path = public, pg_temp AS $$
BEGIN
  IF current_user NOT IN ('postgres','service_role') AND (
    NEW.id IS DISTINCT FROM OLD.id OR NEW.created_at IS DISTINCT FROM OLD.created_at
    OR NEW.is_operator IS DISTINCT FROM OLD.is_operator
    OR (OLD.is_minor AND (NEW.is_minor IS NOT TRUE OR NEW.guardian_consent_confirmed IS NOT TRUE
        OR NEW.guardian_consent_at IS DISTINCT FROM OLD.guardian_consent_at))
  ) THEN
    RAISE insufficient_privilege USING MESSAGE = 'PROFILE_FIELD_FORBIDDEN';
  END IF;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION public.guard_notification() RETURNS trigger
LANGUAGE plpgsql SET search_path = public, pg_temp AS $$
BEGIN
  IF current_user NOT IN ('postgres','service_role')
    AND (to_jsonb(NEW) - 'read_at') IS DISTINCT FROM (to_jsonb(OLD) - 'read_at') THEN
    RAISE insufficient_privilege USING MESSAGE = 'NOTIFICATION_FIELD_FORBIDDEN';
  END IF;
  RETURN NEW;
END $$;

REVOKE ALL ON FUNCTION public.guard_profile(), public.guard_notification() FROM PUBLIC, anon, authenticated;
CREATE OR REPLACE TRIGGER trg_profiles_guard BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.guard_profile();
CREATE OR REPLACE TRIGGER trg_notifications_guard BEFORE UPDATE ON public.notifications
  FOR EACH ROW EXECUTE FUNCTION public.guard_notification();

DROP POLICY IF EXISTS recitation_teacher_student_links_select ON public.teacher_student_links;
CREATE POLICY recitation_teacher_student_links_select ON public.teacher_student_links
  FOR SELECT TO authenticated
  USING (teacher_id = (SELECT auth.uid()) OR student_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS recitation_recitation_assignments_select ON public.recitation_assignments;
CREATE POLICY recitation_recitation_assignments_select ON public.recitation_assignments
  FOR SELECT TO authenticated
  USING (teacher_id = (SELECT auth.uid()) OR student_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS recitation_recitation_submissions_select ON public.recitation_submissions;
CREATE POLICY recitation_recitation_submissions_select ON public.recitation_submissions
  FOR SELECT TO authenticated
  USING (teacher_id = (SELECT auth.uid()) OR student_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS recitation_surahs_select ON public.surahs;
CREATE POLICY recitation_surahs_select ON public.surahs
  FOR SELECT TO authenticated
  USING (true);

DROP POLICY IF EXISTS recitation_mushaf_pages_select ON public.mushaf_pages;
CREATE POLICY recitation_mushaf_pages_select ON public.mushaf_pages
  FOR SELECT TO authenticated
  USING (true);

DROP POLICY IF EXISTS recitation_juz_quarters_select ON public.juz_quarters;
CREATE POLICY recitation_juz_quarters_select ON public.juz_quarters
  FOR SELECT TO authenticated
  USING (true);

DROP POLICY IF EXISTS recitation_quota_config_select ON public.quota_config;
CREATE POLICY recitation_quota_config_select ON public.quota_config
  FOR SELECT TO authenticated
  USING (true);

DROP POLICY IF EXISTS recitation_profiles_select ON public.profiles;
CREATE POLICY recitation_profiles_select ON public.profiles
  FOR SELECT TO authenticated
  USING (id = (SELECT auth.uid()) OR EXISTS (
    SELECT FROM public.teacher_student_links l WHERE l.status IN ('pending','active','ended')
      AND ((l.student_id = profiles.id AND l.teacher_id = (SELECT auth.uid()))
        OR (l.teacher_id = profiles.id AND l.student_id = (SELECT auth.uid())))));

DROP POLICY IF EXISTS recitation_profiles_update ON public.profiles;
CREATE POLICY recitation_profiles_update ON public.profiles
  FOR UPDATE TO authenticated
  USING (id = (SELECT auth.uid()))
  WITH CHECK (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS recitation_invite_codes_select ON public.invite_codes;
CREATE POLICY recitation_invite_codes_select ON public.invite_codes
  FOR SELECT TO authenticated
  USING (teacher_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS recitation_upload_intents_select ON public.upload_intents;
CREATE POLICY recitation_upload_intents_select ON public.upload_intents
  FOR SELECT TO authenticated
  USING (student_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS recitation_recitation_assignment_segments_select ON public.recitation_assignment_segments;
CREATE POLICY recitation_recitation_assignment_segments_select ON public.recitation_assignment_segments
  FOR SELECT TO authenticated
  USING (EXISTS (SELECT FROM public.recitation_assignments p WHERE p.id = assignment_id));

DROP POLICY IF EXISTS recitation_recitation_submission_segments_select ON public.recitation_submission_segments;
CREATE POLICY recitation_recitation_submission_segments_select ON public.recitation_submission_segments
  FOR SELECT TO authenticated
  USING (EXISTS (SELECT FROM public.recitation_submissions p WHERE p.id = submission_id));

DROP POLICY IF EXISTS recitation_recitation_evaluations_select ON public.recitation_evaluations;
CREATE POLICY recitation_recitation_evaluations_select ON public.recitation_evaluations
  FOR SELECT TO authenticated
  USING (teacher_id = (SELECT auth.uid()) OR (student_id = (SELECT auth.uid()) AND status = 'published'));

DROP POLICY IF EXISTS recitation_recitation_evaluations_insert ON public.recitation_evaluations;
CREATE POLICY recitation_recitation_evaluations_insert ON public.recitation_evaluations
  FOR INSERT TO authenticated
  WITH CHECK (teacher_id = (SELECT auth.uid()) AND status = 'draft' AND EXISTS (
    SELECT FROM public.recitation_submissions s
    JOIN public.teacher_student_links l ON l.id = s.link_id
    WHERE s.id = recitation_evaluations.submission_id
      AND s.teacher_id = recitation_evaluations.teacher_id
      AND s.student_id = recitation_evaluations.student_id
      AND s.status IN ('submitted','in_review') AND l.status = 'active'));

DROP POLICY IF EXISTS recitation_recitation_evaluations_update ON public.recitation_evaluations;
CREATE POLICY recitation_recitation_evaluations_update ON public.recitation_evaluations
  FOR UPDATE TO authenticated
  USING (teacher_id = (SELECT auth.uid()) AND status = 'draft' AND EXISTS (
    SELECT FROM public.recitation_submissions s
    JOIN public.teacher_student_links l ON l.id = s.link_id
    WHERE s.id = recitation_evaluations.submission_id
      AND s.teacher_id = recitation_evaluations.teacher_id
      AND s.student_id = recitation_evaluations.student_id
      AND s.status IN ('submitted','in_review') AND l.status = 'active'))
  WITH CHECK (teacher_id = (SELECT auth.uid()) AND status = 'draft' AND EXISTS (
    SELECT FROM public.recitation_submissions s
    JOIN public.teacher_student_links l ON l.id = s.link_id
    WHERE s.id = recitation_evaluations.submission_id
      AND s.teacher_id = recitation_evaluations.teacher_id
      AND s.student_id = recitation_evaluations.student_id
      AND s.status IN ('submitted','in_review') AND l.status = 'active'));

DROP POLICY IF EXISTS recitation_evaluation_timestamp_notes_select ON public.evaluation_timestamp_notes;
CREATE POLICY recitation_evaluation_timestamp_notes_select ON public.evaluation_timestamp_notes
  FOR SELECT TO authenticated
  USING (EXISTS (SELECT FROM public.recitation_evaluations e WHERE e.id = evaluation_id));

DROP POLICY IF EXISTS recitation_evaluation_timestamp_notes_draft ON public.evaluation_timestamp_notes;
CREATE POLICY recitation_evaluation_timestamp_notes_draft ON public.evaluation_timestamp_notes
  FOR ALL TO authenticated
  USING (EXISTS (
    SELECT FROM public.recitation_evaluations e
    JOIN public.recitation_submissions s ON s.id = e.submission_id
    JOIN public.teacher_student_links l ON l.id = s.link_id
    WHERE e.id = evaluation_timestamp_notes.evaluation_id AND e.teacher_id = (SELECT auth.uid())
      AND e.status = 'draft' AND s.status IN ('submitted','in_review') AND l.status = 'active'
      AND evaluation_timestamp_notes.timestamp_ms <= s.audio_duration_sec * 1000))
  WITH CHECK (EXISTS (
    SELECT FROM public.recitation_evaluations e
    JOIN public.recitation_submissions s ON s.id = e.submission_id
    JOIN public.teacher_student_links l ON l.id = s.link_id
    WHERE e.id = evaluation_timestamp_notes.evaluation_id AND e.teacher_id = (SELECT auth.uid())
      AND e.status = 'draft' AND s.status IN ('submitted','in_review') AND l.status = 'active'
      AND evaluation_timestamp_notes.timestamp_ms <= s.audio_duration_sec * 1000));

DROP POLICY IF EXISTS recitation_notifications_select ON public.notifications;
CREATE POLICY recitation_notifications_select ON public.notifications
  FOR SELECT TO authenticated
  USING (recipient_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS recitation_notifications_update ON public.notifications;
CREATE POLICY recitation_notifications_update ON public.notifications
  FOR UPDATE TO authenticated
  USING (recipient_id = (SELECT auth.uid()))
  WITH CHECK (recipient_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS recitation_device_tokens_all ON public.device_tokens;
CREATE POLICY recitation_device_tokens_all ON public.device_tokens
  FOR ALL TO authenticated
  USING (user_id = (SELECT auth.uid()))
  WITH CHECK (user_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS recitation_objects_select ON storage.objects;
CREATE POLICY recitation_objects_select ON storage.objects
  FOR SELECT TO authenticated
  USING (bucket_id = 'recitations' AND (storage.foldername(name))[1] = (SELECT auth.uid())::text
    AND EXISTS (
      SELECT FROM public.upload_intents i JOIN public.teacher_student_links l ON l.id = i.link_id
      WHERE i.student_id = (SELECT auth.uid()) AND i.storage_path = objects.name
        AND i.status = 'uploading' AND i.expires_at > now() AND l.status = 'active'));

DROP POLICY IF EXISTS recitation_objects_insert ON storage.objects;
CREATE POLICY recitation_objects_insert ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'recitations' AND (storage.foldername(name))[1] = (SELECT auth.uid())::text
    AND EXISTS (
      SELECT FROM public.upload_intents i JOIN public.teacher_student_links l ON l.id = i.link_id
      WHERE i.student_id = (SELECT auth.uid()) AND i.storage_path = objects.name
        AND i.status = 'uploading' AND i.expires_at > now() AND l.status = 'active'));

DROP POLICY IF EXISTS recitation_objects_update ON storage.objects;
CREATE POLICY recitation_objects_update ON storage.objects
  FOR UPDATE TO authenticated
  USING (bucket_id = 'recitations' AND (storage.foldername(name))[1] = (SELECT auth.uid())::text
    AND EXISTS (
      SELECT FROM public.upload_intents i JOIN public.teacher_student_links l ON l.id = i.link_id
      WHERE i.student_id = (SELECT auth.uid()) AND i.storage_path = objects.name
        AND i.status = 'uploading' AND i.expires_at > now() AND l.status = 'active'))
  WITH CHECK (bucket_id = 'recitations' AND (storage.foldername(name))[1] = (SELECT auth.uid())::text
    AND EXISTS (
      SELECT FROM public.upload_intents i JOIN public.teacher_student_links l ON l.id = i.link_id
      WHERE i.student_id = (SELECT auth.uid()) AND i.storage_path = objects.name
        AND i.status = 'uploading' AND i.expires_at > now() AND l.status = 'active'));

DO $$
BEGIN
  IF NOT EXISTS (SELECT FROM pg_publication_tables WHERE pubname = 'supabase_realtime'
                 AND schemaname = 'public' AND tablename = 'notifications') THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;
  END IF;
END $$;
