CREATE TABLE public.profiles (
  id                         uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name               text NOT NULL CHECK (char_length(trim(display_name)) BETWEEN 1 AND 80),
  is_teacher                 boolean NOT NULL DEFAULT false,
  is_student                 boolean NOT NULL DEFAULT false,
  is_operator                boolean NOT NULL DEFAULT false,
  is_minor                   boolean NOT NULL DEFAULT false,
  is_parent_operated         boolean NOT NULL DEFAULT false,
  guardian_consent_confirmed boolean NOT NULL DEFAULT false,
  guardian_consent_at        timestamptz NULL,
  created_at                 timestamptz NOT NULL DEFAULT now(),
  updated_at                 timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_minor_guardian_consent CHECK (
    (NOT is_minor) OR (guardian_consent_confirmed = true AND guardian_consent_at IS NOT NULL)
  )
);

CREATE TABLE public.invite_codes (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  teacher_id  uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  code        text NOT NULL UNIQUE CHECK (code ~ '^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}$'),
  created_at  timestamptz NOT NULL DEFAULT now(),
  revoked_at  timestamptz NULL
);
-- Strictly at most 1 active (unrevoked) invite code per teacher at any time
CREATE UNIQUE INDEX uq_invite_codes_active_teacher
  ON public.invite_codes (teacher_id)
  WHERE revoked_at IS NULL;

CREATE TABLE public.invite_redeem_attempts (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  attempted_at  timestamptz NOT NULL DEFAULT now(),
  succeeded     boolean NOT NULL DEFAULT false
);
CREATE INDEX idx_invite_attempts_user_time
  ON public.invite_redeem_attempts (user_id, attempted_at DESC);

CREATE TABLE public.teacher_student_links (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  teacher_id       uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  student_id       uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  invite_code_id   uuid NULL REFERENCES public.invite_codes(id) ON DELETE SET NULL,
  status           text NOT NULL CHECK (status IN ('pending', 'active', 'rejected', 'cancelled', 'ended')),
  rejection_reason text NULL CHECK (rejection_reason IS NULL OR char_length(rejection_reason) <= 300),
  ended_by         uuid NULL REFERENCES public.profiles(id) ON DELETE SET NULL,
  requested_at     timestamptz NOT NULL DEFAULT now(),
  responded_at     timestamptz NULL,
  ended_at         timestamptz NULL,
  CONSTRAINT chk_no_self_link CHECK (teacher_id <> student_id)
);
-- DEC-003 Option B2: Strictly at most 1 ACTIVE teacher per student in MVP
CREATE UNIQUE INDEX uq_student_single_active_link
  ON public.teacher_student_links (student_id)
  WHERE status = 'active';
-- Prevent duplicate concurrent pending requests per student
CREATE UNIQUE INDEX uq_student_single_pending_link
  ON public.teacher_student_links (student_id)
  WHERE status = 'pending';

CREATE INDEX idx_links_teacher_status ON public.teacher_student_links (teacher_id, status, requested_at DESC);
CREATE INDEX idx_links_student_status ON public.teacher_student_links (student_id, status, requested_at DESC);
