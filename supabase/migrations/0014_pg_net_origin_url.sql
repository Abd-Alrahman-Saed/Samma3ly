-- Normalize project_url from Vault to its scheme+host origin before appending
-- /functions/v1/... so trailing paths such as /rest/v1 never cause 404 PGRST125.

CREATE OR REPLACE FUNCTION private.normalize_supabase_origin(raw_url text) RETURNS text
LANGUAGE sql IMMUTABLE STRICT SET search_path = public, pg_temp AS $$
  SELECT CASE
    WHEN btrim(raw_url) ~* '^https?://'
      THEN regexp_replace(btrim(raw_url), '^(https?://[^/]+).*$', '\1')
    ELSE 'https://' || split_part(btrim(raw_url), '/', 1)
  END;
$$;

CREATE OR REPLACE FUNCTION private.dispatch_notification() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  endpoint text;
  credential text;
  pub_key text;
  origin_url text;
  req_headers jsonb;
BEGIN
  SELECT decrypted_secret INTO endpoint FROM vault.decrypted_secrets WHERE name = 'project_url';
  SELECT decrypted_secret INTO credential FROM vault.decrypted_secrets WHERE name = 'internal_dispatch_secret';
  SELECT decrypted_secret INTO pub_key FROM vault.decrypted_secrets WHERE name = 'anon_key';
  IF nullif(btrim(endpoint),'') IS NOT NULL AND nullif(btrim(credential),'') IS NOT NULL THEN
    origin_url := private.normalize_supabase_origin(endpoint);
    req_headers := jsonb_build_object('Content-Type','application/json','X-Internal-Secret',credential);
    IF nullif(btrim(pub_key),'') IS NOT NULL THEN
      req_headers := req_headers || jsonb_build_object('apikey', btrim(pub_key));
    END IF;
    PERFORM net.http_post(
      url := origin_url || '/functions/v1/dispatch-push',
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
  origin_url text;
  req_headers jsonb;
BEGIN
  SELECT decrypted_secret INTO endpoint FROM vault.decrypted_secrets WHERE name = 'project_url';
  SELECT decrypted_secret INTO secret FROM vault.decrypted_secrets WHERE name = 'cron_shared_secret';
  SELECT decrypted_secret INTO pub_key FROM vault.decrypted_secrets WHERE name = 'anon_key';
  IF nullif(btrim(endpoint), '') IS NOT NULL AND nullif(btrim(secret), '') IS NOT NULL THEN
    origin_url := private.normalize_supabase_origin(endpoint);
    req_headers := jsonb_build_object('Content-Type', 'application/json', 'X-Cron-Secret', secret);
    IF nullif(btrim(pub_key), '') IS NOT NULL THEN
      req_headers := req_headers || jsonb_build_object('apikey', btrim(pub_key));
    END IF;
    PERFORM net.http_post(
      url := origin_url || '/functions/v1/retention-sweep',
      headers := req_headers,
      body := '{}'::jsonb
    );
  END IF;
EXCEPTION WHEN OTHERS THEN
  RAISE WARNING 'Retention sweep enqueue failed (%)', SQLSTATE;
END $$;

REVOKE ALL ON FUNCTION
  private.normalize_supabase_origin(text),
  private.dispatch_notification(),
  private.invoke_retention_sweep()
  FROM PUBLIC, anon, authenticated, service_role;
