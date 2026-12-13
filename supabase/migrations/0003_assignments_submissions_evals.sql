CREATE TABLE public.recitation_assignments (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  link_id          uuid NOT NULL REFERENCES public.teacher_student_links(id) ON DELETE CASCADE,
  teacher_id       uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  student_id       uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  recitation_type  text NOT NULL CHECK (recitation_type IN ('new_memorization', 'revision')),
  selection_mode   text NOT NULL CHECK (selection_mode IN ('surah_ayah', 'full_surah', 'page_range', 'juz_quarter')),
  from_page        smallint NULL CHECK (from_page IS NULL OR from_page BETWEEN 1 AND 604),
  to_page          smallint NULL CHECK (to_page IS NULL OR (to_page BETWEEN 1 AND 604 AND to_page >= from_page)),
  juz_number       smallint NULL CHECK (juz_number IS NULL OR juz_number BETWEEN 1 AND 30),
  from_quarter     smallint NULL CHECK (from_quarter IS NULL OR from_quarter BETWEEN 1 AND 8),
  to_quarter       smallint NULL CHECK (to_quarter IS NULL OR (to_quarter BETWEEN 1 AND 8 AND to_quarter >= from_quarter)),
  portion_label_ar text NOT NULL CHECK (char_length(portion_label_ar) BETWEEN 1 AND 200),
  instructions     text NULL CHECK (instructions IS NULL OR char_length(instructions) <= 500),
  due_date         date NULL,
  status           text NOT NULL DEFAULT 'assigned'
                     CHECK (status IN ('assigned', 'submitted', 'needs_repeat', 'completed', 'cancelled')),
  created_at       timestamptz NOT NULL DEFAULT now(),
  updated_at       timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_assignment_no_self CHECK (teacher_id <> student_id)
);
CREATE INDEX idx_assignments_student_status ON public.recitation_assignments (student_id, status, due_date ASC NULLS LAST, created_at DESC);
CREATE INDEX idx_assignments_teacher_status ON public.recitation_assignments (teacher_id, status, created_at DESC);

CREATE TABLE public.recitation_assignment_segments (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  assignment_id  uuid NOT NULL REFERENCES public.recitation_assignments(id) ON DELETE CASCADE,
  segment_order  smallint NOT NULL CHECK (segment_order >= 1),
  surah_id       smallint NOT NULL REFERENCES public.surahs(id),
  from_ayah      smallint NOT NULL CHECK (from_ayah >= 1),
  to_ayah        smallint NOT NULL CHECK (to_ayah >= from_ayah),
  is_full_surah  boolean NOT NULL DEFAULT false,
  UNIQUE (assignment_id, segment_order)
);

-- Staging table for 2-phase atomic upload & 24h orphan cleanup (ADR-007)
CREATE TABLE public.upload_intents (
  client_submission_id uuid PRIMARY KEY,
  student_id           uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  teacher_id           uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  link_id              uuid NOT NULL REFERENCES public.teacher_student_links(id) ON DELETE CASCADE,
  storage_path         text NOT NULL UNIQUE,
  expected_size_bytes  integer NOT NULL CHECK (expected_size_bytes BETWEEN 1 AND 10485760),
  duration_sec         integer NOT NULL CHECK (duration_sec BETWEEN 2 AND 900),
  metadata_json        jsonb NOT NULL,
  status               text NOT NULL DEFAULT 'uploading' CHECK (status IN ('uploading', 'completed', 'expired', 'failed')),
  created_at           timestamptz NOT NULL DEFAULT now(),
  expires_at           timestamptz NOT NULL DEFAULT (now() + interval '24 hours'),
  CONSTRAINT chk_intent_no_self CHECK (teacher_id <> student_id)
);
CREATE INDEX idx_upload_intents_orphan ON public.upload_intents (status, expires_at) WHERE status = 'uploading';

CREATE TABLE public.recitation_submissions (
  id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  client_submission_id uuid NOT NULL UNIQUE,
  link_id              uuid NOT NULL REFERENCES public.teacher_student_links(id) ON DELETE CASCADE,
  teacher_id           uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  student_id           uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  assignment_id        uuid NULL REFERENCES public.recitation_assignments(id) ON DELETE SET NULL,
  parent_submission_id uuid NULL REFERENCES public.recitation_submissions(id) ON DELETE SET NULL,
  attempt_number       smallint NOT NULL DEFAULT 1 CHECK (attempt_number >= 1),
  recitation_type      text NOT NULL CHECK (recitation_type IN ('new_memorization', 'revision')),
  selection_mode       text NOT NULL CHECK (selection_mode IN ('surah_ayah', 'full_surah', 'page_range', 'juz_quarter')),
  from_page            smallint NULL CHECK (from_page IS NULL OR from_page BETWEEN 1 AND 604),
  to_page              smallint NULL CHECK (to_page IS NULL OR (to_page BETWEEN 1 AND 604 AND to_page >= from_page)),
  juz_number           smallint NULL CHECK (juz_number IS NULL OR juz_number BETWEEN 1 AND 30),
  from_quarter         smallint NULL CHECK (from_quarter IS NULL OR from_quarter BETWEEN 1 AND 8),
  to_quarter           smallint NULL CHECK (to_quarter IS NULL OR (to_quarter BETWEEN 1 AND 8 AND to_quarter >= from_quarter)),
  portion_label_ar     text NOT NULL CHECK (char_length(portion_label_ar) BETWEEN 1 AND 200),
  student_notes        text NULL CHECK (student_notes IS NULL OR char_length(student_notes) <= 500),
  status               text NOT NULL DEFAULT 'submitted'
                         CHECK (status IN ('submitted', 'in_review', 'evaluated', 'withdrawn', 'cancelled', 'expired')),
  audio_storage_path   text NOT NULL,
  audio_size_bytes     integer NOT NULL CHECK (audio_size_bytes BETWEEN 1 AND 10485760),
  audio_duration_sec   integer NOT NULL CHECK (audio_duration_sec BETWEEN 2 AND 900),
  audio_mime_type      text NOT NULL DEFAULT 'audio/mp4',
  audio_status         text NOT NULL DEFAULT 'available' CHECK (audio_status IN ('available', 'expired', 'deleted')),
  audio_expires_at     timestamptz NOT NULL,
  reminder_stage       smallint NOT NULL DEFAULT 0 CHECK (reminder_stage IN (0, 7, 14, 45)),
  submitted_at         timestamptz NOT NULL DEFAULT now(),
  review_started_at    timestamptz NULL,
  evaluated_at         timestamptz NULL,
  updated_at           timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_submission_no_self CHECK (teacher_id <> student_id)
);
CREATE INDEX idx_submissions_teacher_inbox ON public.recitation_submissions (teacher_id, status, submitted_at DESC);
CREATE INDEX idx_submissions_student_hist  ON public.recitation_submissions (student_id, submitted_at DESC);
CREATE INDEX idx_submissions_quota_student ON public.recitation_submissions (student_id, submitted_at DESC)
  WHERE status NOT IN ('withdrawn', 'cancelled');
CREATE INDEX idx_submissions_retention     ON public.recitation_submissions (audio_status, audio_expires_at)
  WHERE audio_status = 'available';

CREATE TABLE public.recitation_submission_segments (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  submission_id  uuid NOT NULL REFERENCES public.recitation_submissions(id) ON DELETE CASCADE,
  segment_order  smallint NOT NULL CHECK (segment_order >= 1),
  surah_id       smallint NOT NULL REFERENCES public.surahs(id),
  from_ayah      smallint NOT NULL CHECK (from_ayah >= 1),
  to_ayah        smallint NOT NULL CHECK (to_ayah >= from_ayah),
  is_full_surah  boolean NOT NULL DEFAULT false,
  UNIQUE (submission_id, segment_order)
);

CREATE TABLE public.recitation_evaluations (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  submission_id       uuid NOT NULL UNIQUE REFERENCES public.recitation_submissions(id) ON DELETE CASCADE,
  teacher_id          uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  student_id          uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  status              text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'published')),
  recitation_outcome  text NULL CHECK (
    (status = 'draft' AND (recitation_outcome IS NULL OR recitation_outcome IN ('اجتاز', 'يُعاد')))
    OR (status = 'published' AND recitation_outcome IN ('اجتاز', 'يُعاد'))
  ),
  memorization_score  numeric(3,1) NULL CHECK (memorization_score IS NULL OR memorization_score BETWEEN 0.0 AND 10.0),
  tajweed_score       numeric(3,1) NULL CHECK (tajweed_score IS NULL OR tajweed_score BETWEEN 0.0 AND 10.0),
  fluency_score       numeric(3,1) NULL CHECK (fluency_score IS NULL OR fluency_score BETWEEN 0.0 AND 10.0),
  accuracy_score      numeric(3,1) NULL CHECK (accuracy_score IS NULL OR accuracy_score BETWEEN 0.0 AND 10.0),
  final_score         numeric(3,1) NULL CHECK (final_score IS NULL OR final_score BETWEEN 0.0 AND 10.0),
  general_notes       text NULL CHECK (general_notes IS NULL OR char_length(general_notes) <= 2000),
  edit_version        integer NOT NULL DEFAULT 0 CHECK (edit_version >= 0),
  published_at        timestamptz NULL,
  edited_at           timestamptz NULL,
  created_at          timestamptz NOT NULL DEFAULT now(),
  updated_at          timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_eval_no_self CHECK (teacher_id <> student_id),
  CONSTRAINT chk_eval_scores_all_or_none CHECK (
    status = 'draft' OR (
      (memorization_score IS NULL AND tajweed_score IS NULL AND fluency_score IS NULL AND accuracy_score IS NULL)
      OR (memorization_score IS NOT NULL AND tajweed_score IS NOT NULL AND fluency_score IS NOT NULL AND accuracy_score IS NOT NULL)
    )
  )
);
CREATE INDEX idx_evals_student_published ON public.recitation_evaluations (student_id, published_at DESC)
  WHERE status = 'published';

CREATE TABLE public.evaluation_timestamp_notes (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  evaluation_id  uuid NOT NULL REFERENCES public.recitation_evaluations(id) ON DELETE CASCADE,
  timestamp_ms   integer NOT NULL CHECK (timestamp_ms >= 0 AND timestamp_ms <= 900000),
  note_text      text NOT NULL CHECK (char_length(trim(note_text)) BETWEEN 1 AND 500),
  surah_id       smallint NULL REFERENCES public.surahs(id),
  ayah_number    smallint NULL CHECK (ayah_number IS NULL OR ayah_number >= 1),
  category       text NULL CHECK (category IS NULL OR category IN ('تجويد', 'حفظ', 'طلاقة', 'تشكيل', 'عام')),
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_ts_notes_eval_time ON public.evaluation_timestamp_notes (evaluation_id, timestamp_ms ASC);
