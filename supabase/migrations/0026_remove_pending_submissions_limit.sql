-- Remove the per-student pending recitations cap (QUOTA_PENDING / max_pending_submissions = 5):
--   - Students may now submit unlimited pending audio_recording recitations regardless of
--     how many submissions are currently in ('submitted', 'in_review').
--   - All other checks inside private.check_upload remain unchanged:
--     active link, audio size/duration, portion/assignment/parent validation,
--     storage circuit breaker (90%), daily cap (4/UTC day), and rolling 30-day cap (125/30d).
--   - public.quota_config.max_pending_submissions is intentionally retained as a
--     deprecated/unused column for backward compatibility with existing schemas and data.

COMMENT ON COLUMN public.quota_config.max_pending_submissions IS
  'Deprecated/unused since 0026_remove_pending_submissions_limit.sql. Retained for backward compatibility; no pending cap is enforced.';

CREATE OR REPLACE FUNCTION private.check_upload(i public.upload_intents) RETURNS integer
LANGUAGE plpgsql SET search_path = public, pg_temp AS $$
DECLARE
  m jsonb := i.metadata_json;
  a uuid := (m->>'assignment_id')::uuid;
  parent uuid := (m->>'parent_submission_id')::uuid;
  attempt integer := 1;
  q quota_config;
  used bigint;
  reserved bigint;
  outstanding integer;
  daily integer;
  monthly integer;
  expected jsonb;
  actual jsonb;
  required_type text;
  required_mode text;
BEGIN
  PERFORM 1 FROM teacher_student_links l
    JOIN profiles s ON s.id = l.student_id JOIN profiles t ON t.id = l.teacher_id
    WHERE l.id = i.link_id AND l.student_id = i.student_id AND l.teacher_id = i.teacher_id
      AND s.is_student AND t.is_teacher AND l.status = 'active' FOR SHARE OF l;
  IF NOT FOUND THEN RAISE EXCEPTION 'NO_ACTIVE_LINK'; END IF;
  SELECT * INTO STRICT q FROM quota_config WHERE id = 1;
  IF i.expected_size_bytes IS NULL OR i.expected_size_bytes NOT BETWEEN 1 AND least(q.max_audio_size_bytes,10485760)
    THEN RAISE EXCEPTION 'INVALID_SIZE'; END IF;
  IF i.duration_sec IS NULL OR i.duration_sec NOT BETWEEN 2 AND least(q.max_audio_duration_sec,900)
    THEN RAISE EXCEPTION 'INVALID_DURATION'; END IF;
  IF coalesce(m->>'recitation_type','') NOT IN ('new_memorization','revision')
    OR length(m->>'student_notes') > 500 THEN RAISE EXCEPTION 'INVALID_PORTION'; END IF;
  PERFORM private.validate_portion(m->>'selection_mode',m->'selection_meta',m->'segments');

  IF parent IS NOT NULL THEN
    SELECT s.attempt_number + 1, s.recitation_type, s.selection_mode
      INTO attempt, required_type, required_mode
      FROM recitation_submissions s JOIN recitation_evaluations e ON e.submission_id = s.id
      WHERE s.id = parent AND s.student_id = i.student_id AND s.teacher_id = i.teacher_id
        AND s.link_id = i.link_id AND s.assignment_id IS NOT DISTINCT FROM a
        AND s.status = 'evaluated' AND e.status = 'published' AND e.recitation_outcome = 'يُعاد'
      FOR UPDATE OF s;
    IF NOT FOUND OR EXISTS (SELECT FROM recitation_submissions WHERE parent_submission_id = parent
       AND status NOT IN ('withdrawn','cancelled','expired')) THEN RAISE EXCEPTION 'INVALID_PARENT'; END IF;
    SELECT jsonb_agg(jsonb_build_array(surah_id,from_ayah,to_ayah,is_full_surah) ORDER BY segment_order)
      INTO expected FROM recitation_submission_segments WHERE submission_id = parent;
  END IF;
  IF a IS NOT NULL THEN
    PERFORM 1 FROM recitation_assignments WHERE id = a AND link_id = i.link_id
      AND student_id = i.student_id AND teacher_id = i.teacher_id
      AND status = CASE WHEN parent IS NULL THEN 'assigned' ELSE 'needs_repeat' END FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'INVALID_ASSIGNMENT'; END IF;
    IF parent IS NULL THEN
      SELECT recitation_type, selection_mode INTO required_type, required_mode
        FROM recitation_assignments WHERE id = a;
      SELECT jsonb_agg(jsonb_build_array(surah_id,from_ayah,to_ayah,is_full_surah) ORDER BY segment_order)
        INTO expected FROM recitation_assignment_segments WHERE assignment_id = a;
    END IF;
  END IF;
  IF parent IS NOT NULL OR a IS NOT NULL THEN
    SELECT jsonb_agg(jsonb_build_array(v->'surah_id',v->'from_ayah',v->'to_ayah',
      coalesce(v->'is_full_surah','false'::jsonb)) ORDER BY n)
      INTO actual FROM jsonb_array_elements(m->'segments') WITH ORDINALITY AS items(v,n);
    IF expected IS DISTINCT FROM actual OR required_type IS DISTINCT FROM m->>'recitation_type'
      OR required_mode IS DISTINCT FROM m->>'selection_mode' THEN RAISE EXCEPTION 'INVALID_PORTION'; END IF;
  END IF;

  SELECT cached_storage_bytes INTO STRICT used FROM ops_heartbeat WHERE id = 1 FOR UPDATE;
  SELECT count(*) FILTER (WHERE u.student_id = i.student_id),
    coalesce(sum(greatest(10485760 - coalesce((o.metadata->>'size')::bigint,0),0)),0)
    INTO outstanding, reserved FROM upload_intents u LEFT JOIN storage.objects o
      ON o.bucket_id = 'recitations' AND o.name = u.storage_path
    WHERE u.status = 'uploading' AND u.expires_at > now()
      AND u.client_submission_id <> i.client_submission_id;
  SELECT greatest(used,coalesce(sum((metadata->>'size')::bigint),0)) INTO used
    FROM storage.objects WHERE bucket_id = 'recitations';
  IF NOT EXISTS (SELECT FROM storage.objects WHERE bucket_id = 'recitations' AND name = i.storage_path)
    THEN reserved := reserved + 10485760; END IF;
  IF used * 100 >= q.storage_limit_bytes * q.circuit_breaker_pct
    OR (used + reserved) * 100 > q.storage_limit_bytes * q.circuit_breaker_pct
    THEN RAISE EXCEPTION 'STORAGE_CIRCUIT_BREAKER'; END IF;
  SELECT count(*) FILTER (WHERE submitted_at >= date_trunc('day',now(),'UTC')),
    count(*) FILTER (WHERE submitted_at >= now() - interval '30 days')
    INTO daily, monthly FROM recitation_submissions
    WHERE student_id = i.student_id
      AND submission_mode = 'audio_recording'
      AND status NOT IN ('withdrawn','cancelled');
  IF daily + outstanding >= q.max_submissions_per_day THEN RAISE EXCEPTION 'QUOTA_DAILY'; END IF;
  IF monthly + outstanding >= q.max_submissions_per_30d THEN RAISE EXCEPTION 'QUOTA_MONTHLY'; END IF;
  RETURN attempt;
END $$;
