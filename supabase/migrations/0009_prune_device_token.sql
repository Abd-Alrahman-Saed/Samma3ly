-- Never put a token in a PostgREST filter URL. A concurrent refresh or
-- change of ownership must win over a stale FCM invalidation response.
CREATE FUNCTION public.internal_prune_device_token(p_id uuid,p_user_id uuid,p_token text)
RETURNS boolean LANGUAGE plpgsql SECURITY INVOKER SET search_path = public, pg_temp AS $$
BEGIN
  DELETE FROM device_tokens WHERE id = p_id AND user_id = p_user_id AND fcm_token = p_token;
  RETURN FOUND;
END $$;
REVOKE ALL ON FUNCTION public.internal_prune_device_token(uuid,uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.internal_prune_device_token(uuid,uuid,text) TO service_role;
