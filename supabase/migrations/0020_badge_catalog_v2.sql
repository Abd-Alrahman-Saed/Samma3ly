-- Part 5 Badge Catalog v2: Updated Streak Badge titles/icons + 12 Teacher Award badges.
-- Preserves all 6 original streak_* and 6 original award_* codes (zero FK breakage
-- for any previously earned student_badges rows) and adds 6 new teacher_award codes.

INSERT INTO public.badge_definitions
  (code, kind, title_ar, description_ar, icon_key, streak_threshold, sort_order)
VALUES
  -- 6 Streak Milestones (3, 7, 14, 30, 60, 100 days)
  ('streak_3',   'streak', 'ولّع البداية',  'أتممت 3 أيام متتالية من التسميع والمواظبة.',       'flame',  3,   1),
  ('streak_7',   'streak', 'ابن الهمة',     'حافظت على وردك اليومي 7 أيام متتالية.',           'zap',    7,   2),
  ('streak_14',  'streak', 'صنديد',         'ثبات رائع لمدة 14 يوماً متتالياً.',               'shield', 14,  3),
  ('streak_30',  'streak', 'ضرغام',         'مواظبة مستمرة لمدة 30 يوماً متتالياً.',           'crown',  30,  4),
  ('streak_60',  'streak', 'فارس الثبات',   'إنجاز مميز بـ 60 يوماً متتالياً من التسميع.',     'swords', 60,  5),
  ('streak_100', 'streak', 'أسطورة الحلقة', '100 يوم متتالي من المداومة على كتاب الله.',        'trophy', 100, 6),

  -- 12 Teacher Awards
  ('award_recitation_beast',        'teacher_award', 'وحش التلاوة',  'التميز في التلاوة',       'mic',             NULL, 11),
  ('award_tajweed_master',          'teacher_award', 'ملك التجويد',  'إتقان التجويد',           'crown',           NULL, 12),
  ('award_memorization_excellence', 'teacher_award', 'أسد التسميع',  'التميز في التسميع',       'shield',          NULL, 13),
  ('award_circle_joker',            'teacher_award', 'جوكر الحلقة',  'التميز في جوانب متعددة',  'star',            NULL, 14),
  ('award_star_of_week',            'teacher_award', 'نجم الحلقة',   'المشاركة والتفاعل',       'sparkles',        NULL, 15),
  ('award_best_revision',           'teacher_award', 'صاحب النقلة',  'تطور ملحوظ',              'trending-up',     NULL, 16),
  ('award_role_model',              'teacher_award', 'قدوة الدفعة',  'حسن الخلق',               'award',           NULL, 17),
  ('award_perseverance',            'teacher_award', 'صاحب العزيمة', 'الاجتهاد',                'flame',           NULL, 18),
  ('award_hidden_gem',              'teacher_award', 'الكنز المخفي', 'اكتشاف موهبة',            'gem',             NULL, 19),
  ('award_teacher_honor',           'teacher_award', 'فارس القرآن',  'التميز العام',            'trophy',          NULL, 20),
  ('award_impact_maker',            'teacher_award', 'صانع الأثر',   'مساعدة الزملاء',          'heart-handshake', NULL, 21),
  ('award_go_getter',               'teacher_award', 'الهمّام',      'المبادرة والاجتهاد',      'zap',             NULL, 22)
ON CONFLICT (code) DO UPDATE SET
  title_ar         = EXCLUDED.title_ar,
  description_ar   = EXCLUDED.description_ar,
  icon_key         = EXCLUDED.icon_key,
  streak_threshold = EXCLUDED.streak_threshold,
  sort_order       = EXCLUDED.sort_order;
