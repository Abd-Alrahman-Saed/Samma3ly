CREATE TABLE public.notifications (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  recipient_id  uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  type          text NOT NULL CHECK (type IN (
    'connection_requested', 'connection_approved', 'connection_rejected', 'relationship_ended',
    'assignment_created', 'submission_received', 'evaluation_published', 'evaluation_edited',
    'retake_requested', 'pending_review_reminder', 'audio_expiry_warning', 'storage_quota_warning'
  )),
  title_ar      text NOT NULL CHECK (char_length(title_ar) BETWEEN 1 AND 120),
  body_ar       text NOT NULL CHECK (char_length(body_ar) BETWEEN 1 AND 300),
  entity_type   text NULL CHECK (entity_type IS NULL OR entity_type IN ('link', 'assignment', 'submission', 'evaluation', 'system')),
  entity_id     uuid NULL,
  dedupe_key    text NULL UNIQUE,
  read_at       timestamptz NULL,
  created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_notifications_recipient ON public.notifications (recipient_id, created_at DESC);
CREATE INDEX idx_notifications_unread    ON public.notifications (recipient_id) WHERE read_at IS NULL;

CREATE TABLE public.device_tokens (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  fcm_token    text NOT NULL UNIQUE CHECK (char_length(fcm_token) BETWEEN 20 AND 512),
  platform     text NOT NULL DEFAULT 'android' CHECK (platform IN ('android')),
  updated_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_device_tokens_user ON public.device_tokens (user_id);

CREATE TABLE public.quota_config (
  id                         smallint PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  max_submissions_per_day    smallint NOT NULL DEFAULT 3,
  max_submissions_per_30d    smallint NOT NULL DEFAULT 25,
  max_pending_submissions    smallint NOT NULL DEFAULT 5,
  max_audio_size_bytes       integer NOT NULL DEFAULT 10485760,
  max_audio_duration_sec     integer NOT NULL DEFAULT 900,
  evaluated_retention_days   smallint NOT NULL DEFAULT 14,
  unevaluated_retention_days smallint NOT NULL DEFAULT 60,
  orphan_retention_hours     smallint NOT NULL DEFAULT 24,
  storage_limit_bytes        bigint NOT NULL DEFAULT 1000000000,
  warning_threshold_pct      smallint NOT NULL DEFAULT 75,
  circuit_breaker_pct        smallint NOT NULL DEFAULT 90,
  updated_at                 timestamptz NOT NULL DEFAULT now()
);
INSERT INTO public.quota_config (id) VALUES (1) ON CONFLICT DO NOTHING;

CREATE TABLE public.ops_heartbeat (
  id                    smallint PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  cached_storage_bytes  bigint NOT NULL DEFAULT 0,
  last_sweep_at         timestamptz NULL,
  last_sweep_summary    jsonb NULL,
  last_warning_sent_at  timestamptz NULL,
  updated_at            timestamptz NOT NULL DEFAULT now()
);
INSERT INTO public.ops_heartbeat (id) VALUES (1) ON CONFLICT DO NOTHING;

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('recitations', 'recitations', false, 10485760, ARRAY['audio/mp4', 'audio/x-m4a', 'audio/m4a'])
ON CONFLICT (id) DO NOTHING;

CREATE FUNCTION public.on_auth_user_created()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
  INSERT INTO public.profiles (id, display_name)
  VALUES (NEW.id, left(coalesce(
    nullif(trim(NEW.raw_user_meta_data->>'full_name'), ''),
    nullif(trim(NEW.raw_user_meta_data->>'name'), ''),
    'مستخدم سمعلي'), 80));
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.on_auth_user_created() FROM PUBLIC, anon, authenticated;
CREATE TRIGGER on_auth_user_created AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.on_auth_user_created();
