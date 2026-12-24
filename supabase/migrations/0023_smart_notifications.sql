-- Smart Notifications & Reminder System (Students + Teachers)
-- Adds:
--   1. Extended public.notifications.type CHECK (+6 smart notification types)
--   2. public.notification_message_templates (Forced RLS, centrally configurable pools)
--   3. public.notification_message_history (Forced RLS, per-user/category anti-repetition)
--   4. public.notification_preferences (Forced RLS, per-user timezone, times, days, toggles)
--   5. private.format_arabic_count & private.pick_notification_message (random + last-3 no-repeat + LRU fallback)
--   6. public.rpc_get_notification_preferences & public.rpc_update_notification_preferences
--   7. Updated private.sync_streak_badges, public.rpc_award_student_badge, private.save_evaluation
--   8. private.run_smart_notification_reminders(p_now) + pg_cron schedule (every 15 min)
--   9. History pruning in private.prune_ops_logs

-- 1. Extend public.notifications.type CHECK constraint (preserving all 13 existing types).
ALTER TABLE public.notifications
  DROP CONSTRAINT IF EXISTS notifications_type_check;

ALTER TABLE public.notifications
  ADD CONSTRAINT notifications_type_check CHECK (type IN (
    'connection_requested', 'connection_approved', 'connection_rejected', 'relationship_ended',
    'assignment_created', 'submission_received', 'evaluation_published', 'evaluation_edited',
    'retake_requested', 'pending_review_reminder', 'audio_expiry_warning', 'storage_quota_warning',
    'badge_earned',
    'memorization_reminder', 'revision_reminder', 'streak_warning',
    'teacher_evaluation_reminder', 'teacher_pending_reminder', 'teacher_achievement'
  ));

-- 2. Central configurable message template registry.
CREATE TABLE public.notification_message_templates (
  id             text PRIMARY KEY CHECK (char_length(id) BETWEEN 3 AND 64),
  role           text NOT NULL CHECK (role IN ('student', 'teacher')),
  category       text NOT NULL CHECK (category IN (
    'memorization_reminder',
    'revision_reminder',
    'streak_warning',
    'student_achievement_streak',
    'student_achievement_award',
    'teacher_evaluation_reminder',
    'teacher_pending_reminder',
    'teacher_achievement'
  )),
  milestone_days smallint NULL CHECK (milestone_days IS NULL OR milestone_days > 0),
  title_template text NOT NULL CHECK (char_length(title_template) BETWEEN 1 AND 120),
  body_template  text NOT NULL CHECK (char_length(body_template) BETWEEN 1 AND 300),
  is_active      boolean NOT NULL DEFAULT true,
  created_at     timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_notif_templates_lookup
  ON public.notification_message_templates (role, category)
  WHERE is_active = true;

ALTER TABLE public.notification_message_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_message_templates FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.notification_message_templates FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.notification_message_templates TO service_role;

-- Seed all Student & Teacher message pools verbatim.
INSERT INTO public.notification_message_templates
  (id, role, category, milestone_days, title_template, body_template)
VALUES
  -- Student A: Memorization Reminders (10)
  ('student_mem_01', 'student', 'memorization_reminder', NULL, 'يا نجمي ⭐', 'إيه يا نجم، وردك مستنيك.. هنبدأ إمتى؟'),
  ('student_mem_02', 'student', 'memorization_reminder', NULL, 'يا معلم!', 'تعالى ننجز حبة آيات كده ونظبط يومنا.'),
  ('student_mem_03', 'student', 'memorization_reminder', NULL, 'فينك يا هندسة؟', 'الحفظ بينادي عليك، متعملش نفسك مش سامع 😂'),
  ('student_mem_04', 'student', 'memorization_reminder', NULL, 'يا كبيرنا', 'مستنيين نشوف إنجازك النهارده.'),
  ('student_mem_05', 'student', 'memorization_reminder', NULL, 'صباح الفل يا بطل', 'إيه رأيك تبدأ يومك بإنجاز حلو؟'),
  ('student_mem_06', 'student', 'memorization_reminder', NULL, 'يا نجم النجوم', 'ورينا الهمة بتاعتك النهارده.'),
  ('student_mem_07', 'student', 'memorization_reminder', NULL, 'المهمة عليك', 'كام آية منك والنهارده يبقى تمام.'),
  ('student_mem_08', 'student', 'memorization_reminder', NULL, 'إيه النظام؟', 'هنسيب ورد الحفظ للظروف ولا إيه؟'),
  ('student_mem_09', 'student', 'memorization_reminder', NULL, 'يا باشا', 'افتح سمعلي وتعالى ننجز اللي ورانا.'),
  ('student_mem_10', 'student', 'memorization_reminder', NULL, 'مستنيينك يا نجم', 'مكانك في رحلة الحفظ مستنيك.'),

  -- Student B: Revision Reminders (8)
  ('student_rev_01', 'student', 'revision_reminder', NULL, 'يا حافظ يا فاهم', 'تعالى نطمن إن اللي حفظته لسه ثابت.'),
  ('student_rev_02', 'student', 'revision_reminder', NULL, 'مراجعة يا نجم', 'اللي تعبنا فيه لازم نحافظ عليه.'),
  ('student_rev_03', 'student', 'revision_reminder', NULL, 'فين الذاكرة؟ 😂', 'يلا نشوف فاكر اللي حفظته قد إيه.'),
  ('student_rev_04', 'student', 'revision_reminder', NULL, 'يا معلم التجويد', 'ورينا بقى إتقانك في المراجعة.'),
  ('student_rev_05', 'student', 'revision_reminder', NULL, 'تثبيت يا كبير', 'شوية مراجعة والموضوع يبقى تمام.'),
  ('student_rev_06', 'student', 'revision_reminder', NULL, 'متنساش القديم', 'الجديد حلو، بس القديم عايز اهتمام برضه.'),
  ('student_rev_07', 'student', 'revision_reminder', NULL, 'اختبار سريع', 'نشوف الحفظ عامل معاك إيه النهارده؟'),
  ('student_rev_08', 'student', 'revision_reminder', NULL, 'يا نجم الحلقة', 'مستنيين نسمع منك مراجعة تفتح النفس.'),

  -- Student C: Streak Protection Reminders (8)
  ('student_streak_01', 'student', 'streak_warning', NULL, 'يا نجمي إلحق!', 'الستريك بتاعك مستنيك.. متخذلناش 😂'),
  ('student_streak_02', 'student', 'streak_warning', NULL, 'يا خسارة يا معلم!', 'كل الأيام الحلوة دي ونوقف النهارده؟'),
  ('student_streak_03', 'student', 'streak_warning', NULL, 'فوق يا بطل!', 'يومك لسه مخلصش، الحق وردك.'),
  ('student_streak_04', 'student', 'streak_warning', NULL, 'الستريك بيقولك', 'طب ما تيجي نكمل المشوار يا كبير؟'),
  ('student_streak_05', 'student', 'streak_warning', NULL, 'إيه يا صنديد؟', 'الصناديد مبيسيبوش يومهم يعدّي كده!'),
  ('student_streak_06', 'student', 'streak_warning', NULL, 'يا أسطورة الحلقة', 'ناقصك إنجاز النهارده وتكمل سلسلة المجد.'),
  ('student_streak_07', 'student', 'streak_warning', NULL, 'متغيبش يا نجم', 'ظهورك النهارده فارق في الستريك بتاعك.'),
  ('student_streak_08', 'student', 'streak_warning', NULL, 'آخر فرصة يا كبير', 'لسه تلحق تحافظ على أيامك المتتالية.'),

  -- Student D: Achievement Notifications — Streak Milestones (dynamic + exact milestone_days guard)
  ('student_ach_01', 'student', 'student_achievement_streak', NULL, 'عاش يا نجمي!', 'فتحت شارة "{achievementName}".. تستاهل يا بطل!'),
  ('student_ach_02', 'student', 'student_achievement_streak', 7,    'مين الجامد ده؟', '7 أيام متواصلة! فتحت شارة "{achievementName}".. إيه العظمة دي؟'),
  ('student_ach_03', 'student', 'student_achievement_streak', 14,   'صنديد رسمي!', '14 يوم من الهمة والثبات — فتحت شارة "{achievementName}".'),
  ('student_ach_04', 'student', 'student_achievement_streak', 30,   'ضرغام يا معلم!', 'وصلت 30 يوم وفتحت شارة "{achievementName}".. كمل يا أسطورة!'),
  ('student_ach_05', 'student', 'student_achievement_streak', NULL, 'يا ابن الهمة', 'إنجاز جديد ({achievementName}) يضاف لسجل بطولاتك.'),

  -- Student D: Achievement Notifications — Teacher Awards
  ('student_award_01', 'student', 'student_achievement_award', NULL, 'رفعت راسنا!', 'المعلم كرّمك بشارة "{achievementName}"، تستاهلها.'),
  ('student_award_02', 'student', 'student_achievement_award', NULL, 'عاش يا نجمي!', 'فتحت شارة "{achievementName}" من معلمك.. تستاهل يا بطل!'),
  ('student_award_03', 'student', 'student_achievement_award', NULL, 'يا ابن الهمة', 'إنجاز جديد ({achievementName}) يضاف لسجل بطولاتك.'),

  -- Teacher A: Evaluation & Follow-up Reminders (10)
  ('teacher_eval_01', 'teacher', 'teacher_evaluation_reminder', NULL, 'يا أستاذنا!', 'عندك تسميعات مستنية تقييمك.. نلحقها؟'),
  ('teacher_eval_02', 'teacher', 'teacher_evaluation_reminder', NULL, 'يا معلم الحلقة', 'في شوية طلاب مستنيين يسمعوا رأيك في أدائهم.'),
  ('teacher_eval_03', 'teacher', 'teacher_evaluation_reminder', NULL, 'دفتر التقييم بيناديك', 'عندك تسميعات لسه متراجعتش يا أستاذ.'),
  ('teacher_eval_04', 'teacher', 'teacher_evaluation_reminder', NULL, 'شد حيلك يا أستاذ', 'تقييمك بيفرق مع طلابك، خلينا ننجزهم.'),
  ('teacher_eval_05', 'teacher', 'teacher_evaluation_reminder', NULL, 'فينك يا نجم؟', 'فيه كام تسميع مستنيين لمستك الأخيرة.'),
  ('teacher_eval_06', 'teacher', 'teacher_evaluation_reminder', NULL, 'متابعة سريعة؟', 'خد لفة على تسميعات طلابك وشوف مين مستني تقييم.'),
  ('teacher_eval_07', 'teacher', 'teacher_evaluation_reminder', NULL, 'يا صاحب الفضل', 'طلابك مستنيين ملاحظاتك عشان يتحسنوا.'),
  ('teacher_eval_08', 'teacher', 'teacher_evaluation_reminder', NULL, 'مهمة صغيرة يا أستاذ', 'كام تقييم منك وهتكون خلصت اللي عليك.'),
  ('teacher_eval_09', 'teacher', 'teacher_evaluation_reminder', NULL, 'طلابك مستنيينك', 'متنساش تراجع التسميعات الجديدة.'),
  ('teacher_eval_10', 'teacher', 'teacher_evaluation_reminder', NULL, 'يا كبير المعلمين', 'الحلقة محتاجة مرور منك على التقييمات.'),

  -- Teacher B: Pending Evaluation Notifications (5, with Arabic singular/dual/plural count placeholders)
  ('teacher_pend_01', 'teacher', 'teacher_pending_reminder', NULL, 'فيه ناس مستنياك!', 'عندك {count_recitations} لسه من غير تقييم.'),
  ('teacher_pend_02', 'teacher', 'teacher_pending_reminder', NULL, 'طابور التقييم!', '{count_students_waiting} تقييمك يا أستاذ.'),
  ('teacher_pend_03', 'teacher', 'teacher_pending_reminder', NULL, 'يا أستاذ الحق!', 'فيه تسميعات بقالها فترة مستنية مراجعتك.'),
  ('teacher_pend_04', 'teacher', 'teacher_pending_reminder', NULL, 'متنساش ولادك', 'فيه {count_students_waiting} ملاحظاتك.'),
  ('teacher_pend_05', 'teacher', 'teacher_pending_reminder', NULL, 'خلّص اللي وراك', 'تقييماتك المتأخرة مستنياك في سمعلي.'),

  -- Teacher C: Teacher Achievement Notifications (4)
  ('teacher_ach_01', 'teacher', 'teacher_achievement', NULL, 'عاش يا أستاذ!', 'خلصت كل التقييمات.. كده الحلقة تمام!'),
  ('teacher_ach_02', 'teacher', 'teacher_achievement', NULL, 'معلم على حق!', 'مفيش تسميعات معلقة، كمل بنفس النظام.'),
  ('teacher_ach_03', 'teacher', 'teacher_achievement', NULL, 'خلصانة يا كبير', 'أنجزت تقييمات النهارده، ربنا يبارك في وقتك.'),
  ('teacher_ach_04', 'teacher', 'teacher_achievement', NULL, 'بصمتك فارقة', 'كل تقييم منك خطوة في تطور طالب.')
ON CONFLICT (id) DO UPDATE SET
  role           = EXCLUDED.role,
  category       = EXCLUDED.category,
  milestone_days = EXCLUDED.milestone_days,
  title_template = EXCLUDED.title_template,
  body_template  = EXCLUDED.body_template,
  is_active      = true;

-- 3. Per-user, per-category message history for anti-repetition (avoid last 3 + LRU fallback).
CREATE TABLE public.notification_message_history (
  id          bigserial PRIMARY KEY,
  user_id     uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  category    text NOT NULL,
  template_id text NOT NULL REFERENCES public.notification_message_templates(id) ON DELETE CASCADE,
  sent_at     timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_notif_msg_history_user_cat
  ON public.notification_message_history (user_id, category, sent_at DESC, id DESC);

ALTER TABLE public.notification_message_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_message_history FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.notification_message_history FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.notification_message_history TO service_role;

-- 4. User notification preferences (Students & Teachers, timezone-aware).
CREATE TABLE public.notification_preferences (
  user_id                       uuid PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  timezone                      text NOT NULL DEFAULT 'Africa/Cairo'
    CHECK (char_length(timezone) BETWEEN 1 AND 64),
  -- Student preferences
  student_memorization_enabled  boolean NOT NULL DEFAULT true,
  student_memorization_time     time NOT NULL DEFAULT '18:00:00',
  student_revision_enabled      boolean NOT NULL DEFAULT true,
  student_revision_time         time NOT NULL DEFAULT '20:00:00',
  student_streak_warning_enabled boolean NOT NULL DEFAULT true,
  student_streak_warning_time   time NOT NULL DEFAULT '21:00:00',
  student_achievement_enabled   boolean NOT NULL DEFAULT true,
  -- Teacher preferences
  teacher_evaluation_enabled    boolean NOT NULL DEFAULT true,
  teacher_evaluation_time       time NOT NULL DEFAULT '19:00:00',
  teacher_reminder_days         smallint[] NOT NULL DEFAULT ARRAY[0,1,2,3,4,5,6]::smallint[]
    CHECK (
      cardinality(teacher_reminder_days) <= 7
      AND teacher_reminder_days <@ ARRAY[0,1,2,3,4,5,6]::smallint[]
    ),
  teacher_pending_enabled       boolean NOT NULL DEFAULT true,
  teacher_achievement_enabled   boolean NOT NULL DEFAULT true,
  updated_at                    timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.notification_preferences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_preferences FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.notification_preferences FROM PUBLIC, anon;
GRANT SELECT ON TABLE public.notification_preferences TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.notification_preferences TO service_role;

CREATE POLICY notif_prefs_select_own ON public.notification_preferences
  FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()));

-- 5. Arabic count grammar helper (singular / dual / plural 3-10 / 11+).
CREATE OR REPLACE FUNCTION private.format_arabic_count(
  p_count integer,
  p_unit  text
) RETURNS text
LANGUAGE plpgsql IMMUTABLE SET search_path = public, pg_temp AS $$
DECLARE
  c integer := GREATEST(coalesce(p_count, 0), 0);
BEGIN
  IF p_unit = 'recitation' THEN
    IF c = 1 THEN RETURN 'تسميع واحد';
    ELSIF c = 2 THEN RETURN 'تسميعين';
    ELSIF c BETWEEN 3 AND 10 THEN RETURN c::text || ' تسميعات';
    ELSE RETURN c::text || ' تسميع';
    END IF;
  ELSIF p_unit = 'student' THEN
    IF c = 1 THEN RETURN 'طالب واحد';
    ELSIF c = 2 THEN RETURN 'طالبين';
    ELSIF c BETWEEN 3 AND 10 THEN RETURN c::text || ' طلاب';
    ELSE RETURN c::text || ' طالب';
    END IF;
  ELSIF p_unit = 'student_waiting' THEN
    IF c = 1 THEN RETURN 'طالب واحد مستني';
    ELSIF c = 2 THEN RETURN 'طالبين مستنيين';
    ELSIF c BETWEEN 3 AND 10 THEN RETURN c::text || ' طلاب مستنيين';
    ELSE RETURN c::text || ' طالب مستنيين';
    END IF;
  END IF;
  RETURN c::text;
END $$;

-- 6. Random Message Selection Engine (last-3 anti-repetition + LRU fallback + dynamic placeholders).
CREATE OR REPLACE FUNCTION private.pick_notification_message(
  p_user_id        uuid,
  p_role           text,
  p_category       text,
  p_vars           jsonb DEFAULT '{}'::jsonb,
  p_milestone_days smallint DEFAULT NULL
) RETURNS TABLE (
  template_id text,
  title_ar    text,
  body_ar     text
)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  v_chosen        public.notification_message_templates;
  v_title         text;
  v_body          text;
  v_count         integer;
  v_student_count integer;
  v_student_name  text;
  v_ach_name      text;
  v_days          text;
BEGIN
  -- Prefer exact milestone template when milestone_days matches a dedicated template;
  -- otherwise restrict to generic (milestone_days IS NULL) templates so we NEVER
  -- send a 7-day/14-day/30-day message for an unrelated milestone.
  IF p_milestone_days IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.notification_message_templates t
    WHERE t.role = p_role
      AND t.category = p_category
      AND t.is_active = true
      AND t.milestone_days = p_milestone_days
  ) THEN
    SELECT t.* INTO v_chosen
    FROM public.notification_message_templates t
    WHERE t.role = p_role
      AND t.category = p_category
      AND t.is_active = true
      AND t.milestone_days = p_milestone_days
    ORDER BY random()
    LIMIT 1;
  ELSE
    WITH recent_three AS (
      SELECT h.template_id
      FROM public.notification_message_history h
      WHERE h.user_id = p_user_id
        AND h.category = p_category
      ORDER BY h.sent_at DESC, h.id DESC
      LIMIT 3
    ),
    eligible AS (
      SELECT t.*
      FROM public.notification_message_templates t
      WHERE t.role = p_role
        AND t.category = p_category
        AND t.is_active = true
        AND t.milestone_days IS NULL
        AND t.id NOT IN (SELECT r.template_id FROM recent_three r)
    )
    SELECT e.* INTO v_chosen
    FROM eligible e
    ORDER BY random()
    LIMIT 1;

    -- Fallback when all active templates were used in the last 3: pick Least Recently Used (LRU).
    IF NOT FOUND THEN
      SELECT t.* INTO v_chosen
      FROM public.notification_message_templates t
      LEFT JOIN (
        SELECT h.template_id, MAX(h.sent_at) AS last_sent_at, MAX(h.id) AS last_id
        FROM public.notification_message_history h
        WHERE h.user_id = p_user_id
          AND h.category = p_category
        GROUP BY h.template_id
      ) hist ON hist.template_id = t.id
      WHERE t.role = p_role
        AND t.category = p_category
        AND t.is_active = true
        AND t.milestone_days IS NULL
      ORDER BY hist.last_sent_at ASC NULLS FIRST, hist.last_id ASC NULLS FIRST, random()
      LIMIT 1;
    END IF;
  END IF;

  IF v_chosen.id IS NULL THEN
    RAISE EXCEPTION 'NO_NOTIFICATION_TEMPLATE_FOR_CATEGORY:%:%', p_role, p_category;
  END IF;

  INSERT INTO public.notification_message_history (user_id, category, template_id)
  VALUES (p_user_id, p_category, v_chosen.id);

  v_title := v_chosen.title_template;
  v_body  := v_chosen.body_template;

  v_count := CASE
    WHEN p_vars ? 'count' AND (p_vars->>'count') ~ '^[0-9]+$'
      THEN (p_vars->>'count')::integer
    ELSE 0
  END;
  v_student_count := CASE
    WHEN p_vars ? 'studentCount' AND (p_vars->>'studentCount') ~ '^[0-9]+$'
      THEN (p_vars->>'studentCount')::integer
    ELSE v_count
  END;
  v_student_name := coalesce(nullif(btrim(p_vars->>'studentName'), ''), 'طالبك');
  v_ach_name := coalesce(nullif(btrim(p_vars->>'achievementName'), ''), 'شارة جديدة');
  v_days := coalesce(nullif(btrim(p_vars->>'days'), ''), '');

  v_title := replace(v_title, '{count_recitations}', private.format_arabic_count(v_count, 'recitation'));
  v_title := replace(v_title, '{count_students_waiting}', private.format_arabic_count(v_student_count, 'student_waiting'));
  v_title := replace(v_title, '{count_students}', private.format_arabic_count(v_student_count, 'student'));
  v_title := replace(v_title, '{count}', v_count::text);
  v_title := replace(v_title, '{studentName}', v_student_name);
  v_title := replace(v_title, '{achievementName}', v_ach_name);
  v_title := replace(v_title, '{days}', v_days);

  v_body := replace(v_body, '{count_recitations}', private.format_arabic_count(v_count, 'recitation'));
  v_body := replace(v_body, '{count_students_waiting}', private.format_arabic_count(v_student_count, 'student_waiting'));
  v_body := replace(v_body, '{count_students}', private.format_arabic_count(v_student_count, 'student'));
  v_body := replace(v_body, '{count}', v_count::text);
  v_body := replace(v_body, '{studentName}', v_student_name);
  v_body := replace(v_body, '{achievementName}', v_ach_name);
  v_body := replace(v_body, '{days}', v_days);

  RETURN QUERY SELECT
    v_chosen.id,
    left(v_title, 120),
    left(v_body, 300);
END $$;

-- 7. Helper to serialize a notification_preferences row cleanly for Flutter.
CREATE OR REPLACE FUNCTION private.notification_preferences_to_json(
  p_row public.notification_preferences
) RETURNS jsonb
LANGUAGE sql IMMUTABLE SET search_path = public, pg_temp AS $$
  SELECT jsonb_build_object(
    'user_id', p_row.user_id,
    'timezone', p_row.timezone,
    'student_memorization_enabled', p_row.student_memorization_enabled,
    'student_memorization_time', to_char(p_row.student_memorization_time, 'HH24:MI'),
    'student_revision_enabled', p_row.student_revision_enabled,
    'student_revision_time', to_char(p_row.student_revision_time, 'HH24:MI'),
    'student_streak_warning_enabled', p_row.student_streak_warning_enabled,
    'student_streak_warning_time', to_char(p_row.student_streak_warning_time, 'HH24:MI'),
    'student_achievement_enabled', p_row.student_achievement_enabled,
    'teacher_evaluation_enabled', p_row.teacher_evaluation_enabled,
    'teacher_evaluation_time', to_char(p_row.teacher_evaluation_time, 'HH24:MI'),
    'teacher_reminder_days', to_jsonb(p_row.teacher_reminder_days),
    'teacher_pending_enabled', p_row.teacher_pending_enabled,
    'teacher_achievement_enabled', p_row.teacher_achievement_enabled,
    'updated_at', p_row.updated_at
  );
$$;

-- 8. RPC: Get caller's notification preferences (auto-provisions defaults on first read).
CREATE OR REPLACE FUNCTION public.rpc_get_notification_preferences()
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_row public.notification_preferences;
BEGIN
  IF v_uid IS NULL THEN
    RAISE insufficient_privilege USING MESSAGE = 'UNAUTHENTICATED';
  END IF;

  INSERT INTO public.notification_preferences (user_id)
  VALUES (v_uid)
  ON CONFLICT (user_id) DO NOTHING;

  SELECT * INTO v_row
  FROM public.notification_preferences
  WHERE user_id = v_uid;

  RETURN private.notification_preferences_to_json(v_row);
END $$;

-- 9. RPC: Update caller's notification preferences with strict validation.
CREATE OR REPLACE FUNCTION public.rpc_update_notification_preferences(
  p_patch jsonb
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  v_uid        uuid := auth.uid();
  v_row        public.notification_preferences;
  v_tz         text;
  v_days       smallint[];
  v_raw_time   text;
  v_mem_time   time;
  v_rev_time   time;
  v_strk_time  time;
  v_eval_time  time;
BEGIN
  IF v_uid IS NULL THEN
    RAISE insufficient_privilege USING MESSAGE = 'UNAUTHENTICATED';
  END IF;

  IF p_patch IS NULL OR jsonb_typeof(p_patch) <> 'object' THEN
    RAISE EXCEPTION 'INVALID_REQUEST' USING ERRCODE = '22023';
  END IF;

  INSERT INTO public.notification_preferences (user_id)
  VALUES (v_uid)
  ON CONFLICT (user_id) DO NOTHING;

  SELECT * INTO v_row
  FROM public.notification_preferences
  WHERE user_id = v_uid
  FOR UPDATE;

  -- Validate timezone against pg_timezone_names if provided.
  v_tz := v_row.timezone;
  IF p_patch ? 'timezone' THEN
    v_tz := btrim(coalesce(p_patch->>'timezone', ''));
    IF v_tz = '' OR NOT EXISTS (SELECT 1 FROM pg_timezone_names WHERE name = v_tz) THEN
      RAISE EXCEPTION 'INVALID_TIMEZONE' USING ERRCODE = '22023';
    END IF;
  END IF;

  -- Parse & validate HH:MM times if provided.
  v_mem_time := v_row.student_memorization_time;
  IF p_patch ? 'student_memorization_time' THEN
    v_raw_time := btrim(coalesce(p_patch->>'student_memorization_time', ''));
    IF v_raw_time !~ '^([01][0-9]|2[0-3]):[0-5][0-9](:[0-5][0-9])?$' THEN
      RAISE EXCEPTION 'INVALID_TIME' USING ERRCODE = '22023';
    END IF;
    v_mem_time := v_raw_time::time;
  END IF;

  v_rev_time := v_row.student_revision_time;
  IF p_patch ? 'student_revision_time' THEN
    v_raw_time := btrim(coalesce(p_patch->>'student_revision_time', ''));
    IF v_raw_time !~ '^([01][0-9]|2[0-3]):[0-5][0-9](:[0-5][0-9])?$' THEN
      RAISE EXCEPTION 'INVALID_TIME' USING ERRCODE = '22023';
    END IF;
    v_rev_time := v_raw_time::time;
  END IF;

  v_strk_time := v_row.student_streak_warning_time;
  IF p_patch ? 'student_streak_warning_time' THEN
    v_raw_time := btrim(coalesce(p_patch->>'student_streak_warning_time', ''));
    IF v_raw_time !~ '^([01][0-9]|2[0-3]):[0-5][0-9](:[0-5][0-9])?$' THEN
      RAISE EXCEPTION 'INVALID_TIME' USING ERRCODE = '22023';
    END IF;
    v_strk_time := v_raw_time::time;
  END IF;

  v_eval_time := v_row.teacher_evaluation_time;
  IF p_patch ? 'teacher_evaluation_time' THEN
    v_raw_time := btrim(coalesce(p_patch->>'teacher_evaluation_time', ''));
    IF v_raw_time !~ '^([01][0-9]|2[0-3]):[0-5][0-9](:[0-5][0-9])?$' THEN
      RAISE EXCEPTION 'INVALID_TIME' USING ERRCODE = '22023';
    END IF;
    v_eval_time := v_raw_time::time;
  END IF;

  -- Validate teacher_reminder_days (distinct integers in 0..6).
  v_days := v_row.teacher_reminder_days;
  IF p_patch ? 'teacher_reminder_days' THEN
    IF jsonb_typeof(p_patch->'teacher_reminder_days') <> 'array' THEN
      RAISE EXCEPTION 'INVALID_REMINDER_DAYS' USING ERRCODE = '22023';
    END IF;
    IF EXISTS (
      SELECT 1
      FROM jsonb_array_elements(p_patch->'teacher_reminder_days') AS elem
      WHERE jsonb_typeof(elem) <> 'number'
         OR (elem::text !~ '^[0-6]$')
    ) THEN
      RAISE EXCEPTION 'INVALID_REMINDER_DAYS' USING ERRCODE = '22023';
    END IF;
    SELECT coalesce(array_agg(DISTINCT (elem::text)::smallint ORDER BY (elem::text)::smallint), ARRAY[]::smallint[])
    INTO v_days
    FROM jsonb_array_elements(p_patch->'teacher_reminder_days') AS elem;
  END IF;

  UPDATE public.notification_preferences
  SET
    timezone                       = v_tz,
    student_memorization_enabled   = coalesce((p_patch->>'student_memorization_enabled')::boolean, student_memorization_enabled),
    student_memorization_time      = v_mem_time,
    student_revision_enabled       = coalesce((p_patch->>'student_revision_enabled')::boolean, student_revision_enabled),
    student_revision_time          = v_rev_time,
    student_streak_warning_enabled = coalesce((p_patch->>'student_streak_warning_enabled')::boolean, student_streak_warning_enabled),
    student_streak_warning_time    = v_strk_time,
    student_achievement_enabled    = coalesce((p_patch->>'student_achievement_enabled')::boolean, student_achievement_enabled),
    teacher_evaluation_enabled     = coalesce((p_patch->>'teacher_evaluation_enabled')::boolean, teacher_evaluation_enabled),
    teacher_evaluation_time        = v_eval_time,
    teacher_reminder_days          = v_days,
    teacher_pending_enabled        = coalesce((p_patch->>'teacher_pending_enabled')::boolean, teacher_pending_enabled),
    teacher_achievement_enabled    = coalesce((p_patch->>'teacher_achievement_enabled')::boolean, teacher_achievement_enabled),
    updated_at                     = now()
  WHERE user_id = v_uid
  RETURNING * INTO v_row;

  RETURN private.notification_preferences_to_json(v_row);
END $$;

-- 10. Update private.sync_streak_badges to use randomized Egyptian Arabic achievement pool
--     with dynamic {achievementName} and exact milestone_days, respecting student_achievement_enabled.
CREATE OR REPLACE FUNCTION private.sync_streak_badges(
  p_link_id    uuid,
  p_student_id uuid,
  p_teacher_id uuid
) RETURNS integer
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
DECLARE
  v_tz              text;
  v_today           date;
  v_streak_days     integer := 0;
  v_inserted_cnt    integer := 0;
  v_ach_enabled     boolean := true;
  v_rec             record;
  v_picked          record;
BEGIN
  IF p_link_id IS NULL OR p_student_id IS NULL OR p_teacher_id IS NULL THEN
    RETURN 0;
  END IF;

  SELECT coalesce(np.timezone, 'Africa/Cairo'),
         coalesce(np.student_achievement_enabled, true)
    INTO v_tz, v_ach_enabled
  FROM public.profiles p
  LEFT JOIN public.notification_preferences np ON np.user_id = p.id
  WHERE p.id = p_student_id;

  v_tz := coalesce(v_tz, 'Africa/Cairo');
  v_ach_enabled := coalesce(v_ach_enabled, true);
  v_today := (now() AT TIME ZONE v_tz)::date;

  WITH student_days AS (
    SELECT DISTINCT
      (s.submitted_at AT TIME ZONE v_tz)::date AS rec_date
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
    SELECT nu.id, bd.title_ar, bd.streak_threshold
    FROM newly_unlocked nu
    JOIN public.badge_definitions bd ON bd.code = nu.badge_code
  LOOP
    v_inserted_cnt := v_inserted_cnt + 1;
    IF v_ach_enabled THEN
      SELECT * INTO v_picked
      FROM private.pick_notification_message(
        p_student_id,
        'student',
        'student_achievement_streak',
        jsonb_build_object(
          'achievementName', v_rec.title_ar,
          'days', v_rec.streak_threshold::text
        ),
        v_rec.streak_threshold
      );
      INSERT INTO public.notifications (
        recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key
      ) VALUES (
        p_student_id,
        'badge_earned',
        v_picked.title_ar,
        v_picked.body_ar,
        'badge',
        v_rec.id,
        'badge_earned:' || v_rec.id
      ) ON CONFLICT (dedupe_key) DO NOTHING;
    END IF;
  END LOOP;

  RETURN v_inserted_cnt;
END $$;

-- 11. Update public.rpc_award_student_badge to use randomized teacher-award achievement pool
--     with dynamic {achievementName}, respecting student_achievement_enabled.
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
  v_uid         uuid := auth.uid();
  v_is_teacher  boolean;
  v_link_id     uuid;
  v_badge       public.badge_definitions;
  v_note        text;
  v_badge_id    uuid;
  v_earned_at   timestamptz;
  v_ach_enabled boolean := true;
  v_picked      record;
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

  SELECT coalesce(np.student_achievement_enabled, true) INTO v_ach_enabled
  FROM public.profiles p
  LEFT JOIN public.notification_preferences np ON np.user_id = p.id
  WHERE p.id = p_student_id;

  IF coalesce(v_ach_enabled, true) THEN
    SELECT * INTO v_picked
    FROM private.pick_notification_message(
      p_student_id,
      'student',
      'student_achievement_award',
      jsonb_build_object('achievementName', v_badge.title_ar),
      NULL
    );

    INSERT INTO public.notifications (
      recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key
    ) VALUES (
      p_student_id,
      'badge_earned',
      v_picked.title_ar,
      left(
        CASE WHEN v_note IS NOT NULL
          THEN v_picked.body_ar || ' — "' || v_note || '"'
          ELSE v_picked.body_ar
        END,
        300
      ),
      'badge',
      v_badge_id,
      'badge_earned:' || v_badge_id
    );
  END IF;

  RETURN jsonb_build_object(
    'badge_id', v_badge_id,
    'badge_code', v_badge.code,
    'title_ar', v_badge.title_ar,
    'note_ar', v_note,
    'earned_at', v_earned_at
  );
END $$;

-- 12. Update private.save_evaluation (preserving 100% of 0022 rich copy) to emit
--     teacher_achievement ONLY when the teacher completes all remaining pending evaluations.
CREATE OR REPLACE FUNCTION private.save_evaluation(
  p_submission_id uuid, p_evaluation_id uuid, p_expected_version integer,
  p_outcome text, p_mem_score numeric, p_tajweed_score numeric,
  p_fluency_score numeric, p_accuracy_score numeric, p_general_notes text, p_timestamp_notes jsonb,
  p_feedback_intent_id uuid DEFAULT NULL, p_remove_feedback_audio boolean DEFAULT false
) RETURNS jsonb LANGUAGE plpgsql SET search_path = public, pg_temp AS $$
DECLARE
  editing boolean := p_evaluation_id IS NOT NULL;
  s public.recitation_submissions := private.lock_review_submission(p_submission_id);
  e public.recitation_evaluations;
  fb public.feedback_upload_intents;
  previous_outcome text;
  score numeric;
  note record;
  event_type text;
  portion_label text;
  type_label text;
  next_fb_path text;
  next_fb_size integer;
  next_fb_dur integer;
  next_fb_status text;
  next_fb_expires timestamptz;
  v_remaining_pending integer;
  v_teacher_tz text;
  v_teacher_ach_enabled boolean;
  v_teacher_local_date date;
  v_teacher_picked record;
BEGIN
  SELECT * INTO e FROM public.recitation_evaluations WHERE submission_id = s.id FOR UPDATE;
  IF FOUND AND (e.teacher_id <> s.teacher_id OR e.student_id <> s.student_id) THEN
    RAISE insufficient_privilege USING MESSAGE = 'FORBIDDEN';
  END IF;
  previous_outcome := e.recitation_outcome;
  IF editing THEN
    IF e.id IS DISTINCT FROM p_evaluation_id OR e.status <> 'published' OR s.status <> 'evaluated' THEN
      RAISE EXCEPTION 'INVALID_STATE';
    END IF;
    IF p_expected_version IS DISTINCT FROM e.edit_version THEN
      RAISE EXCEPTION 'VERSION_CONFLICT';
    END IF;
  ELSIF s.status = 'evaluated' AND e.status = 'published' THEN
    RETURN jsonb_build_object('evaluation_id', e.id, 'edit_version', e.edit_version,
      'published_at', e.published_at, 'audio_expires_at', s.audio_expires_at);
  ELSIF s.submission_mode <> 'audio_recording'
      OR s.status NOT IN ('submitted','in_review') OR s.audio_status <> 'available'
      OR s.audio_expires_at <= now() OR e.status = 'published' THEN
    RAISE EXCEPTION 'INVALID_STATE';
  END IF;

  IF p_outcome IS NULL OR p_outcome NOT IN ('اجتاز','يُعاد') THEN
    RAISE EXCEPTION 'INVALID_OUTCOME';
  END IF;
  IF num_nonnulls(p_mem_score,p_tajweed_score,p_fluency_score,p_accuracy_score) NOT IN (0,4)
    OR EXISTS (SELECT FROM unnest(ARRAY[p_mem_score,p_tajweed_score,p_fluency_score,p_accuracy_score]) AS scores(value)
       WHERE value NOT BETWEEN 0 AND 10 OR value <> round(value,1)) THEN
    RAISE EXCEPTION 'INVALID_SCORES';
  END IF;
  score := round((p_mem_score+p_tajweed_score+p_fluency_score+p_accuracy_score)/4.0,1);
  IF char_length(p_general_notes) > 2000 THEN
    RAISE EXCEPTION 'INVALID_GENERAL_NOTES';
  END IF;
  IF jsonb_typeof(p_timestamp_notes) IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'INVALID_TIMESTAMP_NOTE';
  END IF;

  IF s.submission_mode = 'live_call'
    AND (p_feedback_intent_id IS NOT NULL OR coalesce(p_remove_feedback_audio, false)) THEN
    RAISE EXCEPTION 'INVALID_FEEDBACK_AUDIO';
  END IF;

  next_fb_path := e.feedback_audio_storage_path;
  next_fb_size := e.feedback_audio_size_bytes;
  next_fb_dur := e.feedback_audio_duration_sec;
  next_fb_status := coalesce(e.feedback_audio_status, 'none');
  next_fb_expires := e.feedback_audio_expires_at;

  IF p_feedback_intent_id IS NOT NULL THEN
    SELECT * INTO fb FROM public.feedback_upload_intents
    WHERE client_feedback_id = p_feedback_intent_id
      AND teacher_id = s.teacher_id
      AND submission_id = s.id
      AND status = 'verified'
      AND expires_at > now()
    FOR UPDATE;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'INVALID_FEEDBACK_AUDIO';
    END IF;
    IF e.feedback_audio_storage_path IS NOT NULL
      AND e.feedback_audio_storage_path IS DISTINCT FROM fb.storage_path THEN
      INSERT INTO private.audio_deletions(path) VALUES (e.feedback_audio_storage_path)
        ON CONFLICT (path) DO NOTHING;
    END IF;
    next_fb_path := fb.storage_path;
    next_fb_size := fb.expected_size_bytes;
    next_fb_dur := fb.duration_sec;
    next_fb_status := 'available';
    next_fb_expires := now() + interval '14 days';
    UPDATE public.feedback_upload_intents SET status = 'attached'
      WHERE client_feedback_id = fb.client_feedback_id;
  ELSIF coalesce(p_remove_feedback_audio, false) THEN
    IF e.feedback_audio_storage_path IS NOT NULL THEN
      INSERT INTO private.audio_deletions(path) VALUES (e.feedback_audio_storage_path)
        ON CONFLICT (path) DO NOTHING;
    END IF;
    next_fb_path := NULL;
    next_fb_size := NULL;
    next_fb_dur := NULL;
    next_fb_status := 'none';
    next_fb_expires := NULL;
  END IF;

  INSERT INTO public.recitation_evaluations AS existing (
    submission_id, teacher_id, student_id, status, recitation_outcome,
    memorization_score, tajweed_score, fluency_score, accuracy_score, final_score,
    general_notes, edit_version, published_at,
    feedback_audio_storage_path, feedback_audio_size_bytes,
    feedback_audio_duration_sec, feedback_audio_status, feedback_audio_expires_at
  ) VALUES (
    s.id, s.teacher_id, s.student_id, 'published', p_outcome,
    p_mem_score, p_tajweed_score, p_fluency_score, p_accuracy_score, score,
    p_general_notes, 1, now(),
    next_fb_path, next_fb_size, next_fb_dur, next_fb_status, next_fb_expires
  ) ON CONFLICT (submission_id) DO UPDATE SET
    status = 'published', recitation_outcome = p_outcome,
    memorization_score = p_mem_score, tajweed_score = p_tajweed_score,
    fluency_score = p_fluency_score, accuracy_score = p_accuracy_score,
    final_score = score, general_notes = p_general_notes, updated_at = now(),
    edit_version = CASE WHEN editing THEN existing.edit_version + 1 ELSE 1 END,
    published_at = CASE WHEN editing THEN existing.published_at ELSE now() END,
    edited_at = CASE WHEN editing THEN now() END,
    feedback_audio_storage_path = next_fb_path,
    feedback_audio_size_bytes = next_fb_size,
    feedback_audio_duration_sec = next_fb_dur,
    feedback_audio_status = next_fb_status,
    feedback_audio_expires_at = next_fb_expires
  RETURNING * INTO e;

  DELETE FROM public.evaluation_timestamp_notes WHERE evaluation_id = e.id;
  BEGIN
    FOR note IN SELECT * FROM jsonb_to_recordset(p_timestamp_notes)
      AS n(timestamp_ms integer, note_text text, surah_id smallint, ayah_number smallint, category text)
    LOOP
      IF (s.submission_mode = 'live_call' AND note.timestamp_ms IS NOT NULL)
        OR (s.submission_mode = 'audio_recording' AND (
          note.timestamp_ms IS NULL OR note.timestamp_ms NOT BETWEEN 0 AND s.audio_duration_sec * 1000
        ))
        OR note.note_text IS NULL OR char_length(trim(note.note_text)) NOT BETWEEN 1 AND 500
        OR note.category NOT IN ('تجويد','حفظ','طلاقة','تشكيل','عام')
        OR ((note.surah_id IS NOT NULL OR note.ayah_number IS NOT NULL) AND NOT EXISTS (
          SELECT FROM public.recitation_submission_segments seg WHERE seg.submission_id = s.id
            AND seg.surah_id = note.surah_id AND note.ayah_number BETWEEN seg.from_ayah AND seg.to_ayah
        )) THEN
        RAISE EXCEPTION 'INVALID_TIMESTAMP_NOTE';
      END IF;
      INSERT INTO public.evaluation_timestamp_notes
        (evaluation_id, timestamp_ms, note_text, surah_id, ayah_number, category)
        VALUES (e.id, note.timestamp_ms, trim(note.note_text), note.surah_id, note.ayah_number, note.category);
    END LOOP;
  EXCEPTION WHEN data_exception OR check_violation THEN
    RAISE EXCEPTION 'INVALID_TIMESTAMP_NOTE';
  END;

  IF NOT editing THEN
    UPDATE public.recitation_submissions SET status = 'evaluated', evaluated_at = now(),
      updated_at = now(), audio_expires_at = now() + interval '14 days'
      WHERE id = s.id RETURNING * INTO s;
  END IF;

  IF s.assignment_id IS NOT NULL AND (NOT editing OR previous_outcome IS DISTINCT FROM p_outcome) THEN
    UPDATE public.recitation_assignments a SET updated_at = now(),
      status = CASE WHEN p_outcome = 'اجتاز' THEN 'completed' ELSE 'needs_repeat' END
      WHERE a.id = s.assignment_id AND a.link_id = s.link_id
        AND a.student_id = s.student_id AND a.teacher_id = s.teacher_id
        AND ((NOT editing AND a.status = 'submitted') OR (editing AND a.status IN ('completed','needs_repeat')))
        AND NOT EXISTS (
          SELECT FROM public.recitation_submissions newer WHERE newer.assignment_id = a.id
            AND newer.status IN ('submitted','in_review','evaluated')
            AND (newer.attempt_number,newer.submitted_at) > (s.attempt_number,s.submitted_at)
        );
  END IF;

  portion_label := coalesce(nullif(btrim(s.portion_label_ar), ''), 'تلاوتك');
  type_label := private.recitation_type_ar(s.recitation_type);
  event_type := CASE WHEN editing THEN 'evaluation_edited'
    WHEN p_outcome = 'اجتاز' THEN 'evaluation_published' ELSE 'retake_requested' END;
  INSERT INTO public.notifications (recipient_id,type,title_ar,body_ar,entity_type,entity_id,dedupe_key)
    VALUES (
      s.student_id,
      event_type,
      CASE
        WHEN editing THEN left('تم تعديل تقييم ' || portion_label, 120)
        WHEN p_outcome = 'اجتاز' THEN left('تم نشر تقييم ' || portion_label, 120)
        ELSE left('مطلوب إعادة تسميع ' || portion_label, 120)
      END,
      CASE
        WHEN editing THEN
          left('قام معلمك بتحديث تقييم ' || type_label || ' (' || portion_label || '). افتح للاطلاع على التعديلات.', 300)
        WHEN p_outcome = 'اجتاز' THEN
          left(
            'تم تقييم ' || type_label || ' (' || portion_label || '). ' ||
            CASE WHEN next_fb_status = 'available'
              THEN 'افتح للاطلاع على التفاصيل والاستماع لملاحظة المعلم الصوتية.'
              ELSE 'افتح للاطلاع على التفاصيل.'
            END,
            300
          )
        ELSE
          left(
            'طلب معلمك إعادة تسميع ' || portion_label || '. ' ||
            CASE WHEN next_fb_status = 'available'
              THEN 'افتح للاطلاع على الملاحظات والاستماع لملاحظة المعلم الصوتية.'
              ELSE 'افتح للاطلاع على الملاحظات.'
            END,
            300
          )
      END,
      'evaluation',
      e.id,
      event_type || ':' || e.id || ':' || e.edit_version
    );

  -- Teacher Achievement Notification: fire ONLY when a newly published evaluation
  -- brings this teacher's remaining eligible pending evaluations to 0 (max 1/day).
  IF NOT editing THEN
    SELECT COUNT(*)::int INTO v_remaining_pending
    FROM public.recitation_submissions ps
    JOIN public.teacher_student_links pl
      ON pl.id = ps.link_id AND pl.status = 'active'
    WHERE ps.teacher_id = s.teacher_id
      AND ps.status IN ('submitted', 'in_review')
      AND ps.audio_status = 'available';

    IF v_remaining_pending = 0 THEN
      SELECT coalesce(np.timezone, 'Africa/Cairo'),
             coalesce(np.teacher_achievement_enabled, true)
        INTO v_teacher_tz, v_teacher_ach_enabled
      FROM public.profiles p
      LEFT JOIN public.notification_preferences np ON np.user_id = p.id
      WHERE p.id = s.teacher_id;

      IF coalesce(v_teacher_ach_enabled, true) THEN
        v_teacher_local_date := (now() AT TIME ZONE coalesce(v_teacher_tz, 'Africa/Cairo'))::date;
        IF NOT EXISTS (
          SELECT 1 FROM public.notifications n
          WHERE n.dedupe_key = 'smart:t_ach:' || s.teacher_id || ':' || v_teacher_local_date
        ) THEN
          SELECT * INTO v_teacher_picked
          FROM private.pick_notification_message(
            s.teacher_id,
            'teacher',
            'teacher_achievement',
            '{}'::jsonb,
            NULL
          );
          INSERT INTO public.notifications (
            recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key
          ) VALUES (
            s.teacher_id,
            'teacher_achievement',
            v_teacher_picked.title_ar,
            v_teacher_picked.body_ar,
            'system',
            NULL,
            'smart:t_ach:' || s.teacher_id || ':' || v_teacher_local_date
          ) ON CONFLICT (dedupe_key) DO NOTHING;
        END IF;
      END IF;
    END IF;
  END IF;

  IF editing THEN
    RETURN jsonb_build_object('evaluation_id',e.id,'edit_version',e.edit_version,'edited_at',e.edited_at);
  END IF;
  RETURN jsonb_build_object('evaluation_id',e.id,'edit_version',e.edit_version,
    'published_at',e.published_at,'audio_expires_at',s.audio_expires_at);
END;
$$;

-- 13. Time-window helper: checks if local_time falls in [target, target + 15 min) with midnight wrap.
CREATE OR REPLACE FUNCTION private.is_in_reminder_window(
  p_local_time  time,
  p_target_time time,
  p_window_mins integer DEFAULT 15
) RETURNS boolean
LANGUAGE plpgsql IMMUTABLE SET search_path = public, pg_temp AS $$
DECLARE
  v_now_sec    integer := extract(epoch FROM p_local_time)::integer;
  v_target_sec integer := extract(epoch FROM p_target_time)::integer;
  v_diff       integer;
BEGIN
  v_diff := (v_now_sec - v_target_sec + 86400) % 86400;
  RETURN v_diff >= 0 AND v_diff < (p_window_mins * 60);
END $$;

-- 14. Smart Notification Scheduler (runs every 15 minutes via pg_cron; deterministic p_now for tests).
CREATE OR REPLACE FUNCTION private.run_smart_notification_reminders(
  p_now timestamptz DEFAULT now()
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  u                    record;
  v_tz                 text;
  v_local_ts           timestamp;
  v_local_date         date;
  v_local_time         time;
  v_local_dow          smallint;
  v_dedupe             text;
  v_picked             record;
  v_has_active_link    boolean;
  v_done_today         boolean;
  v_streak_at_risk     boolean;
  v_pending_subs       integer;
  v_pending_students   integer;
  v_oldest_pending     timestamptz;
  v_sent_mem           integer := 0;
  v_sent_rev           integer := 0;
  v_sent_streak        integer := 0;
  v_sent_t_eval        integer := 0;
  v_sent_t_pending     integer := 0;
BEGIN
  FOR u IN
    SELECT
      p.id AS user_id,
      p.is_student,
      p.is_teacher,
      coalesce(np.timezone, 'Africa/Cairo') AS timezone,
      coalesce(np.student_memorization_enabled, true) AS student_memorization_enabled,
      coalesce(np.student_memorization_time, '18:00:00'::time) AS student_memorization_time,
      coalesce(np.student_revision_enabled, true) AS student_revision_enabled,
      coalesce(np.student_revision_time, '20:00:00'::time) AS student_revision_time,
      coalesce(np.student_streak_warning_enabled, true) AS student_streak_warning_enabled,
      coalesce(np.student_streak_warning_time, '21:00:00'::time) AS student_streak_warning_time,
      coalesce(np.teacher_evaluation_enabled, true) AS teacher_evaluation_enabled,
      coalesce(np.teacher_evaluation_time, '19:00:00'::time) AS teacher_evaluation_time,
      coalesce(np.teacher_reminder_days, ARRAY[0,1,2,3,4,5,6]::smallint[]) AS teacher_reminder_days,
      coalesce(np.teacher_pending_enabled, true) AS teacher_pending_enabled
    FROM public.profiles p
    LEFT JOIN public.notification_preferences np ON np.user_id = p.id
    WHERE p.is_student OR p.is_teacher
  LOOP
    v_tz := u.timezone;
    IF NOT EXISTS (SELECT 1 FROM pg_timezone_names WHERE name = v_tz) THEN
      v_tz := 'Africa/Cairo';
    END IF;
    v_local_ts   := p_now AT TIME ZONE v_tz;
    v_local_date := v_local_ts::date;
    v_local_time := v_local_ts::time;
    v_local_dow  := extract(dow FROM v_local_ts)::smallint;

    -- ================= STUDENT REMINDERS =================
    IF u.is_student THEN
      SELECT EXISTS (
        SELECT 1 FROM public.teacher_student_links l
        WHERE l.student_id = u.user_id AND l.status = 'active'
      ) INTO v_has_active_link;

      IF v_has_active_link THEN
        -- A. Memorization Reminder
        IF u.student_memorization_enabled
          AND private.is_in_reminder_window(v_local_time, u.student_memorization_time, 15) THEN
          v_dedupe := 'smart:mem:' || u.user_id || ':' || v_local_date;
          IF NOT EXISTS (SELECT 1 FROM public.notifications WHERE dedupe_key = v_dedupe) THEN
            SELECT EXISTS (
              SELECT 1 FROM public.recitation_submissions s
              WHERE s.student_id = u.user_id
                AND s.recitation_type = 'new_memorization'
                AND s.status NOT IN ('withdrawn', 'cancelled')
                AND (s.submitted_at AT TIME ZONE v_tz)::date = v_local_date
            ) INTO v_done_today;

            IF NOT v_done_today THEN
              SELECT * INTO v_picked
              FROM private.pick_notification_message(u.user_id, 'student', 'memorization_reminder');
              INSERT INTO public.notifications (
                recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key
              ) VALUES (
                u.user_id, 'memorization_reminder', v_picked.title_ar, v_picked.body_ar,
                'system', NULL, v_dedupe
              ) ON CONFLICT (dedupe_key) DO NOTHING;
              v_sent_mem := v_sent_mem + 1;
            END IF;
          END IF;
        END IF;

        -- B. Revision Reminder
        IF u.student_revision_enabled
          AND private.is_in_reminder_window(v_local_time, u.student_revision_time, 15) THEN
          v_dedupe := 'smart:rev:' || u.user_id || ':' || v_local_date;
          IF NOT EXISTS (SELECT 1 FROM public.notifications WHERE dedupe_key = v_dedupe) THEN
            SELECT EXISTS (
              SELECT 1 FROM public.recitation_submissions s
              WHERE s.student_id = u.user_id
                AND s.recitation_type = 'revision'
                AND s.status NOT IN ('withdrawn', 'cancelled')
                AND (s.submitted_at AT TIME ZONE v_tz)::date = v_local_date
            ) INTO v_done_today;

            IF NOT v_done_today THEN
              SELECT * INTO v_picked
              FROM private.pick_notification_message(u.user_id, 'student', 'revision_reminder');
              INSERT INTO public.notifications (
                recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key
              ) VALUES (
                u.user_id, 'revision_reminder', v_picked.title_ar, v_picked.body_ar,
                'system', NULL, v_dedupe
              ) ON CONFLICT (dedupe_key) DO NOTHING;
              v_sent_rev := v_sent_rev + 1;
            END IF;
          END IF;
        END IF;

        -- C. Streak Protection Reminder (ONLY when streak >= 1 ending yesterday AND zero activity today)
        IF u.student_streak_warning_enabled
          AND private.is_in_reminder_window(v_local_time, u.student_streak_warning_time, 15) THEN
          v_dedupe := 'smart:streak:' || u.user_id || ':' || v_local_date;
          IF NOT EXISTS (SELECT 1 FROM public.notifications WHERE dedupe_key = v_dedupe) THEN
            WITH student_days AS (
              SELECT DISTINCT (s.submitted_at AT TIME ZONE v_tz)::date AS rec_date
              FROM public.recitation_submissions s
              JOIN public.teacher_student_links l
                ON l.id = s.link_id AND l.status = 'active'
              WHERE s.student_id = u.user_id
                AND s.status NOT IN ('withdrawn', 'cancelled')
            )
            SELECT (
              EXISTS (SELECT 1 FROM student_days WHERE rec_date = v_local_date - 1)
              AND NOT EXISTS (SELECT 1 FROM student_days WHERE rec_date = v_local_date)
            ) INTO v_streak_at_risk;

            IF coalesce(v_streak_at_risk, false) THEN
              SELECT * INTO v_picked
              FROM private.pick_notification_message(u.user_id, 'student', 'streak_warning');
              INSERT INTO public.notifications (
                recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key
              ) VALUES (
                u.user_id, 'streak_warning', v_picked.title_ar, v_picked.body_ar,
                'system', NULL, v_dedupe
              ) ON CONFLICT (dedupe_key) DO NOTHING;
              v_sent_streak := v_sent_streak + 1;
            END IF;
          END IF;
        END IF;
      END IF;
    END IF;

    -- ================= TEACHER REMINDERS =================
    IF u.is_teacher
      AND (u.teacher_evaluation_enabled OR u.teacher_pending_enabled)
      AND v_local_dow = ANY(u.teacher_reminder_days)
      AND private.is_in_reminder_window(v_local_time, u.teacher_evaluation_time, 15) THEN

      v_dedupe := 'smart:t_rem:' || u.user_id || ':' || v_local_date;
      IF NOT EXISTS (SELECT 1 FROM public.notifications WHERE dedupe_key = v_dedupe) THEN
        -- Real pending-evaluation check scoped strictly to this teacher's active links.
        SELECT
          COUNT(*)::int,
          COUNT(DISTINCT s.student_id)::int,
          MIN(s.submitted_at)
        INTO v_pending_subs, v_pending_students, v_oldest_pending
        FROM public.recitation_submissions s
        JOIN public.teacher_student_links l
          ON l.id = s.link_id AND l.status = 'active'
        WHERE s.teacher_id = u.user_id
          AND s.status IN ('submitted', 'in_review')
          AND s.audio_status = 'available';

        IF v_pending_subs > 0 THEN
          -- Never double-notify at the same slot: send teacher_pending_reminder with real {count}
          -- when pending notifications are enabled and (count >= 2 OR overdue >= 24h OR eval reminder off);
          -- otherwise send teacher_evaluation_reminder.
          IF u.teacher_pending_enabled AND (
            NOT u.teacher_evaluation_enabled
            OR v_pending_subs >= 2
            OR v_oldest_pending <= p_now - interval '24 hours'
          ) THEN
            SELECT * INTO v_picked
            FROM private.pick_notification_message(
              u.user_id,
              'teacher',
              'teacher_pending_reminder',
              jsonb_build_object(
                'count', v_pending_subs,
                'studentCount', v_pending_students
              )
            );
            INSERT INTO public.notifications (
              recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key
            ) VALUES (
              u.user_id, 'teacher_pending_reminder', v_picked.title_ar, v_picked.body_ar,
              'system', NULL, v_dedupe
            ) ON CONFLICT (dedupe_key) DO NOTHING;
            v_sent_t_pending := v_sent_t_pending + 1;
          ELSIF u.teacher_evaluation_enabled THEN
            SELECT * INTO v_picked
            FROM private.pick_notification_message(
              u.user_id,
              'teacher',
              'teacher_evaluation_reminder'
            );
            INSERT INTO public.notifications (
              recipient_id, type, title_ar, body_ar, entity_type, entity_id, dedupe_key
            ) VALUES (
              u.user_id, 'teacher_evaluation_reminder', v_picked.title_ar, v_picked.body_ar,
              'system', NULL, v_dedupe
            ) ON CONFLICT (dedupe_key) DO NOTHING;
            v_sent_t_eval := v_sent_t_eval + 1;
          END IF;
        END IF;
      END IF;
    END IF;
  END LOOP;

  RETURN jsonb_build_object(
    'memorization_sent', v_sent_mem,
    'revision_sent', v_sent_rev,
    'streak_sent', v_sent_streak,
    'teacher_eval_sent', v_sent_t_eval,
    'teacher_pending_sent', v_sent_t_pending
  );
END $$;

-- 15. Extend weekly pruning in private.prune_ops_logs to keep notification_message_history bounded.
CREATE OR REPLACE FUNCTION private.prune_ops_logs() RETURNS void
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
  -- Keep at least the last 10 entries per (user_id, category) and drop older history > 90 days.
  DELETE FROM public.notification_message_history h
    WHERE h.sent_at < now() - interval '90 days'
      AND h.id NOT IN (
        SELECT ranked.id FROM (
          SELECT id, ROW_NUMBER() OVER (PARTITION BY user_id, category ORDER BY sent_at DESC, id DESC) AS rn
          FROM public.notification_message_history
        ) ranked
        WHERE ranked.rn <= 10
      );
END $$;

-- 16. Strict privilege hardening on all new & updated functions.
REVOKE ALL ON FUNCTION
  private.format_arabic_count(integer, text),
  private.pick_notification_message(uuid, text, text, jsonb, smallint),
  private.notification_preferences_to_json(public.notification_preferences),
  private.is_in_reminder_window(time, time, integer),
  private.run_smart_notification_reminders(timestamptz),
  private.sync_streak_badges(uuid, uuid, uuid),
  private.save_evaluation(uuid, uuid, integer, text, numeric, numeric, numeric, numeric, text, jsonb, uuid, boolean),
  private.prune_ops_logs()
  FROM PUBLIC, anon, authenticated, service_role;

REVOKE ALL ON FUNCTION
  public.rpc_get_notification_preferences(),
  public.rpc_update_notification_preferences(jsonb),
  public.rpc_award_student_badge(uuid, text, text)
  FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION
  public.rpc_get_notification_preferences(),
  public.rpc_update_notification_preferences(jsonb),
  public.rpc_award_student_badge(uuid, text, text)
  TO authenticated;

-- 17. Schedule pg_cron job every 15 minutes (guarded cleanly if pg_cron absent).
DO $$
DECLARE
  existing_id bigint;
BEGIN
  IF to_regnamespace('cron') IS NOT NULL THEN
    SELECT jobid INTO existing_id FROM cron.job WHERE jobname = 'samma3ly-smart-reminders';
    IF existing_id IS NOT NULL THEN
      PERFORM cron.unschedule(existing_id);
    END IF;
    PERFORM cron.schedule(
      'samma3ly-smart-reminders',
      '*/15 * * * *',
      'SELECT private.run_smart_notification_reminders();'
    );
  END IF;
END $$;
