-- Include the Supabase gateway `apikey` header (from Vault secret `anon_key`)
-- on pg_net calls to Edge Functions (`dispatch-push`, `retention-sweep`) so
-- Supabase Cloud Kong accepts internal trigger/cron dispatches instead of 401.

CREATE OR REPLACE FUNCTION private.dispatch_notification() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  endpoint text;
  credential text;
  pub_key text;
  req_headers jsonb;
BEGIN
  SELECT decrypted_secret INTO endpoint FROM vault.decrypted_secrets WHERE name = 'project_url';
  SELECT decrypted_secret INTO credential FROM vault.decrypted_secrets WHERE name = 'internal_dispatch_secret';
  SELECT decrypted_secret INTO pub_key FROM vault.decrypted_secrets WHERE name = 'anon_key';
  IF nullif(endpoint,'') IS NOT NULL AND nullif(credential,'') IS NOT NULL THEN
    req_headers := jsonb_build_object('Content-Type','application/json','X-Internal-Secret',credential);
    IF nullif(pub_key,'') IS NOT NULL THEN
      req_headers := req_headers || jsonb_build_object('apikey', pub_key);
    END IF;
    PERFORM net.http_post(
      url := rtrim(endpoint,'/') || '/functions/v1/dispatch-push',
      headers := req_headers,
      body := jsonb_build_object('notification_id',NEW.id)
    );
  END IF;
  RETURN NEW;
EXCEPTION WHEN OTHERS THEN
  RAISE WARNING 'Notification enqueue failed (%)', SQLSTATE;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION private.invoke_retention_sweep() RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  endpoint text;
  secret text;
  pub_key text;
  req_headers jsonb;
BEGIN
  SELECT decrypted_secret INTO endpoint FROM vault.decrypted_secrets WHERE name = 'project_url';
  SELECT decrypted_secret INTO secret FROM vault.decrypted_secrets WHERE name = 'cron_shared_secret';
  SELECT decrypted_secret INTO pub_key FROM vault.decrypted_secrets WHERE name = 'anon_key';
  IF nullif(endpoint, '') IS NOT NULL AND nullif(secret, '') IS NOT NULL THEN
    req_headers := jsonb_build_object('Content-Type', 'application/json', 'X-Cron-Secret', secret);
    IF nullif(pub_key, '') IS NOT NULL THEN
      req_headers := req_headers || jsonb_build_object('apikey', pub_key);
    END IF;
    PERFORM net.http_post(
      url := rtrim(endpoint, '/') || '/functions/v1/retention-sweep',
      headers := req_headers,
      body := '{}'::jsonb
    );
  END IF;
EXCEPTION WHEN OTHERS THEN
  RAISE WARNING 'Retention sweep enqueue failed (%)', SQLSTATE;
END $$;

REVOKE ALL ON FUNCTION private.dispatch_notification(), private.invoke_retention_sweep()
  FROM PUBLIC, anon, authenticated, service_role;
