-- Storage HTTP cannot participate in a PostgreSQL transaction. Commit the
-- revocation and deletion request together. Retention retries interrupted work.
CREATE TABLE private.audio_deletions (
  path text PRIMARY KEY,
  queued_at timestamptz NOT NULL DEFAULT now(),
  checked_at timestamptz
);
CREATE TABLE private.closing_accounts (
  id uuid PRIMARY KEY REFERENCES public.profiles ON DELETE CASCADE
);
REVOKE ALL ON private.audio_deletions, private.closing_accounts FROM PUBLIC, anon, authenticated;

-- Serialize with signed PUT/TUS completion, including a capability issued
-- before withdrawal, quarantine or account deletion.
CREATE FUNCTION private.fence_audio_path() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  target text;
BEGIN
  IF TG_TABLE_SCHEMA = 'storage' THEN target := NEW.name;
  ELSIF TG_TABLE_SCHEMA = 'private' THEN target := NEW.path;
  ELSE target := NEW.storage_path;
  END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended(target, 11));
  IF TG_TABLE_SCHEMA <> 'private' AND EXISTS
    (SELECT FROM private.audio_deletions WHERE path = target) THEN
    RAISE EXCEPTION 'INTENT_CONFLICT';
  END IF;
  IF TG_TABLE_SCHEMA = 'public' AND EXISTS
    (SELECT FROM storage.objects WHERE bucket_id = 'recitations' AND name = target) THEN
    RAISE EXCEPTION 'INTENT_CONFLICT';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER fence_deletion BEFORE INSERT ON private.audio_deletions
  FOR EACH ROW EXECUTE FUNCTION private.fence_audio_path();
CREATE TRIGGER fence_new_intent BEFORE INSERT ON public.upload_intents
  FOR EACH ROW EXECUTE FUNCTION private.fence_audio_path();
CREATE TRIGGER fence_deleted_audio BEFORE INSERT OR UPDATE OF name,bucket_id ON storage.objects
  FOR EACH ROW WHEN (NEW.bucket_id = 'recitations') EXECUTE FUNCTION private.fence_audio_path();

CREATE FUNCTION private.guard_closing_account() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
  PERFORM 1 FROM profiles WHERE id IN (NEW.student_id, NEW.teacher_id) ORDER BY id FOR SHARE;
  IF EXISTS (SELECT FROM private.closing_accounts WHERE id IN (NEW.student_id, NEW.teacher_id))
    THEN RAISE EXCEPTION 'ACCESS_DENIED'; END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER guard_closing_account BEFORE INSERT OR UPDATE OF status ON public.teacher_student_links
  FOR EACH ROW WHEN (NEW.status IN ('active','pending')) EXECUTE FUNCTION private.guard_closing_account();

CREATE FUNCTION private.restore_assignment(s public.recitation_submissions) RETURNS void
LANGUAGE sql SET search_path = public, pg_temp AS $$
  UPDATE recitation_assignments SET updated_at = now(),
    status = CASE WHEN s.parent_submission_id IS NULL THEN 'assigned' ELSE 'needs_repeat' END
  WHERE id = s.assignment_id AND link_id = s.link_id AND status = 'submitted'
    AND EXISTS (SELECT FROM teacher_student_links WHERE id = s.link_id AND status = 'active')
    AND NOT EXISTS (SELECT FROM recitation_submissions newer WHERE newer.assignment_id = s.assignment_id
      AND newer.id <> s.id AND newer.status IN ('submitted','in_review','evaluated')
      AND newer.submitted_at >= s.submitted_at AND newer.id IS DISTINCT FROM s.parent_submission_id);
$$;

CREATE FUNCTION public.internal_lifecycle(p_actor uuid, p_action text, p_target uuid)
RETURNS text[] LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  s recitation_submissions;
  closing boolean := p_action = 'delete_cloud_account';
  paths text[];
BEGIN
  IF p_actor IS NULL THEN RAISE EXCEPTION 'ACCESS_DENIED'; END IF;
  IF p_action = 'withdraw_submission' THEN
    PERFORM 1 FROM teacher_student_links l JOIN recitation_submissions r ON r.link_id = l.id
      WHERE r.id = p_target AND r.student_id = p_actor FOR SHARE OF l;
    SELECT * INTO s FROM recitation_submissions WHERE id = p_target AND student_id = p_actor FOR UPDATE;
    IF NOT FOUND OR (s.status <> 'submitted' AND NOT (s.status = 'withdrawn' AND EXISTS
        (SELECT FROM private.audio_deletions WHERE path = s.audio_storage_path AND checked_at IS NULL)))
      THEN RAISE EXCEPTION 'ALREADY_IN_REVIEW'; END IF;
    IF s.status = 'submitted' THEN
      UPDATE recitation_submissions SET status = 'withdrawn', audio_status = 'deleted', updated_at = now()
        WHERE id = s.id;
      PERFORM private.restore_assignment(s);
    END IF;
    paths := ARRAY[s.audio_storage_path];
  ELSIF closing OR p_action = 'terminate_link' THEN
    IF closing THEN
      PERFORM 1 FROM profiles WHERE id = p_actor FOR UPDATE;
      IF NOT FOUND THEN RAISE EXCEPTION 'ACCESS_DENIED'; END IF;
      INSERT INTO private.closing_accounts VALUES (p_actor) ON CONFLICT DO NOTHING;
      DELETE FROM device_tokens WHERE user_id = p_actor;
    END IF;
    PERFORM 1 FROM teacher_student_links WHERE p_actor IN (student_id,teacher_id)
      AND (closing OR (id = p_target AND (status = 'active' OR (status = 'ended' AND ended_by = p_actor))))
      ORDER BY id FOR UPDATE;
    IF NOT closing AND NOT FOUND THEN RAISE EXCEPTION 'ACCESS_DENIED'; END IF;

    WITH ended AS (
      UPDATE teacher_student_links SET status = 'ended', ended_at = now(), ended_by = p_actor
        WHERE status = 'active' AND p_actor IN (student_id,teacher_id) AND (closing OR id = p_target)
        RETURNING *
    )
    INSERT INTO notifications(recipient_id,type,title_ar,body_ar,entity_type,entity_id,dedupe_key)
      SELECT CASE WHEN student_id = p_actor THEN teacher_id ELSE student_id END,
        'relationship_ended','انتهاء الارتباط','انتهى ارتباط التسميع.','link',id,'ended:' || id FROM ended;
    UPDATE recitation_assignments SET status = 'cancelled', updated_at = now()
      WHERE p_actor IN (student_id,teacher_id) AND (closing OR link_id = p_target)
        AND status IN ('assigned','submitted','needs_repeat');
    UPDATE recitation_submissions SET audio_status = 'deleted', updated_at = now(),
      status = CASE WHEN status IN ('submitted','in_review') THEN 'cancelled' ELSE status END
      WHERE p_actor IN (student_id,teacher_id) AND (closing OR link_id = p_target)
        AND (closing OR status IN ('submitted','in_review'));
    UPDATE upload_intents SET status = 'failed'
      WHERE p_actor IN (student_id,teacher_id) AND (closing OR link_id = p_target) AND status = 'uploading';
    paths := ARRAY(
      SELECT audio_storage_path FROM recitation_submissions WHERE p_actor IN (student_id,teacher_id)
        AND (closing OR (link_id = p_target AND status = 'cancelled'))
      UNION SELECT storage_path FROM upload_intents WHERE p_actor IN (student_id,teacher_id)
        AND (closing OR (link_id = p_target AND status <> 'completed'))
      UNION SELECT name FROM storage.objects WHERE closing AND bucket_id = 'recitations'
        AND split_part(name,'/',1) = p_actor::text
    );
  ELSE RAISE EXCEPTION 'INVALID_REQUEST';
  END IF;
  INSERT INTO private.audio_deletions(path) SELECT DISTINCT unnest(paths) ORDER BY 1
    ON CONFLICT (path) DO NOTHING;
  RETURN paths;
END $$;

CREATE FUNCTION public.internal_confirm_deletion(p_paths text[]) RETURNS integer
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE n integer;
BEGIN
  UPDATE private.audio_deletions d SET checked_at = clock_timestamp()
    WHERE path = ANY(p_paths) AND NOT EXISTS
      (SELECT FROM storage.objects WHERE bucket_id = 'recitations' AND name = d.path);
  GET DIAGNOSTICS n = ROW_COUNT;
  PERFORM public.internal_recompute_storage_bytes();
  RETURN n;
END $$;

REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA private FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.internal_lifecycle(uuid,text,uuid), public.internal_confirm_deletion(text[])
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.internal_lifecycle(uuid,text,uuid), public.internal_confirm_deletion(text[])
  TO service_role;
