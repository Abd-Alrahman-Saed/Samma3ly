-- Service-only retention planning and completion helpers for retention-sweep.
-- Storage HTTP deletion runs outside PostgreSQL; pending deletions are queued
-- in private.audio_deletions and confirmed via internal_confirm_deletion.

CREATE FUNCTION public.internal_retention_plan(p_batch_limit integer DEFAULT 50)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  lim integer := LEAST(GREATEST(coalesce(p_batch_limit, 50), 1), 100);
  cfg quota_config;
  s recitation_submissions;
  evaluated_expired integer := 0;
  unevaluated_expired integer := 0;
  reminders_sent integer := 0;
  orphans_queued integer := 0;
  age_days double precision;
  pending_paths text[];
BEGIN
  SELECT * INTO cfg FROM quota_config WHERE id = 1;

  -- 1. Expire audio for evaluated submissions past retention (14d), preserving all text.
  FOR s IN
    SELECT * FROM recitation_submissions
    WHERE status = 'evaluated'
      AND audio_status = 'available'
      AND audio_expires_at <= now()
    ORDER BY audio_expires_at ASC
    LIMIT lim
    FOR UPDATE SKIP LOCKED
  LOOP
    UPDATE recitation_submissions
      SET audio_status = 'expired', updated_at = now()
      WHERE id = s.id;
    INSERT INTO private.audio_deletions(path) VALUES (s.audio_storage_path)
      ON CONFLICT (path) DO NOTHING;
    evaluated_expired := evaluated_expired + 1;
  END LOOP;

  -- 2. Expire unevaluated submissions past retention (60d), restore assignments, notify both parties.
  FOR s IN
    SELECT * FROM recitation_submissions
    WHERE status IN ('submitted', 'in_review')
      AND audio_status = 'available'
      AND audio_expires_at <= now()
    ORDER BY audio_expires_at ASC
    LIMIT lim
    FOR UPDATE SKIP LOCKED
  LOOP
    UPDATE recitation_submissions
      SET status = 'expired', audio_status = 'expired', updated_at = now()
      WHERE id = s.id;
    PERFORM private.restore_assignment(s);
    INSERT INTO private.audio_deletions(path) VALUES (s.audio_storage_path)
      ON CONFLICT (path) DO NOTHING;
    INSERT INTO notifications(recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key)
      VALUES
        (s.student_id, 'audio_expiry_warning', 'انتهت صلاحية التسجيل الصوتي',
         'انتهت صلاحية تسجيلك الصوتي لمرور المدة دون تقييم.', 'submission', s.id,
         'audio_expired:' || s.id || ':' || s.student_id),
        (s.teacher_id, 'audio_expiry_warning', 'انتهت صلاحية تسجيل صوتي',
         'انتهت صلاحية تسجيل طالب لمرور المدة دون تقييم.', 'submission', s.id,
         'audio_expired:' || s.id || ':' || s.teacher_id)
      ON CONFLICT (dedupe_key) DO NOTHING;
    unevaluated_expired := unevaluated_expired + 1;
  END LOOP;

  -- 3. Idempotent day 7, 14, and 45 reminders for pending unevaluated submissions.
  FOR s IN
    SELECT * FROM recitation_submissions
    WHERE status IN ('submitted', 'in_review')
      AND audio_status = 'available'
      AND audio_expires_at > now()
      AND (
        (reminder_stage < 45 AND submitted_at <= now() - interval '45 days')
        OR (reminder_stage < 14 AND submitted_at <= now() - interval '14 days')
        OR (reminder_stage < 7 AND submitted_at <= now() - interval '7 days')
      )
    ORDER BY submitted_at ASC
    LIMIT lim
    FOR UPDATE SKIP LOCKED
  LOOP
    age_days := extract(epoch FROM (now() - s.submitted_at)) / 86400.0;
    IF age_days >= 45 AND s.reminder_stage < 45 THEN
      UPDATE recitation_submissions SET reminder_stage = 45, updated_at = now() WHERE id = s.id;
      INSERT INTO notifications(recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key)
        VALUES
          (s.student_id, 'audio_expiry_warning', 'تنبيه: اقترب انتهاء صلاحية تسجيل صوتي',
           'سيتم حذف التسجيل الصوتي خلال 15 يوماً إذا لم يُقيّم.', 'submission', s.id,
           'expiry_warn_45:' || s.id || ':' || s.student_id),
          (s.teacher_id, 'audio_expiry_warning', 'تنبيه: اقترب انتهاء صلاحية تسجيل صوتي',
           'سيتم حذف تسجيل طالب خلال 15 يوماً إذا لم يُقيّم.', 'submission', s.id,
           'expiry_warn_45:' || s.id || ':' || s.teacher_id)
        ON CONFLICT (dedupe_key) DO NOTHING;
      reminders_sent := reminders_sent + 1;
    ELSIF age_days >= 14 AND s.reminder_stage < 14 THEN
      UPDATE recitation_submissions SET reminder_stage = 14, updated_at = now() WHERE id = s.id;
      INSERT INTO notifications(recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key)
        VALUES
          (s.teacher_id, 'pending_review_reminder', 'لديك تسميعات بانتظار التقييم',
           'مضى 14 يوماً على تسميع بانتظار المراجعة.', 'submission', s.id,
           'pending_rem_14:' || s.id)
        ON CONFLICT (dedupe_key) DO NOTHING;
      reminders_sent := reminders_sent + 1;
    ELSIF age_days >= 7 AND s.reminder_stage < 7 THEN
      UPDATE recitation_submissions SET reminder_stage = 7, updated_at = now() WHERE id = s.id;
      INSERT INTO notifications(recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key)
        VALUES
          (s.teacher_id, 'pending_review_reminder', 'لديك تسميعات بانتظار التقييم',
           'مضى 7 أيام على تسميع بانتظار المراجعة.', 'submission', s.id,
           'pending_rem_7:' || s.id)
        ON CONFLICT (dedupe_key) DO NOTHING;
      reminders_sent := reminders_sent + 1;
    END IF;
  END LOOP;

  -- 4. Expire 24h orphaned upload intents, failed intents, and aged unreferenced Storage objects.
  WITH expired_intents AS (
    SELECT client_submission_id, storage_path, status
    FROM upload_intents
    WHERE (status = 'uploading' AND expires_at <= now())
       OR (status = 'failed'
           AND EXISTS (
             SELECT 1 FROM storage.objects o
             WHERE o.bucket_id = 'recitations' AND o.name = upload_intents.storage_path
           )
           AND NOT EXISTS (
             SELECT 1 FROM private.audio_deletions d
             WHERE d.path = upload_intents.storage_path AND d.checked_at IS NULL
           ))
    ORDER BY created_at ASC
    LIMIT lim
    FOR UPDATE SKIP LOCKED
  ),
  marked AS (
    UPDATE upload_intents u
      SET status = 'expired'
      FROM expired_intents e
      WHERE u.client_submission_id = e.client_submission_id
        AND u.status = 'uploading'
      RETURNING u.storage_path
  ),
  queued_intents AS (
    INSERT INTO private.audio_deletions(path)
      SELECT DISTINCT storage_path FROM expired_intents
      WHERE EXISTS (
        SELECT 1 FROM storage.objects o
        WHERE o.bucket_id = 'recitations' AND o.name = expired_intents.storage_path
      )
    ON CONFLICT (path) DO NOTHING
    RETURNING path
  )
  SELECT count(*) INTO orphans_queued FROM queued_intents;

  WITH aged_orphans AS (
    SELECT o.name
    FROM storage.objects o
    WHERE o.bucket_id = 'recitations'
      AND o.created_at <= now() - make_interval(hours => cfg.orphan_retention_hours)
      AND NOT EXISTS (
        SELECT 1 FROM recitation_submissions rs
        WHERE rs.audio_storage_path = o.name AND rs.audio_status = 'available'
      )
      AND NOT EXISTS (
        SELECT 1 FROM upload_intents ui
        WHERE ui.storage_path = o.name AND ui.status = 'uploading' AND ui.expires_at > now()
      )
      AND NOT EXISTS (
        SELECT 1 FROM private.audio_deletions d
        WHERE d.path = o.name AND d.checked_at IS NULL
      )
    ORDER BY o.created_at ASC
    LIMIT lim
  ),
  queued_orphans AS (
    INSERT INTO private.audio_deletions(path)
      SELECT name FROM aged_orphans
    ON CONFLICT (path) DO NOTHING
    RETURNING path
  )
  SELECT orphans_queued + count(*) INTO orphans_queued FROM queued_orphans;

  -- 5. Return bounded batch of unconfirmed deletions (new + retries from previous runs).
  SELECT coalesce(array_agg(path ORDER BY queued_at ASC), ARRAY[]::text[])
    INTO pending_paths
    FROM (
      SELECT path, queued_at
      FROM private.audio_deletions
      WHERE checked_at IS NULL
      ORDER BY queued_at ASC
      LIMIT lim
    ) q;

  RETURN jsonb_build_object(
    'paths', to_jsonb(pending_paths),
    'evaluated_expired', evaluated_expired,
    'unevaluated_expired', unevaluated_expired,
    'reminders_sent', reminders_sent,
    'orphans_queued', orphans_queued
  );
END $$;

CREATE FUNCTION public.internal_retention_finish(p_summary jsonb)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  cfg quota_config;
  total bigint;
  warning_reached boolean;
  warnings_inserted integer := 0;
  day_key text := to_char(now() AT TIME ZONE 'UTC', 'YYYY-MM-DD');
BEGIN
  total := public.internal_recompute_storage_bytes();
  SELECT * INTO cfg FROM quota_config WHERE id = 1;
  warning_reached := (total * 100 >= cfg.storage_limit_bytes * cfg.warning_threshold_pct);

  IF warning_reached THEN
    INSERT INTO notifications(recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key)
      SELECT p.id, 'storage_quota_warning', 'تنبيه سعة التخزين السحابي (75%+)',
        'اقترب التخزين السحابي من الحد المسموح. راجع لوحة الحالة.',
        'system', NULL, 'storage_quota_warning:' || day_key || ':' || p.id
      FROM profiles p
      WHERE p.is_operator
      ON CONFLICT (dedupe_key) DO NOTHING;
    GET DIAGNOSTICS warnings_inserted = ROW_COUNT;
  END IF;

  UPDATE ops_heartbeat
    SET last_sweep_at = now(),
        last_sweep_summary = p_summary,
        last_warning_sent_at = CASE WHEN warnings_inserted > 0 THEN now() ELSE last_warning_sent_at END,
        updated_at = now()
    WHERE id = 1;

  RETURN jsonb_build_object(
    'total_storage_bytes', total,
    'warning_threshold_reached', warning_reached,
    'storage_warning_sent', warnings_inserted > 0
  );
END $$;

REVOKE ALL ON FUNCTION public.internal_retention_plan(integer), public.internal_retention_finish(jsonb)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.internal_retention_plan(integer), public.internal_retention_finish(jsonb)
  TO service_role;
