-- Part 5: Streak Milestone Badges, Teacher-Awarded Badges & Student Profile Summary
-- Adds:
--   1. public.notifications CHECK extensions ('badge_earned', 'badge')
--   2. public.badge_definitions (Forced RLS, 12 seeded badges: 6 streak + 6 teacher_award)
--   3. public.student_badges (Forced RLS, partial unique index for permanent streak milestones)
--   4. private.sync_streak_badges(p_link_id, p_student_id, p_teacher_id) wired into
--      public.internal_finalize_submission and public.rpc_publish_live_evaluation
--   5. public.rpc_award_student_badge(p_student_id, p_badge_code, p_note_ar)
--   6. public.rpc_get_student_profile_summary(p_student_id)
--   7. Updated public.rpc_get_teacher_leaderboard with badge_count per student row

-- 1. Extend notifications CHECK constraints for badge_earned notifications.
ALTER TABLE public.notifications
  DROP CONSTRAINT IF EXISTS notifications_type_check;

ALTER TABLE public.notifications
  ADD CONSTRAINT notifications_type_check CHECK (type IN (
    'connection_requested', 'connection_approved', 'connection_rejected', 'relationship_ended',
    'assignment_created', 'submission_received', 'evaluation_published', 'evaluation_edited',
    'retake_requested', 'pending_review_reminder', 'audio_expiry_warning', 'storage_quota_warning',
    'badge_earned'
  ));

ALTER TABLE public.notifications
  DROP CONSTRAINT IF EXISTS notifications_entity_type_check;

ALTER TABLE public.notifications
  ADD CONSTRAINT notifications_entity_type_check CHECK (
    entity_type IS NULL
    OR entity_type IN ('link', 'assignment', 'submission', 'evaluation', 'system', 'badge')
  );

-- 2. Badge definitions catalog (read-only for authenticated clients).
CREATE TABLE public.badge_definitions (
  code             text PRIMARY KEY,
  kind             text NOT NULL CHECK (kind IN ('streak', 'teacher_award')),
  title_ar         text NOT NULL CHECK (char_length(title_ar) BETWEEN 1 AND 80),
  description_ar   text NOT NULL CHECK (char_length(description_ar) BETWEEN 1 AND 200),
  icon_key         text NOT NULL CHECK (char_length(icon_key) BETWEEN 1 AND 40),
  streak_threshold smallint NULL,
  sort_order       smallint NOT NULL DEFAULT 0,
  CONSTRAINT chk_badge_definitions_streak_threshold CHECK (
    (kind = 'streak' AND streak_threshold IS NOT NULL AND streak_threshold > 0)
    OR (kind = 'teacher_award' AND streak_threshold IS NULL)
  )
);

REVOKE ALL ON public.badge_definitions FROM PUBLIC, anon, authenticated;
ALTER TABLE public.badge_definitions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.badge_definitions FORCE ROW LEVEL SECURITY;
GRANT SELECT ON public.badge_definitions TO authenticated;
GRANT ALL ON public.badge_definitions TO service_role;

CREATE POLICY recitation_badge_definitions_select ON public.badge_definitions
  FOR SELECT TO authenticated
  USING (true);

INSERT INTO public.badge_definitions
  (code, kind, title_ar, description_ar, icon_key, streak_threshold, sort_order)
VALUES
  ('streak_3', 'streak', 'بداية موفقة', 'أتممت 3 أيام متتالية من التسميع والمواظبة.', 'flame_bronze', 3, 1),
  ('streak_7', 'streak', 'أسبوع من المواظبة', 'حافظت على وردك اليومي 7 أيام متتالية.', 'flame_silver', 7, 2),
  ('streak_14', 'streak', 'أسبوعان من الاستمرار', 'ثبات رائع لمدة 14 يوماً متتالياً.', 'flame_gold', 14, 3),
  ('streak_30', 'streak', 'شهر من الإتقان', 'مواظبة مستمرة لمدة 30 يوماً متتالياً.', 'crown_emerald', 30, 4),
  ('streak_60', 'streak', 'همّة عالية', 'إنجاز مميز بـ 60 يوماً متتالياً من التسميع.', 'crown_gold', 60, 5),
  ('streak_100', 'streak', 'قدوة في الثبات', '100 يوم متتالي من المداومة على كتاب الله.', 'diamond_star', 100, 6),
  ('award_tajweed_master', 'teacher_award', 'إتقان التجويد', 'وسام تقدير من معلمك على جودة التلاوة وأحكام التجويد.', 'mic_star', NULL, 11),
  ('award_star_of_week', 'teacher_award', 'نجم الأسبوع', 'تكريم خاص لتميزك الواضح في الحلقة هذا الأسبوع.', 'star_trophy', NULL, 12),
  ('award_best_revision', 'teacher_award', 'أفضل مراجعة', 'تقدير لإتقانك وثباتك في مراجعة المحفوظ.', 'book_sparkle', NULL, 13),
  ('award_memorization_excellence', 'teacher_award', 'حفظ متقن', 'تكريم لجودة الحفظ الجديد ودقة الأداء.', 'medal_gold', NULL, 14),
  ('award_perseverance', 'teacher_award', 'مثابرة متميزة', 'تقدير لالتزامك واجتهادك المستمر في الحلقة.', 'heart_ribbon', NULL, 15),
  ('award_teacher_honor', 'teacher_award', 'وسام التميز من المعلم', 'جائزة تقديرية خاصة من معلمك.', 'ribbon_honor', NULL, 16)
ON CONFLICT (code) DO NOTHING;

-- 3. Student earned badges (automatic streak milestones + teacher awards).
CREATE TABLE public.student_badges (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  link_id     uuid NOT NULL REFERENCES public.teacher_student_links(id) ON DELETE CASCADE,
  student_id  uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  teacher_id  uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  badge_code  text NOT NULL REFERENCES public.badge_definitions(code),
  awarded_by  uuid NULL REFERENCES public.profiles(id) ON DELETE SET NULL,
  note_ar     text NULL CHECK (note_ar IS NULL OR char_length(note_ar) <= 200),
  earned_at   timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_student_badges_no_self CHECK (teacher_id <> student_id),
  CONSTRAINT chk_student_badges_awarder CHECK (awarded_by IS NULL OR awarded_by = teacher_id)
);

CREATE UNIQUE INDEX uq_student_badges_streak_once
  ON public.student_badges (link_id, badge_code)
  WHERE awarded_by IS NULL;

CREATE INDEX idx_student_badges_teacher_student
  ON public.student_badges (teacher_id, student_id, earned_at DESC);

CREATE INDEX idx_student_badges_student
  ON public.student_badges (student_id, earned_at DESC);

REVOKE ALL ON public.student_badges FROM PUBLIC, anon, authenticated;
ALTER TABLE public.student_badges ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.student_badges FORCE ROW LEVEL SECURITY;
GRANT SELECT ON public.student_badges TO authenticated;
GRANT ALL ON public.student_badges TO service_role;

CREATE POLICY recitation_student_badges_select ON public.student_badges
  FOR SELECT TO authenticated
  USING (
    student_id = (SELECT auth.uid())
    OR teacher_id = (SELECT auth.uid())
  );

-- 4. Private helper: automatically unlock newly reached streak milestone badges
-- and enqueue a badge_earned notification for each newly unlocked badge.
CREATE OR REPLACE FUNCTION private.sync_streak_badges(
  p_link_id    uuid,
  p_student_id uuid,
  p_teacher_id uuid
) RETURNS integer
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
DECLARE
  v_today        date := (now() AT TIME ZONE 'Africa/Cairo')::date;
  v_streak_days  integer := 0;
  v_inserted_cnt integer := 0;
  v_rec          record;
BEGIN
  IF p_link_id IS NULL OR p_student_id IS NULL OR p_teacher_id IS NULL THEN
    RETURN 0;
  END IF;

  WITH student_days AS (
    SELECT DISTINCT
      (s.submitted_at AT TIME ZONE 'Africa/Cairo')::date AS rec_date
    FROM public.recitation_submissions s
    WHERE s.teacher_id = p_teacher_id
      AND s.student_id = p_student_id
      AND s.status NOT IN ('withdrawn', 'cancelled')
  ),
  islands AS (
    SELECT
      rec_date,
      rec_date - (ROW_NUMBER() OVER (ORDER BY rec_date))::int AS grp
    FROM student_days
  ),
  streak_runs AS (
    SELECT
      COUNT(*)::int AS run_len,
      MAX(rec_date) AS run_end
    FROM islands
    GROUP BY grp
  )
  SELECT COALESCE(
    MAX(run_len) FILTER (WHERE run_end IN (v_today, v_today - 1)),
    0
  )::int
  INTO v_streak_days
  FROM streak_runs;

  IF v_streak_days <= 0 THEN
    RETURN 0;
  END IF;

  FOR v_rec IN
    WITH newly_unlocked AS (
      INSERT INTO public.student_badges (
        link_id, student_id, teacher_id, badge_code, awarded_by
      )
      SELECT
        p_link_id, p_student_id, p_teacher_id, bd.code, NULL
      FROM public.badge_definitions bd
      WHERE bd.kind = 'streak'
        AND bd.streak_threshold <= v_streak_days
      ORDER BY bd.streak_threshold ASC
      ON CONFLICT (link_id, badge_code) WHERE awarded_by IS NULL DO NOTHING
      RETURNING id, badge_code
    )
    SELECT nu.id, bd.title_ar, bd.description_ar
    FROM newly_unlocked nu
    JOIN public.badge_definitions bd ON bd.code = nu.badge_code
  LOOP
    v_inserted_cnt := v_inserted_cnt + 1;
    INSERT INTO public.notifications (
      recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key
    ) VALUES (
      p_student_id,
      'badge_earned',
      left('مبارك! حصلت على شارة: ' || v_rec.title_ar, 120),
      left(v_rec.description_ar, 300),
      'badge',
      v_rec.id,
      'badge_earned:' || v_rec.id
    ) ON CONFLICT (dedupe_key) DO NOTHING;
  END LOOP;

  RETURN v_inserted_cnt;
END $$;

REVOKE ALL ON FUNCTION private.sync_streak_badges(uuid, uuid, uuid)
  FROM PUBLIC, anon, authenticated;

-- 5. Wire private.sync_streak_badges into internal_finalize_submission.
CREATE OR REPLACE FUNCTION public.internal_finalize_submission(
  p_student_id uuid,
  p_client_submission_id uuid,
  p_actual_size_bytes integer,
  p_object_version text
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  i upload_intents;
  m jsonb;
  meta jsonb;
  attempt integer;
  done uuid;
BEGIN
  SELECT * INTO i FROM upload_intents WHERE client_submission_id = p_client_submission_id
    AND student_id = p_student_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'INTENT_NOT_FOUND'; END IF;
  SELECT id INTO done FROM recitation_submissions
    WHERE client_submission_id = p_client_submission_id AND student_id = p_student_id;
  IF FOUND THEN RETURN jsonb_build_object('submission_id',done,'already_finalized',true); END IF;
  IF i.status <> 'uploading' OR i.expires_at <= now() THEN RAISE EXCEPTION 'INTENT_NOT_FOUND'; END IF;
  attempt := private.check_upload(i);
  PERFORM 1 FROM storage.objects WHERE bucket_id = 'recitations' AND name = i.storage_path
    AND version = p_object_version AND (metadata->>'size')::bigint = p_actual_size_bytes
    AND p_actual_size_bytes = i.expected_size_bytes FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'OBJECT_CHANGED'; END IF;
  m := i.metadata_json;
  meta := m->'selection_meta';
  INSERT INTO recitation_submissions(client_submission_id,link_id,teacher_id,student_id,assignment_id,
    parent_submission_id,attempt_number,recitation_type,selection_mode,from_page,to_page,juz_number,
    from_quarter,to_quarter,portion_label_ar,student_notes,audio_storage_path,audio_size_bytes,
    audio_duration_sec,audio_expires_at)
  VALUES (i.client_submission_id,i.link_id,i.teacher_id,i.student_id,(m->>'assignment_id')::uuid,
    (m->>'parent_submission_id')::uuid,attempt,m->>'recitation_type',m->>'selection_mode',
    (meta->>'from_page')::integer,(meta->>'to_page')::integer,(meta->>'juz_number')::integer,
    (meta->>'from_quarter')::integer,(meta->>'to_quarter')::integer,meta->>'portion_label_ar',
    m->>'student_notes',i.storage_path,p_actual_size_bytes,i.duration_sec,
    now() + make_interval(days => (SELECT unevaluated_retention_days FROM quota_config WHERE id = 1)))
  RETURNING id INTO done;
  INSERT INTO recitation_submission_segments(submission_id,segment_order,surah_id,from_ayah,to_ayah,is_full_surah)
    SELECT done,n,(v->>'surah_id')::integer,(v->>'from_ayah')::integer,(v->>'to_ayah')::integer,
      coalesce((v->>'is_full_surah')::boolean,false)
    FROM jsonb_array_elements(m->'segments') WITH ORDINALITY AS items(v,n);
  UPDATE recitation_assignments SET status = 'submitted',updated_at = now() WHERE id = (m->>'assignment_id')::uuid;
  UPDATE upload_intents SET status = 'completed' WHERE client_submission_id = i.client_submission_id;
  PERFORM public.internal_recompute_storage_bytes();
  INSERT INTO notifications(recipient_id,type,title_ar,body_ar,entity_type,entity_id,dedupe_key)
    VALUES(i.teacher_id,'submission_received','تسميع جديد','وصل تسميع جديد للمراجعة.',
      'submission',done,'submission_received:' || done);
  PERFORM private.sync_streak_badges(i.link_id, i.student_id, i.teacher_id);
  RETURN jsonb_build_object('submission_id',done,'already_finalized',false);
END $$;

-- 6. Wire private.sync_streak_badges into rpc_publish_live_evaluation.
CREATE OR REPLACE FUNCTION public.rpc_publish_live_evaluation(
  p_client_submission_id uuid,
  p_student_id uuid,
  p_recitation_type text,
  p_selection_mode text,
  p_selection_meta jsonb,
  p_segments jsonb,
  p_outcome text,
  p_mem_score numeric DEFAULT NULL,
  p_tajweed_score numeric DEFAULT NULL,
  p_fluency_score numeric DEFAULT NULL,
  p_accuracy_score numeric DEFAULT NULL,
  p_general_notes text DEFAULT NULL,
  p_notes jsonb DEFAULT '[]'
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  teacher uuid := auth.uid();
  active_link uuid;
  existing_sub public.recitation_submissions;
  existing_eval public.recitation_evaluations;
  s public.recitation_submissions;
  e public.recitation_evaluations;
  score numeric;
  note record;
  event_type text;
BEGIN
  IF teacher IS NULL OR NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = teacher AND is_teacher) THEN
    RAISE insufficient_privilege USING MESSAGE = 'ACCESS_DENIED';
  END IF;
  IF p_client_submission_id IS NULL THEN
    RAISE EXCEPTION 'INVALID_REQUEST';
  END IF;
  IF teacher = p_student_id THEN
    RAISE EXCEPTION 'SELF_LINK_FORBIDDEN';
  END IF;

  PERFORM pg_advisory_xact_lock(hashtextextended(p_client_submission_id::text, 0));

  SELECT * INTO existing_sub FROM public.recitation_submissions
  WHERE client_submission_id = p_client_submission_id;
  IF FOUND THEN
    IF existing_sub.teacher_id IS DISTINCT FROM teacher
      OR existing_sub.student_id IS DISTINCT FROM p_student_id
      OR existing_sub.submission_mode <> 'live_call' THEN
      RAISE EXCEPTION 'INTENT_CONFLICT';
    END IF;
    SELECT * INTO existing_eval FROM public.recitation_evaluations
    WHERE submission_id = existing_sub.id;
    RETURN jsonb_build_object(
      'submission_id', existing_sub.id,
      'evaluation_id', existing_eval.id,
      'edit_version', existing_eval.edit_version,
      'published_at', existing_eval.published_at
    );
  END IF;

  SELECT l.id INTO active_link
  FROM public.teacher_student_links l
  JOIN public.profiles sp ON sp.id = l.student_id
  WHERE l.teacher_id = teacher
    AND l.student_id = p_student_id
    AND l.status = 'active'
    AND sp.is_student
  FOR SHARE OF l;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'NO_ACTIVE_LINK';
  END IF;

  IF p_recitation_type IS NULL OR p_recitation_type NOT IN ('new_memorization', 'revision') THEN
    RAISE EXCEPTION 'INVALID_PORTION';
  END IF;
  PERFORM private.validate_portion(p_selection_mode, p_selection_meta, p_segments);

  IF p_outcome IS NULL OR p_outcome NOT IN ('اجتاز', 'يُعاد') THEN
    RAISE EXCEPTION 'INVALID_OUTCOME';
  END IF;
  IF num_nonnulls(p_mem_score, p_tajweed_score, p_fluency_score, p_accuracy_score) NOT IN (0, 4)
    OR EXISTS (
      SELECT FROM unnest(ARRAY[p_mem_score, p_tajweed_score, p_fluency_score, p_accuracy_score]) AS scores(value)
      WHERE value NOT BETWEEN 0 AND 10 OR value <> round(value, 1)
    ) THEN
    RAISE EXCEPTION 'INVALID_SCORES';
  END IF;
  score := round((p_mem_score + p_tajweed_score + p_fluency_score + p_accuracy_score) / 4.0, 1);

  IF char_length(p_general_notes) > 2000 THEN
    RAISE EXCEPTION 'INVALID_GENERAL_NOTES';
  END IF;
  IF jsonb_typeof(p_notes) IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'INVALID_TIMESTAMP_NOTE';
  END IF;

  INSERT INTO public.recitation_submissions (
    client_submission_id, link_id, teacher_id, student_id,
    submission_mode, recitation_type, selection_mode,
    from_page, to_page, juz_number, from_quarter, to_quarter,
    portion_label_ar, status,
    audio_storage_path, audio_size_bytes, audio_duration_sec,
    audio_status, audio_expires_at,
    submitted_at, evaluated_at, updated_at
  ) VALUES (
    p_client_submission_id, active_link, teacher, p_student_id,
    'live_call', p_recitation_type, p_selection_mode,
    (p_selection_meta->>'from_page')::smallint,
    (p_selection_meta->>'to_page')::smallint,
    (p_selection_meta->>'juz_number')::smallint,
    (p_selection_meta->>'from_quarter')::smallint,
    (p_selection_meta->>'to_quarter')::smallint,
    p_selection_meta->>'portion_label_ar',
    'evaluated',
    NULL, NULL, NULL,
    'none', NULL,
    now(), now(), now()
  ) RETURNING * INTO s;

  INSERT INTO public.recitation_submission_segments (
    submission_id, segment_order, surah_id, from_ayah, to_ayah, is_full_surah
  )
  SELECT s.id, pos,
         (seg->>'surah_id')::smallint,
         (seg->>'from_ayah')::smallint,
         (seg->>'to_ayah')::smallint,
         (seg->>'is_full_surah')::boolean
  FROM jsonb_array_elements(p_segments) WITH ORDINALITY AS e(seg, pos);

  INSERT INTO public.recitation_evaluations (
    submission_id, teacher_id, student_id, status, recitation_outcome,
    memorization_score, tajweed_score, fluency_score, accuracy_score, final_score,
    general_notes, edit_version, published_at,
    feedback_audio_status
  ) VALUES (
    s.id, teacher, p_student_id, 'published', p_outcome,
    p_mem_score, p_tajweed_score, p_fluency_score, p_accuracy_score, score,
    nullif(btrim(p_general_notes), ''), 1, now(),
    'none'
  ) RETURNING * INTO e;

  BEGIN
    FOR note IN SELECT * FROM jsonb_to_recordset(p_notes)
      AS n(timestamp_ms integer, note_text text, surah_id smallint, ayah_number smallint, category text)
    LOOP
      IF note.timestamp_ms IS NOT NULL
        OR note.note_text IS NULL OR char_length(trim(note.note_text)) NOT BETWEEN 1 AND 500
        OR note.category NOT IN ('تجويد', 'حفظ', 'طلاقة', 'تشكيل', 'عام')
        OR ((note.surah_id IS NOT NULL OR note.ayah_number IS NOT NULL) AND NOT EXISTS (
          SELECT FROM public.recitation_submission_segments seg
          WHERE seg.submission_id = s.id
            AND seg.surah_id = note.surah_id
            AND note.ayah_number BETWEEN seg.from_ayah AND seg.to_ayah
        )) THEN
        RAISE EXCEPTION 'INVALID_TIMESTAMP_NOTE';
      END IF;
      INSERT INTO public.evaluation_timestamp_notes
        (evaluation_id, timestamp_ms, note_text, surah_id, ayah_number, category)
        VALUES (e.id, NULL, trim(note.note_text), note.surah_id, note.ayah_number, note.category);
    END LOOP;
  EXCEPTION WHEN data_exception OR check_violation THEN
    RAISE EXCEPTION 'INVALID_TIMESTAMP_NOTE';
  END;

  event_type := CASE WHEN p_outcome = 'اجتاز' THEN 'evaluation_published' ELSE 'retake_requested' END;
  INSERT INTO public.notifications (recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key)
  VALUES (
    p_student_id,
    event_type,
    CASE WHEN p_outcome = 'اجتاز' THEN 'تم نشر تقييم المكالمة' ELSE 'طلب إعادة التسميع' END,
    'افتح التقييم للاطلاع على تفاصيل تقييم المكالمة والملاحظات.',
    'evaluation',
    e.id,
    event_type || ':' || e.id || ':1'
  );

  PERFORM private.sync_streak_badges(active_link, p_student_id, teacher);

  RETURN jsonb_build_object(
    'submission_id', s.id,
    'evaluation_id', e.id,
    'edit_version', e.edit_version,
    'published_at', e.published_at
  );
END;
$$;

-- 7. RPC: Teacher awards a motivational badge to an active linked student.
CREATE OR REPLACE FUNCTION public.rpc_award_student_badge(
  p_student_id uuid,
  p_badge_code text,
  p_note_ar    text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid        uuid := auth.uid();
  v_is_teacher boolean;
  v_link_id    uuid;
  v_badge      public.badge_definitions;
  v_note       text;
  v_badge_id   uuid;
  v_earned_at  timestamptz;
BEGIN
  IF v_uid IS NULL THEN
    RAISE insufficient_privilege USING MESSAGE = 'UNAUTHENTICATED';
  END IF;

  SELECT is_teacher INTO v_is_teacher
  FROM public.profiles
  WHERE id = v_uid;

  IF NOT COALESCE(v_is_teacher, false) THEN
    RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN';
  END IF;

  IF p_student_id IS NULL OR p_student_id = v_uid THEN
    RAISE insufficient_privilege USING MESSAGE = 'NO_ACTIVE_LINK';
  END IF;

  SELECT l.id INTO v_link_id
  FROM public.teacher_student_links l
  WHERE l.teacher_id = v_uid
    AND l.student_id = p_student_id
    AND l.status = 'active'
  FOR SHARE OF l;

  IF NOT FOUND THEN
    RAISE insufficient_privilege USING MESSAGE = 'NO_ACTIVE_LINK';
  END IF;

  SELECT * INTO v_badge
  FROM public.badge_definitions
  WHERE code = p_badge_code
    AND kind = 'teacher_award';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'INVALID_BADGE' USING ERRCODE = '22023';
  END IF;

  v_note := nullif(btrim(p_note_ar), '');
  IF v_note IS NOT NULL AND char_length(v_note) > 200 THEN
    RAISE EXCEPTION 'INVALID_NOTE' USING ERRCODE = '22023';
  END IF;

  INSERT INTO public.student_badges (
    link_id, student_id, teacher_id, badge_code, awarded_by, note_ar
  ) VALUES (
    v_link_id, p_student_id, v_uid, v_badge.code, v_uid, v_note
  )
  RETURNING id, earned_at INTO v_badge_id, v_earned_at;

  INSERT INTO public.notifications (
    recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key
  ) VALUES (
    p_student_id,
    'badge_earned',
    left('منحك معلمك شارة: ' || v_badge.title_ar, 120),
    left(COALESCE(v_note, v_badge.description_ar), 300),
    'badge',
    v_badge_id,
    'badge_earned:' || v_badge_id
  );

  RETURN jsonb_build_object(
    'badge_id', v_badge_id,
    'badge_code', v_badge.code,
    'title_ar', v_badge.title_ar,
    'note_ar', v_note,
    'earned_at', v_earned_at
  );
END $$;

REVOKE ALL ON FUNCTION public.rpc_award_student_badge(uuid, text, text)
  FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.rpc_award_student_badge(uuid, text, text)
  TO authenticated;

-- 8. RPC: Privacy-safe student profile summary (student self OR active owning teacher).
CREATE OR REPLACE FUNCTION public.rpc_get_student_profile_summary(
  p_student_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid                 uuid := auth.uid();
  v_caller_is_teacher   boolean;
  v_caller_is_student   boolean;
  v_student_id          uuid;
  v_teacher_id          uuid;
  v_link_id             uuid;
  v_memorized_juz       smallint;
  v_student_name        text;
  v_teacher_name        text;
  v_today               date := (now() AT TIME ZONE 'Africa/Cairo')::date;
  v_rank                integer := 0;
  v_total_peers         integer := 0;
  v_streak_days         integer := 0;
  v_longest_streak_days integer := 0;
  v_overall_score       numeric(3,1);
  v_total_evaluated     integer := 0;
  v_badge_count         integer := 0;
  v_earned_badges       jsonb;
  v_locked_badges       jsonb;
  v_next_milestone      jsonb;
BEGIN
  IF v_uid IS NULL THEN
    RAISE insufficient_privilege USING MESSAGE = 'UNAUTHENTICATED';
  END IF;

  SELECT is_teacher, is_student
    INTO v_caller_is_teacher, v_caller_is_student
  FROM public.profiles
  WHERE id = v_uid;

  IF p_student_id IS NULL OR p_student_id = v_uid THEN
    IF NOT COALESCE(v_caller_is_student, false) THEN
      RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN';
    END IF;
    v_student_id := v_uid;
    SELECT l.id, l.teacher_id, l.memorized_juz_count
      INTO v_link_id, v_teacher_id, v_memorized_juz
    FROM public.teacher_student_links l
    WHERE l.student_id = v_student_id
      AND l.status = 'active'
    LIMIT 1;
    IF v_link_id IS NULL THEN
      RAISE insufficient_privilege USING MESSAGE = 'NO_ACTIVE_LINK';
    END IF;
  ELSE
    IF NOT COALESCE(v_caller_is_teacher, false) THEN
      RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN';
    END IF;
    v_student_id := p_student_id;
    v_teacher_id := v_uid;
    SELECT l.id, l.memorized_juz_count
      INTO v_link_id, v_memorized_juz
    FROM public.teacher_student_links l
    WHERE l.teacher_id = v_teacher_id
      AND l.student_id = v_student_id
      AND l.status = 'active';
    IF v_link_id IS NULL THEN
      RAISE insufficient_privilege USING MESSAGE = 'NO_ACTIVE_LINK';
    END IF;
  END IF;

  SELECT display_name INTO v_student_name FROM public.profiles WHERE id = v_student_id;
  SELECT display_name INTO v_teacher_name FROM public.profiles WHERE id = v_teacher_id;

  WITH active_students AS (
    SELECT
      l.student_id,
      l.memorized_juz_count,
      p.display_name
    FROM public.teacher_student_links l
    JOIN public.profiles p ON p.id = l.student_id
    WHERE l.teacher_id = v_teacher_id
      AND l.status = 'active'
  ),
  student_days AS (
    SELECT DISTINCT
      s.student_id,
      (s.submitted_at AT TIME ZONE 'Africa/Cairo')::date AS rec_date
    FROM public.recitation_submissions s
    JOIN active_students a ON a.student_id = s.student_id
    WHERE s.teacher_id = v_teacher_id
      AND s.status NOT IN ('withdrawn', 'cancelled')
  ),
  islands AS (
    SELECT
      student_id,
      rec_date,
      rec_date - (ROW_NUMBER() OVER (PARTITION BY student_id ORDER BY rec_date))::int AS grp
    FROM student_days
  ),
  streak_runs AS (
    SELECT
      student_id,
      COUNT(*)::int AS run_len,
      MAX(rec_date) AS run_end
    FROM islands
    GROUP BY student_id, grp
  ),
  streak_stats AS (
    SELECT
      student_id,
      COALESCE(
        MAX(run_len) FILTER (WHERE run_end IN (v_today, v_today - 1)),
        0
      )::int AS streak_days,
      COALESCE(MAX(run_len), 0)::int AS longest_streak_days
    FROM streak_runs
    GROUP BY student_id
  ),
  eval_stats AS (
    SELECT
      e.student_id,
      ROUND(AVG(e.final_score), 1)::numeric(3,1) AS overall_score,
      COUNT(*)::int AS total_evaluated_count
    FROM public.recitation_evaluations e
    JOIN active_students a ON a.student_id = e.student_id
    WHERE e.teacher_id = v_teacher_id
      AND e.status = 'published'
    GROUP BY e.student_id
  ),
  ranked AS (
    SELECT
      ROW_NUMBER() OVER (
        ORDER BY
          COALESCE(st.streak_days, 0) DESC,
          ev.overall_score DESC NULLS LAST,
          a.memorized_juz_count DESC,
          a.display_name ASC
      )::int AS rank,
      COUNT(*) OVER ()::int AS total_peers,
      a.student_id,
      COALESCE(st.streak_days, 0)::int AS streak_days,
      COALESCE(st.longest_streak_days, 0)::int AS longest_streak_days,
      ev.overall_score,
      COALESCE(ev.total_evaluated_count, 0)::int AS total_evaluated_count
    FROM active_students a
    LEFT JOIN streak_stats st ON st.student_id = a.student_id
    LEFT JOIN eval_stats ev ON ev.student_id = a.student_id
  )
  SELECT
    r.rank, r.total_peers, r.streak_days, r.longest_streak_days,
    r.overall_score, r.total_evaluated_count
  INTO
    v_rank, v_total_peers, v_streak_days, v_longest_streak_days,
    v_overall_score, v_total_evaluated
  FROM ranked r
  WHERE r.student_id = v_student_id;

  SELECT
    COUNT(*)::int,
    COALESCE(
      jsonb_agg(
        jsonb_build_object(
          'id', sb.id,
          'badge_code', bd.code,
          'kind', bd.kind,
          'title_ar', bd.title_ar,
          'description_ar', bd.description_ar,
          'icon_key', bd.icon_key,
          'streak_threshold', bd.streak_threshold,
          'awarded_by_name', aw.display_name,
          'note_ar', sb.note_ar,
          'earned_at', sb.earned_at
        )
        ORDER BY sb.earned_at DESC, bd.sort_order ASC
      ),
      '[]'::jsonb
    )
  INTO v_badge_count, v_earned_badges
  FROM public.student_badges sb
  JOIN public.badge_definitions bd ON bd.code = sb.badge_code
  LEFT JOIN public.profiles aw ON aw.id = sb.awarded_by
  WHERE sb.teacher_id = v_teacher_id
    AND sb.student_id = v_student_id;

  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'code', bd.code,
        'kind', bd.kind,
        'title_ar', bd.title_ar,
        'description_ar', bd.description_ar,
        'icon_key', bd.icon_key,
        'streak_threshold', bd.streak_threshold,
        'sort_order', bd.sort_order
      )
      ORDER BY bd.streak_threshold ASC
    ),
    '[]'::jsonb
  )
  INTO v_locked_badges
  FROM public.badge_definitions bd
  WHERE bd.kind = 'streak'
    AND NOT EXISTS (
      SELECT 1
      FROM public.student_badges sb
      WHERE sb.link_id = v_link_id
        AND sb.badge_code = bd.code
        AND sb.awarded_by IS NULL
    );

  SELECT jsonb_build_object(
    'code', bd.code,
    'title_ar', bd.title_ar,
    'description_ar', bd.description_ar,
    'icon_key', bd.icon_key,
    'streak_threshold', bd.streak_threshold,
    'days_remaining', GREATEST(bd.streak_threshold - v_streak_days, 0)
  )
  INTO v_next_milestone
  FROM public.badge_definitions bd
  WHERE bd.kind = 'streak'
    AND NOT EXISTS (
      SELECT 1
      FROM public.student_badges sb
      WHERE sb.link_id = v_link_id
        AND sb.badge_code = bd.code
        AND sb.awarded_by IS NULL
    )
  ORDER BY bd.streak_threshold ASC
  LIMIT 1;

  RETURN jsonb_build_object(
    'student_id', v_student_id,
    'display_name', COALESCE(v_student_name, ''),
    'teacher_id', v_teacher_id,
    'teacher_display_name', COALESCE(v_teacher_name, ''),
    'link_id', v_link_id,
    'rank', COALESCE(v_rank, 0),
    'total_peers', COALESCE(v_total_peers, 0),
    'streak_days', COALESCE(v_streak_days, 0),
    'longest_streak_days', COALESCE(v_longest_streak_days, 0),
    'overall_score', v_overall_score,
    'memorized_juz_count', COALESCE(v_memorized_juz, 0),
    'total_evaluated_count', COALESCE(v_total_evaluated, 0),
    'badge_count', COALESCE(v_badge_count, 0),
    'next_streak_milestone', v_next_milestone,
    'earned_badges', v_earned_badges,
    'locked_streak_badges', v_locked_badges
  );
END $$;

REVOKE ALL ON FUNCTION public.rpc_get_student_profile_summary(uuid)
  FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.rpc_get_student_profile_summary(uuid)
  TO authenticated;

-- 9. Update rpc_get_teacher_leaderboard to include badge_count per student row.
CREATE OR REPLACE FUNCTION public.rpc_get_teacher_leaderboard(
  p_teacher_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid               uuid := auth.uid();
  v_caller_is_teacher boolean;
  v_caller_is_student boolean;
  v_teacher_id        uuid;
  v_is_caller_teacher boolean := false;
  v_teacher_name      text;
  v_today             date := (now() AT TIME ZONE 'Africa/Cairo')::date;
  v_entries           jsonb;
BEGIN
  IF v_uid IS NULL THEN
    RAISE insufficient_privilege USING MESSAGE = 'UNAUTHENTICATED';
  END IF;

  SELECT is_teacher, is_student
    INTO v_caller_is_teacher, v_caller_is_student
  FROM public.profiles
  WHERE id = v_uid;

  IF p_teacher_id IS NOT NULL THEN
    IF p_teacher_id = v_uid THEN
      IF NOT COALESCE(v_caller_is_teacher, false) THEN
        RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN';
      END IF;
      v_teacher_id := v_uid;
      v_is_caller_teacher := true;
    ELSE
      PERFORM 1
      FROM public.teacher_student_links
      WHERE teacher_id = p_teacher_id
        AND student_id = v_uid
        AND status = 'active';
      IF NOT FOUND THEN
        RAISE insufficient_privilege USING MESSAGE = 'NO_ACTIVE_LINK';
      END IF;
      v_teacher_id := p_teacher_id;
      v_is_caller_teacher := false;
    END IF;
  ELSE
    IF COALESCE(v_caller_is_teacher, false) THEN
      v_teacher_id := v_uid;
      v_is_caller_teacher := true;
    ELSIF COALESCE(v_caller_is_student, false) THEN
      SELECT teacher_id INTO v_teacher_id
      FROM public.teacher_student_links
      WHERE student_id = v_uid
        AND status = 'active'
      LIMIT 1;
      IF v_teacher_id IS NULL THEN
        RAISE insufficient_privilege USING MESSAGE = 'NO_ACTIVE_LINK';
      END IF;
      v_is_caller_teacher := false;
    ELSE
      RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN';
    END IF;
  END IF;

  SELECT display_name INTO v_teacher_name
  FROM public.profiles
  WHERE id = v_teacher_id;

  WITH active_students AS (
    SELECT
      l.student_id,
      l.memorized_juz_count,
      p.display_name
    FROM public.teacher_student_links l
    JOIN public.profiles p ON p.id = l.student_id
    WHERE l.teacher_id = v_teacher_id
      AND l.status = 'active'
  ),
  student_days AS (
    SELECT DISTINCT
      s.student_id,
      (s.submitted_at AT TIME ZONE 'Africa/Cairo')::date AS rec_date
    FROM public.recitation_submissions s
    JOIN active_students a ON a.student_id = s.student_id
    WHERE s.teacher_id = v_teacher_id
      AND s.status NOT IN ('withdrawn', 'cancelled')
  ),
  islands AS (
    SELECT
      student_id,
      rec_date,
      rec_date - (ROW_NUMBER() OVER (PARTITION BY student_id ORDER BY rec_date))::int AS grp
    FROM student_days
  ),
  streak_runs AS (
    SELECT
      student_id,
      COUNT(*)::int AS run_len,
      MAX(rec_date) AS run_end
    FROM islands
    GROUP BY student_id, grp
  ),
  streak_stats AS (
    SELECT
      student_id,
      COALESCE(
        MAX(run_len) FILTER (WHERE run_end IN (v_today, v_today - 1)),
        0
      )::int AS streak_days,
      COALESCE(MAX(run_len), 0)::int AS longest_streak_days
    FROM streak_runs
    GROUP BY student_id
  ),
  eval_stats AS (
    SELECT
      e.student_id,
      ROUND(AVG(e.final_score), 1)::numeric(3,1) AS overall_score,
      COUNT(*)::int AS total_evaluated_count
    FROM public.recitation_evaluations e
    JOIN active_students a ON a.student_id = e.student_id
    WHERE e.teacher_id = v_teacher_id
      AND e.status = 'published'
    GROUP BY e.student_id
  ),
  badge_stats AS (
    SELECT
      sb.student_id,
      COUNT(*)::int AS badge_count
    FROM public.student_badges sb
    JOIN active_students a ON a.student_id = sb.student_id
    WHERE sb.teacher_id = v_teacher_id
    GROUP BY sb.student_id
  ),
  ranked AS (
    SELECT
      ROW_NUMBER() OVER (
        ORDER BY
          COALESCE(st.streak_days, 0) DESC,
          ev.overall_score DESC NULLS LAST,
          a.memorized_juz_count DESC,
          a.display_name ASC
      )::int AS rank,
      a.student_id,
      a.display_name,
      COALESCE(st.streak_days, 0)::int AS streak_days,
      COALESCE(st.longest_streak_days, 0)::int AS longest_streak_days,
      ev.overall_score,
      a.memorized_juz_count,
      COALESCE(ev.total_evaluated_count, 0)::int AS total_evaluated_count,
      COALESCE(bg.badge_count, 0)::int AS badge_count
    FROM active_students a
    LEFT JOIN streak_stats st ON st.student_id = a.student_id
    LEFT JOIN eval_stats ev ON ev.student_id = a.student_id
    LEFT JOIN badge_stats bg ON bg.student_id = a.student_id
  )
  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'rank', r.rank,
        'student_id', CASE WHEN v_is_caller_teacher THEN r.student_id ELSE NULL END,
        'display_name', r.display_name,
        'is_me', (r.student_id = v_uid),
        'streak_days', r.streak_days,
        'longest_streak_days', r.longest_streak_days,
        'overall_score', r.overall_score,
        'memorized_juz_count', r.memorized_juz_count,
        'total_evaluated_count', r.total_evaluated_count,
        'badge_count', r.badge_count
      )
      ORDER BY r.rank ASC
    ),
    '[]'::jsonb
  )
  INTO v_entries
  FROM ranked r;

  RETURN jsonb_build_object(
    'teacher_id', v_teacher_id,
    'teacher_display_name', COALESCE(v_teacher_name, ''),
    'generated_at', now(),
    'entries', v_entries
  );
END $$;
