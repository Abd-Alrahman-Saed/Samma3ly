# Samma3ly — Online Recitation Platform
# Database Design (Cloud PostgreSQL & Local Drift v11)

- **Document ID:** DD-001
- **Status:** `APPROVED & FROZEN` (Gate C Approved `2026-12-09` — Owner verbatim: *"approve Gate C"*; Technical Review Errata `v1.0.1` applied for `F-001`, `F-002`, `F-003`, `F-012`)
- **Date:** 2026-12-09
- **Authoritative BRD Baseline:** `BUSINESS_REQUIREMENTS_DOCUMENT.md` (`v1.0.0-approved`)
- **Governing ADRs:** `ADR-004`, `ADR-005`, `ADR-007`, `ADR-011`

---

## 1. Conceptual & Logical ERD (Cloud PostgreSQL)

```mermaid
erDiagram
    PROFILES ||--o{ INVITE_CODES : "generates (teacher)"
    PROFILES ||--o{ TEACHER_STUDENT_LINKS : "teaches (teacher_id)"
    PROFILES ||--o{ TEACHER_STUDENT_LINKS : "studies_under (student_id)"
    TEACHER_STUDENT_LINKS ||--o{ RECITATION_ASSIGNMENTS : "scopes"
    RECITATION_ASSIGNMENTS ||--o{ RECITATION_ASSIGNMENT_SEGMENTS : "resolves_to"
    TEACHER_STUDENT_LINKS ||--o{ RECITATION_SUBMISSIONS : "authorizes"
    RECITATION_ASSIGNMENTS |o--o{ RECITATION_SUBMISSIONS : "fulfilled_by"
    RECITATION_SUBMISSIONS |o--o{ RECITATION_SUBMISSIONS : "retake_of (parent_submission_id)"
    RECITATION_SUBMISSIONS ||--o{ RECITATION_SUBMISSION_SEGMENTS : "resolves_to"
    RECITATION_SUBMISSIONS ||--o| RECITATION_EVALUATIONS : "evaluated_by"
    RECITATION_EVALUATIONS ||--o{ EVALUATION_TIMESTAMP_NOTES : "annotated_with"
    PROFILES ||--o{ UPLOAD_INTENTS : "stages"
    PROFILES ||--o{ NOTIFICATIONS : "receives"
    PROFILES ||--o{ DEVICE_TOKENS : "registers"
    SURAHS ||--o{ MUSHAF_PAGES : "mapped_in"
    SURAHS ||--o{ JUZ_QUARTERS : "mapped_in"
```

---

## 2. Cloud PostgreSQL Physical Schema Specification

All cloud tables reside in `public` schema, use `uuid` primary keys (except static Quran reference integer IDs), enforce `timestamptz` UTC timestamps, and have **100% RLS enabled and forced** (`SECURITY_AND_THREAT_MODEL.md`).

### 2.1 Identity, Invite Codes & Teacher–Student Links (`0001_core_profiles_and_links.sql`)

```sql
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
```

> **Cloud Data Minimization (`NFR-009`, `DEC-012`):** `profiles` deliberately omits `phone`, `address`, `parent_name`, `parent_phone`, and `email` (email stays exclusively in `auth.users` managed by Supabase Auth, never exposed to other users).

### 2.2 Canonical Quran Reference Tables (`0002_quran_reference_tables.sql`)

```sql
CREATE TABLE public.surahs (
  id          smallint PRIMARY KEY CHECK (id BETWEEN 1 AND 114),
  name_ar     text NOT NULL,
  ayah_count  smallint NOT NULL CHECK (ayah_count BETWEEN 3 AND 286)
);

-- Standard Madinah 15-line Hafs Mushaf: 604 pages, multi-segment where a page spans >1 surah
CREATE TABLE public.mushaf_pages (
  page_number    smallint NOT NULL CHECK (page_number BETWEEN 1 AND 604),
  segment_order  smallint NOT NULL CHECK (segment_order >= 1),
  surah_id       smallint NOT NULL REFERENCES public.surahs(id),
  from_ayah      smallint NOT NULL CHECK (from_ayah >= 1),
  to_ayah        smallint NOT NULL CHECK (to_ayah >= from_ayah),
  PRIMARY KEY (page_number, segment_order)
);

-- 240 Juz quarters (30 Juz x 8 quarters), multi-segment where a quarter spans >1 surah
CREATE TABLE public.juz_quarters (
  global_quarter smallint NOT NULL CHECK (global_quarter BETWEEN 1 AND 240),
  juz_number     smallint NOT NULL CHECK (juz_number BETWEEN 1 AND 30),
  quarter_index  smallint NOT NULL CHECK (quarter_index BETWEEN 1 AND 8),
  segment_order  smallint NOT NULL CHECK (segment_order >= 1),
  surah_id       smallint NOT NULL REFERENCES public.surahs(id),
  from_ayah      smallint NOT NULL CHECK (from_ayah >= 1),
  to_ayah        smallint NOT NULL CHECK (to_ayah >= from_ayah),
  PRIMARY KEY (global_quarter, segment_order)
);
CREATE INDEX idx_juz_quarters_juz_q ON public.juz_quarters (juz_number, quarter_index);
```

### 2.3 Assignments, Upload Intents, Submissions & Evaluations (`0003_assignments_submissions_evals.sql`)

```sql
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
```

### 2.4 Notifications, Device Tokens, Quotas & Ops Health (`0004_notifications_tokens_quotas.sql`)

```sql
CREATE TABLE public.notifications (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  recipient_id  uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  type          text NOT NULL CHECK (type IN (
    'connection_requested', 'connection_approved', 'connection_rejected', 'relationship_ended',
    'assignment_created', 'submission_received', 'evaluation_published', 'evaluation_edited',
    'retake_requested', 'pending_review_reminder', 'audio_expiry_warning', 'storage_quota_warning'
  )),
  title_ar      text NOT NULL CHECK (char_length(title_ar) BETWEEN 1 AND 120),
  body_ar       text NOT NULL CHECK (char_length(body_ar) BETWEEN 1 AND 300),
  entity_type   text NULL CHECK (entity_type IS NULL OR entity_type IN ('link', 'assignment', 'submission', 'evaluation', 'system')),
  entity_id     uuid NULL,
  dedupe_key    text NULL UNIQUE,
  read_at       timestamptz NULL,
  created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_notifications_recipient ON public.notifications (recipient_id, created_at DESC);
CREATE INDEX idx_notifications_unread    ON public.notifications (recipient_id) WHERE read_at IS NULL;

CREATE TABLE public.device_tokens (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  fcm_token    text NOT NULL UNIQUE CHECK (char_length(fcm_token) BETWEEN 20 AND 512),
  platform     text NOT NULL DEFAULT 'android' CHECK (platform IN ('android')),
  updated_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_device_tokens_user ON public.device_tokens (user_id);

CREATE TABLE public.quota_config (
  id                         smallint PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  max_submissions_per_day    smallint NOT NULL DEFAULT 3,
  max_submissions_per_30d    smallint NOT NULL DEFAULT 25,
  max_pending_submissions    smallint NOT NULL DEFAULT 5, -- deprecated/unused since 0026_remove_pending_submissions_limit.sql
  max_audio_size_bytes       integer NOT NULL DEFAULT 10485760,
  max_audio_duration_sec     integer NOT NULL DEFAULT 900,
  evaluated_retention_days   smallint NOT NULL DEFAULT 14,
  unevaluated_retention_days smallint NOT NULL DEFAULT 60,
  orphan_retention_hours     smallint NOT NULL DEFAULT 24,
  storage_limit_bytes        bigint NOT NULL DEFAULT 1000000000,
  warning_threshold_pct      smallint NOT NULL DEFAULT 75,
  circuit_breaker_pct        smallint NOT NULL DEFAULT 90,
  updated_at                 timestamptz NOT NULL DEFAULT now()
);
INSERT INTO public.quota_config (id) VALUES (1) ON CONFLICT DO NOTHING;

CREATE TABLE public.ops_heartbeat (
  id                    smallint PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  cached_storage_bytes  bigint NOT NULL DEFAULT 0,
  last_sweep_at         timestamptz NULL,
  last_sweep_summary    jsonb NULL,
  last_warning_sent_at  timestamptz NULL,
  updated_at            timestamptz NOT NULL DEFAULT now()
);
INSERT INTO public.ops_heartbeat (id) VALUES (1) ON CONFLICT DO NOTHING;
```

### 2.5 Storage Bucket Configuration
```sql
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('recitations', 'recitations', false, 10485760, ARRAY['audio/mp4', 'audio/x-m4a', 'audio/m4a'])
ON CONFLICT (id) DO NOTHING;
```

---

## 3. Local Drift Database (`AppDatabase`, `schemaVersion = 11`)

Preserves all 17 existing local tables and integer PKs untouched, extending only via append-only Drift `v11` migration (`ADR-004`, `ADR-005`).

### 3.1 Additive Columns on Existing Tables

| Existing Table | Added Column(s) | Type & Constraint | Purpose |
| :--- | :--- | :--- | :--- |
| `Users` | `cloudUserId` | `TextColumn? nullable()` | Bridges local offline teacher profile to `profiles.id` (`FR-005`). |
| `Students` | `cloudStudentId` | `TextColumn? nullable()` *(uniqueness enforced via partial index `uq_students_cloud_student_id`)* | Strict 1-to-1 local-to-online student mapping (`DEC-004`, `RULE-006`). |
| `Students` | `cloudLinkId` | `TextColumn? nullable()` | Caches latest `teacher_student_links.id` for reconnection (`FR-016`). |
| `Sessions` | `onlineSubmissionId` | `TextColumn? nullable()` *(uniqueness enforced via partial index `uq_sessions_online_submission_id`)* | Enforces idempotent 1:1 local session upsert on publish/edit (`DEC-009`, `RULE-016`). |
| `Sessions` | `source` | `TextColumn withDefault('local')` | `'local'` vs. `'online_recitation'` badge in Sessions/Reports (`FR-052`). |
| `SessionMemorizations` | `sortOrder` *(+ drop `UNIQUE` on `sessionId`)* | `IntColumn withDefault(0)` | Mirrors `v10` `SessionRevisions` to support multi-surah New Memorization (`OQ-001`, `ADR-005`). |

### 3.2 Net-New Local Tables (`v11`)

1. **`MushafPages`** (`pageNumber`, `segmentOrder`, `surahId → Surahs.id`, `fromAyah`, `toAyah`, PK `{pageNumber, segmentOrder}`) — Seeded offline lookup table for 604 Madinah Mushaf pages (`FR-017`).
2. **`JuzQuarters`** (`globalQuarter`, `juzNumber`, `quarterIndex`, `segmentOrder`, `surahId → Surahs.id`, `fromAyah`, `toAyah`, PK `{globalQuarter, segmentOrder}`) — Seeded offline lookup table for 240 Juz quarters (`FR-017`, `FR-053`).
3. **`OnlineRecitationDrafts`** — Offline-persistent student recording drafts (`FR-026`, `NFR-014`):
   - `clientSubmissionId` (`TextColumn`, PK — UUIDv4)
   - `ownerCloudUserId` (`TextColumn` — prevents cross-account draft leakage on shared devices)
   - `teacherId` (`TextColumn?`), `linkId` (`TextColumn?`), `assignmentId` (`TextColumn?`), `parentSubmissionId` (`TextColumn?`), `attemptNumber` (`IntColumn default 1`)
   - `recitationType` (`TextColumn`), `selectionMode` (`TextColumn`), `selectionMetaJson` (`TextColumn`), `segmentsJson` (`TextColumn`), `portionLabelAr` (`TextColumn`), `studentNotes` (`TextColumn?`)
   - `localAudioPath` (`TextColumn`), `durationSec` (`IntColumn`), `sizeBytes` (`IntColumn`)
   - `status` (`TextColumn`: `'draft' | 'uploading' | 'upload_failed'`), `tusUploadUrl` (`TextColumn?`), `lastErrorAr` (`TextColumn?`)
   - `createdAt`, `updatedAt` (`DateTimeColumn`)
4. **`AudioCacheEntries`** — Bounded **150 MB LRU** playback cache tracker (`FR-040`, `FR-061`, `ADR-006`):
   - `submissionId` (`TextColumn`, PK)
   - `ownerCloudUserId` (`TextColumn`)
   - `filePath` (`TextColumn`)
   - `sizeBytes` (`IntColumn`)
   - `lastAccessedAt` (`DateTimeColumn`)
   - `createdAt` (`DateTimeColumn`)

> **Database Deletion Cascade Hygiene:** Deleting a local `Student` continues working via existing DAO cleanup; `OnlineRecitationDrafts` and `AudioCacheEntries` have no FK to local `Students`/`Sessions` so clearing cloud state on sign-out or `"حذف حسابي السحابي"` (`FR-007`) NEVER touches local offline teacher data.
