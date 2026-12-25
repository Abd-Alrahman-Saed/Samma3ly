-- 0024_app_update_broadcast.sql
-- Adds app release broadcast notifications:
--   1. Extends public.notifications.type CHECK constraint with 'app_update_available'
--      (preserving all 19 existing types).
--   2. Adds service_role-only public.internal_broadcast_app_update RPC to enqueue
--      idempotent per-user release notifications (dedupe_key = 'app_update:<version>:<user_id>')
--      which automatically trigger trg_notifications_dispatch_push for FCM delivery.

-- 1. Extend public.notifications.type CHECK constraint.
ALTER TABLE public.notifications
  DROP CONSTRAINT IF EXISTS notifications_type_check;

ALTER TABLE public.notifications
  ADD CONSTRAINT notifications_type_check CHECK (type IN (
    'connection_requested', 'connection_approved', 'connection_rejected', 'relationship_ended',
    'assignment_created', 'submission_received', 'evaluation_published', 'evaluation_edited',
    'retake_requested', 'pending_review_reminder', 'audio_expiry_warning', 'storage_quota_warning',
    'badge_earned',
    'memorization_reminder', 'revision_reminder', 'streak_warning',
    'teacher_evaluation_reminder', 'teacher_pending_reminder', 'teacher_achievement',
    'app_update_available'
  ));

-- 2. Service-role-only idempotent app update broadcast RPC.
CREATE OR REPLACE FUNCTION public.internal_broadcast_app_update(
  p_version  text,
  p_title_ar text DEFAULT NULL,
  p_body_ar  text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_clean_version text;
  v_title         text;
  v_body          text;
  v_enqueued      integer := 0;
BEGIN
  IF p_version IS NULL THEN
    RAISE EXCEPTION 'INVALID_REQUEST' USING ERRCODE = '22023';
  END IF;

  v_clean_version := regexp_replace(btrim(p_version), '^[vV]', '');
  IF v_clean_version !~ '^[0-9]+\.[0-9]+\.[0-9]+([-.+][0-9A-Za-z.-]+)?$'
     OR char_length(v_clean_version) > 32 THEN
    RAISE EXCEPTION 'INVALID_REQUEST' USING ERRCODE = '22023';
  END IF;

  v_title := left(
    coalesce(
      nullif(btrim(p_title_ar), ''),
      'تحديث جديد لسمَّعلي (v' || v_clean_version || ') متاح الآن!'
    ),
    120
  );

  v_body := left(
    coalesce(
      nullif(btrim(p_body_ar), ''),
      'حدّث التطبيق الآن للاستفادة من أحدث المميزات والتحسينات.'
    ),
    300
  );

  WITH inserted AS (
    INSERT INTO public.notifications (
      recipient_id,
      type,
      title_ar,
      body_ar,
      entity_type,
      entity_id,
      dedupe_key
    )
    SELECT
      p.id,
      'app_update_available',
      v_title,
      v_body,
      'system',
      NULL,
      'app_update:' || v_clean_version || ':' || p.id::text
    FROM public.profiles p
    ON CONFLICT (dedupe_key) DO NOTHING
    RETURNING id
  )
  SELECT count(*)::integer INTO v_enqueued FROM inserted;

  RETURN jsonb_build_object(
    'version', v_clean_version,
    'enqueued_count', v_enqueued
  );
END $$;

REVOKE ALL ON FUNCTION public.internal_broadcast_app_update(text, text, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.internal_broadcast_app_update(text, text, text) TO service_role;
