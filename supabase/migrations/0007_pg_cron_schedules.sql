-- Schedule daily retention-sweep fallback and weekly log/metadata pruning.
-- Guarded so local resets succeed cleanly even when Vault secrets are absent.
DO $$
BEGIN
  CREATE EXTENSION IF NOT EXISTS pg_cron;
EXCEPTION WHEN OTHERS THEN
  RAISE NOTICE 'pg_cron extension not installed in this environment (%)', SQLSTATE;
END $$;

CREATE FUNCTION private.invoke_retention_sweep() RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  endpoint text;
  secret text;
BEGIN
  SELECT decrypted_secret INTO endpoint FROM vault.decrypted_secrets WHERE name = 'project_url';
  SELECT decrypted_secret INTO secret FROM vault.decrypted_secrets WHERE name = 'cron_shared_secret';
  IF nullif(endpoint, '') IS NOT NULL AND nullif(secret, '') IS NOT NULL THEN
    PERFORM net.http_post(
      url := rtrim(endpoint, '/') || '/functions/v1/retention-sweep',
      headers := jsonb_build_object('Content-Type', 'application/json', 'X-Cron-Secret', secret),
      body := '{}'::jsonb
    );
  END IF;
EXCEPTION WHEN OTHERS THEN
  RAISE WARNING 'Retention sweep enqueue failed (%)', SQLSTATE;
END $$;

CREATE FUNCTION private.prune_ops_logs() RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
  IF to_regclass('cron.job_run_details') IS NOT NULL THEN
    EXECUTE 'DELETE FROM cron.job_run_details WHERE end_time < now() - interval ''7 days''';
  END IF;
  DELETE FROM public.upload_intents u
    WHERE u.status <> 'uploading'
      AND u.created_at < now() - interval '7 days'
      AND NOT EXISTS (
        SELECT 1 FROM storage.objects o
        WHERE o.bucket_id = 'recitations' AND o.name = u.storage_path
      );
  DELETE FROM public.invite_redeem_attempts
    WHERE attempted_at < now() - interval '7 days';
END $$;

REVOKE ALL ON FUNCTION private.invoke_retention_sweep(), private.prune_ops_logs()
  FROM PUBLIC, anon, authenticated, service_role;

DO $$
DECLARE
  existing_id bigint;
BEGIN
  IF to_regnamespace('cron') IS NOT NULL THEN
    SELECT jobid INTO existing_id FROM cron.job WHERE jobname = 'samma3ly-daily-retention-sweep';
    IF existing_id IS NOT NULL THEN
      PERFORM cron.unschedule(existing_id);
    END IF;
    PERFORM cron.schedule(
      'samma3ly-daily-retention-sweep',
      '0 3 * * *',
      'SELECT private.invoke_retention_sweep();'
    );

    SELECT jobid INTO existing_id FROM cron.job WHERE jobname = 'samma3ly-weekly-ops-prune';
    IF existing_id IS NOT NULL THEN
      PERFORM cron.unschedule(existing_id);
    END IF;
    PERFORM cron.schedule(
      'samma3ly-weekly-ops-prune',
      '30 4 * * 0',
      'SELECT private.prune_ops_logs();'
    );
  END IF;
END $$;
