# Samma3ly — Online Recitation Platform
# Architecture Decision Records (ADRs)

- **Document ID:** ADR-001..ADR-012
- **Status:** `ACCEPTED & FROZEN` (Gate C Approved `2026-12-09` — Owner verbatim: *"approve Gate C"*; Technical Review Errata `v1.0.1` applied for `F-003`, `F-004`, `F-006`, `F-009`, `F-015`, `F-018`)
- **Date:** 2026-12-09
- **Authoritative BRD Baseline:** `BUSINESS_REQUIREMENTS_DOCUMENT.md` (`v1.0.0-approved`)
- **Governance:** Once Gate C is explicitly approved by the project owner, these ADRs transition from `PROPOSED` to `ACCEPTED` and become binding for Gate D planning and subsequent implementation.

---

## ADR Index

| ADR ID | Decision Title | Resolves | Status |
| :--- | :--- | :--- | :---: |
| **ADR-001** | Managed Backend & Distribution Stack (Supabase Free + FCM Spark + GitHub Releases) | `BC-001`, `BC-005` | `ACCEPTED` |
| **ADR-002** | Flutter Module Boundaries, Offline Preservation & Dual-Mode Navigation Shell | `BC-002`, `BC-003`, `DEC-002`, `NFR-023` | `ACCEPTED` |
| **ADR-003** | Native Google Sign-In (`google_sign_in` v7 Credential Manager) & Dual-Role Capability Model | `DEC-001`, `DEC-002`, `DEC-012` | `ACCEPTED` |
| **ADR-004** | Cloud PostgreSQL UUID Identity & Explicit 1-to-1 Local-to-Cloud Mapping | `DEC-003`, `DEC-004`, `NFR-009` | `ACCEPTED` |
| **ADR-005** | Local Drift `v11` Schema, Multi-Surah `SessionMemorizations` & `ProgressService` `يُعاد` Guard | **`OQ-001`**, `DEC-005`, `DEC-009`, `NFR-024` | `ACCEPTED` |
| **ADR-006** | Audio Recording (`record` AAC-LC `.m4a`), Interruption Handling & Bounded LRU Playback Cache | **`OQ-003`**, **`OQ-004`**, `DEC-006`, `DEC-010` | `ACCEPTED` |
| **ADR-007** | Two-Phase Atomic Audio Upload Protocol, TUS Resumability & Storage Consistency | **`OQ-004`**, `DEC-007`, `NFR-004`, `NFR-015`, `NFR-016` | `ACCEPTED` |
| **ADR-008** | Backend Execution Tiering (PostgREST+RLS vs. Postgres RPCs vs. 6 Edge Functions) | `NFR-001`–`NFR-007`, `DEC-010`, `DEC-011` | `ACCEPTED` |
| **ADR-009** | 3-Layer Zero-Budget Notification Architecture & FCM HTTP v1 Dispatch | `DEC-011`, `FR-056`–`FR-059`, `NFR-012`, `NFR-018` | `ACCEPTED` |
| **ADR-010** | Dual-Scheduled Retention Sweep, Inactivity-Pause Mitigation & Weekly Logical DB Backup | **`OQ-002`**, `DEC-010`, `RISK-002`, `RISK-003` | `ACCEPTED` |
| **ADR-011** | Prerequisite `BackupService` 5-Table & Transactional Hardening | `DEC-009`, `FR-054`, `FR-055`, `AC-026` | `ACCEPTED` |
| **ADR-012** | Golden Test Baseline Reconciliation & Multi-Layer Automated Verification Strategy | **`OQ-005`**, `NFR-025`, `AC-027` | `ACCEPTED` |

---

## ADR-001: Managed Backend & Distribution Stack Selection
- **Context:** Samma3ly needs cloud auth, relational metadata, private audio storage, live updates, background push, scheduled retention cleanup, and Android APK distribution at strictly `$0/month` with zero credit-card activation (`BC-001`, `BC-005`).
- **Decision:** Adopt **Supabase Free** (PostgreSQL + RLS + Auth Google OAuth + Private Storage + Realtime + Edge Functions + `pg_cron`/`pg_net`), **Firebase Cloud Messaging on Spark Free** (push delivery only; no Firestore/Storage/Functions), **GitHub Releases** (signed Android APK), and **GitHub Actions** (CI, daily retention fallback/keep-alive, weekly logical `pg_dump` backup).
- **Alternatives Rejected:** Firebase-only (requires Blaze card for Storage/Functions), Appwrite Free (2-function limit, weak relational RLS), Custom ASP.NET Core backend (paid hosting + solo-operator DevOps burden), Supabase + Cloudflare R2 (R2 requires credit card + uncapped overage billing).
- **Consequences:** Guaranteed `$0` hard-capped operation for up to ~93–140 active students; clean 1-click upgrade path to Supabase Pro (`$25/mo`) if scale exceeds free limits and owner approves billing. Requires proactive mitigations for 1 GB storage, 7-day inactivity pause, and absence of native DB backups (`ADR-006`, `ADR-010`).

---

## ADR-002: Flutter Module Boundaries, Offline Preservation & Dual-Mode Navigation
- **Context:** Existing Samma3ly (`lib/`) is a single-teacher offline app with 5-tab `AppShell` (`اليوم`, `الحلقات`, `الطلاب`, `التقارير`, `المزيد`). `BC-002`, `BC-003`, `DEC-002`, and `NFR-023` require one APK supporting Offline Teacher, Online Teacher, Online Student, and Dual-Role switching without leaking cloud SDKs into `lib/domain/` or breaking offline teachers.
- **Decision:**
  1. Keep `lib/domain/` 100% pure Dart + Freezed (zero cloud/audio SDK imports). Add online domain entities in `lib/domain/entities/online/`, interfaces in `lib/domain/repositories/online/`, and pure orchestration services in `lib/domain/services/online/`.
  2. Place all Supabase/Google/FCM adapters under `lib/data/remote/` and audio recording/playback/caching adapters under `lib/data/audio/`.
  3. Place all online UI screens/providers under `lib/features/online/` (sub-modules: `auth/`, `relationships/`, `assignments/`, `recording/`, `submissions/`, `teacher_inbox/`, `evaluation/`, `notifications/`, `settings/`).
  4. **Navigation Strategy:**
     - Preserve existing `/`, `/groups`, `/students`, `/reports`, `/more` Teacher routes and `AppShell` completely unchanged for Offline & Online Teachers.
     - Surface Teacher online entry points cleanly: an **"التسميع الأونلاين"** inbox banner/card on `DashboardScreen` (visible when Online Teacher is active), a dedicated route `/online/teacher/inbox`, `/online/teacher/students`, `/online/teacher/assignments`, `/online/notifications`, plus a prominent Mode Switcher pill in the top header and `MoreScreen` when dual-role is active.
     - Add an isolated **`StudentShell`** (`ShellRoute` for `/student/*`) with 4 Arabic RTL tabs matching `docs/DESIGN_SPEC.md`: **الرئيسية** (`/student`), **المهام** (`/student/assignments`), **تسميعاتي** (`/student/submissions`), **حسابي** (`/student/profile`), plus full-screen push routes for recording (`/student/record`) and evaluation playback (`/student/submissions/:id`).
     - Persist the active UI mode (`offline_teacher | online_teacher | online_student`) in `SharedPreferences` (UX routing only — never trusted for server authorization).
  5. **Fail-Safe Bootstrap:** If `SUPABASE_URL`/`SUPABASE_ANON_KEY` `--dart-define` values are absent or device is offline, `bootstrap.dart` marks `onlineConfigured = false` and boots straight into Offline Teacher Mode with zero crashes.
- **Alternatives Rejected:** Rewriting `AppShell` into a single mixed 6+ tab bar (violates `docs/DESIGN_SPEC.md` and risks Teacher/Student mode confusion under `DEC-002`); creating a separate Student Flutter app (violates `BC-003`).
- **Consequences:** Existing offline teachers experience zero behavioral change on upgrade; Student and Teacher UIs remain visually and logically isolated.

---

## ADR-003: Native Google Sign-In (`google_sign_in` v7 Credential Manager) & Dual-Role Model
- **Context:** `DEC-001` mandates Google Sign-In OAuth only (`$0`, no SMTP/domain). `DEC-002` enables a single Google account to hold both Teacher and Student capabilities. Revalidation (`2026-12-09`) confirmed `google_sign_in` v7+ uses Android Credential Manager (`GoogleSignIn.instance.initialize(serverClientId: ...)` + `authenticate()`).
- **Decision:**
  1. Use **`google_sign_in ^7.x`** (Android Credential Manager) to obtain a Google `idToken` (requesting `serverClientId = GOOGLE_WEB_CLIENT_ID` passed via `--dart-define`), then exchange it with Supabase via `supabase.auth.signInWithIdToken(provider: OAuthProvider.google, idToken: idToken)`.
  2. Raise Android `minSdk` explicitly to `max(flutter.minSdkVersion, 23)` in `android/app/build.gradle.kts` (required by Android Credential Manager / `record` / `firebase_messaging`).
  3. Model user capabilities on `public.profiles` with explicit booleans `is_teacher` and `is_student`, plus `guardian_consent_confirmed`, `guardian_consent_at`, and `is_parent_operated` (`DEC-012`).
  4. Never use a single mutable `role` enum column or JWT active-mode claim for RLS; every server policy checks `auth.uid()` against capability flags AND explicit relationship/record ownership (`teacher_id = auth.uid()` vs. `student_id = auth.uid()`).
- **Alternatives Rejected:** WebView-based OAuth redirect (`signInWithOAuth` browser bounce — degrades UX on Android and requires custom deep-link handling fragile on OEM browsers); `google_sign_in` v6 legacy SDK (deprecated by Google Play Services in favor of Credential Manager).
- **Consequences:** Native 1-tap Android Google account sheet, automatic Supabase JWT refresh, zero custom domain or redirect URL dependencies, clean dual-role safety.

---

## ADR-004: Cloud UUID Identity & Explicit 1-to-1 Local-to-Cloud Mapping
- **Context:** Existing local Drift tables use SQLite auto-increment integer PKs (`Students.id`, `Sessions.id`, `Users.id`). Local integer IDs are not globally unique across devices or teachers (`CSA-001 §6`).
- **Decision:**
  1. All cloud PostgreSQL primary keys use `uuid` (`auth.users.id` for `profiles.id`; `gen_random_uuid()` for all domain records; client-generated UUIDv4 for `recitation_submissions.client_submission_id`).
  2. Preserve existing local SQLite integer PKs untouched so all 17 existing tables, DAOs, and JSON backups stay intact.
  3. Add nullable local-to-cloud bridge columns in Drift `v11`:
     - `Users.cloudUserId` (`TEXT NULL`) — links local teacher profile to `profiles.id`.
     - `Students.cloudStudentId` (`TEXT NULL UNIQUE`) — enforces strict 1-to-1 local-to-online student mapping per teacher (`DEC-004`, `RULE-006`).
     - `Students.cloudLinkId` (`TEXT NULL`) — caches the latest `teacher_student_links.id` for fast lookup/reconnection (`FR-016`).
     - `Sessions.onlineSubmissionId` (`TEXT NULL UNIQUE`) — enforces idempotent 1-to-1 upsert of linked local sessions on evaluation publish/edit (`DEC-009`, `RULE-016`).
     - `Sessions.source` (`TEXT NOT NULL DEFAULT 'local'`) — distinguishes `'local'` vs. `'online_recitation'` cleanly in UI/Reports (`FR-052`).
  4. Never upload `Students.phone`, `address`, `parentName`, or `parentPhone` to the cloud (`NFR-009`, `RULE-022`).
- **Alternatives Rejected:** Converting local integer PKs to UUIDs (high risk of breaking existing FKs, DAOs, and v1–v10 JSON backups); maintaining a disconnected parallel local online-students database (creates duplicate student histories, violating `DEC-004`).
- **Consequences:** Zero breaking change to local FKs; deterministic idempotency for session upsert and student linking; complete cloud PII minimization.

---

## ADR-005: Local Drift `v11` Migration, Multi-Surah `SessionMemorizations` & `ProgressService` `يُعاد` Guard (`OQ-001`)
- **Context:** `DEC-005` A2 introduces Madinah Mushaf 604-page & 240-quarter selection, where a single page (e.g. Page 604 = Surahs 112–114) spans multiple surahs. Currently `SessionMemorizations.sessionId` is `.unique()` (1 surah/session). Additionally, baseline revalidation discovered `SessionDao.getMemorizationsForStudent` does not filter out `recitationOutcome == 'يُعاد'`, which would violate `RULE-017` when a `يُعاد` online session is stored locally.
- **Decision (Resolves `OQ-001`):**
  1. Mirror `v10`'s proven `SessionRevisions` migration (`app_database.dart:239-258`): in Drift `v11`, use `m.alterTable(TableMigration(sessionMemorizations, newColumns: [sessionMemorizations.sortOrder]))` to **drop `UNIQUE` from `SessionMemorizations.sessionId`** and add `sortOrder` (`INTEGER NOT NULL DEFAULT 0`).
  2. On domain entity `Session` (`lib/domain/entities/session.dart`), add `@Default(<SessionMemorization>[]) List<SessionMemorization> memorizations` and keep `SessionMemorization? get memorization => memorizations.isEmpty ? null : memorizations.first;` (migrating `session_repository_impl.dart:79,144` constructor calls to `memorizations:` and migrating all 6 `getMemorizationBySession` `.getSingleOrNull()` callers to `getMemorizationsBySession`) so all existing single-surah screens, tests, and v1–v10 JSON backups remain 100% compatible without `StateError: Too many elements`.
  3. Seed verified **`MushafPages`** (604 contiguous rows / page-segment rows) and **`JuzQuarters`** (240 contiguous rows / quarter-segment rows) in both Drift `v11` (`onCreate` + `v11` `onUpgrade`) and Cloud PostgreSQL, cross-verified programmatically against 2 authoritative Hafs Madinah datasets (`AC-009`).
  4. Update BOTH `SessionDao.getMemorizationsForStudent` AND `SessionDao.countByStudentAndAttendance` to accept `excludeRepeatOutcome` (default `true` for `ProgressService`), filtering `session_attendances.recitation_outcome IS NULL OR session_attendances.recitation_outcome != 'يُعاد'`, guaranteeing **`يُعاد` evaluations NEVER advance `ProgressService`, student level, or `Goal` progress (`RULE-017`, `AC-025`)**. Also switch `StudentDao` and `SessionDao` partial updates away from `.replace()` so `cloudStudentId`/`cloudLinkId`/`onlineSubmissionId`/`source` are never overwritten with `NULL`.
  5. Keep `drift: 2.34.0` and `drift_dev: 2.34.0` exact pins and run `drift_dev schema dump` / `schema generate` + `SchemaVerifier` tests (`v1..v11`) (`NFR-024`).
- **Alternatives Rejected:** Splitting a single multi-surah recitation into N separate local `Session` rows (inflates session counts in Dashboard/Reports and breaks `1 submission = 1 session` idempotency); storing multi-surah ranges only in `Sessions.notes` (breaks `ProgressService` coverage calculation).
- **Consequences:** Single canonical model for both offline and online sessions; zero double-counting; exact parity with `v10`'s multi-revision pattern.

---

## ADR-006: Audio Recording, Interruption Handling & Bounded LRU Playback Cache (`OQ-003`, `OQ-004`)
- **Context:** Audio must preserve Quran Tajweed clarity (*makharij*, *ghunnah*, *qalqalah*, *madd*) while respecting Supabase Free's 1 GB storage and 5 GB uncached egress (`DEC-006`, `DEC-010`, `NFR-019`–`NFR-022`).
- **Decision (Resolves `OQ-003` & Cache Part of `OQ-004`):**
  1. **Recording Parameters (`record` package):**
     - Format: **AAC-LC (`AudioEncoder.aacLc`)** inside **`.m4a` (MP4/ISO BMFF)** container — guarantees deterministic `moov` seek table for ±0.5s timestamp accuracy (`NFR-019`).
     - Channels: **Mono (`numChannels: 1`)**.
     - Target Bitrate: **Configurable `48,000 bps` (`48 kbps`)**, sample rate **`44,100 Hz`** (preferred on Android MediaRecorder for broad hardware AAC-LC compatibility; test `24,000 Hz` vs. `44,100 Hz` and `32 kbps` vs. `48 kbps` in mandatory physical-device listening gate **`AC-015`** before locking release default).
     - Caps: Min duration **2 seconds**, hard auto-stop at **900 seconds (15 min)** with visual warning at **14:00**, client pre-flight max size **10 MB** (`10,485,760` bytes), minimum free device storage check **≥20 MB** (`FR-027`, `FR-028`).
  2. **Interruption Handling:** Configure `audio_session` (`AndroidAudioUsage.voiceCommunication` / `media` + audio focus listener) and `WidgetsBindingObserver`. On incoming phone call, audio-focus loss, or `AppLifecycleState.paused`/`detached`: cleanly `pause()` (if supported on API 24+) or `stop()` and flush `.m4a` container atomically to the draft folder so zero corrupted files occur (`FR-027`).
  3. **Playback & Bounded Local Cache (`just_audio`):**
     - Cache downloaded recitation `.m4a` files in `<appCache>/recitation_audio_cache/<submission_id>.m4a`, tracked in Drift table `AudioCacheEntries` (`submissionId`, `filePath`, `sizeBytes`, `lastAccessedAt`).
     - **LRU Eviction Cap:** **`150 MB`** max total cache size (evicting oldest `lastAccessedAt` entries when adding a file would exceed 150 MB, never evicting the currently playing submission).
     - **Student Self-Replay Rule:** When a student replays their own submitted recitation on the originating device, resolve the local draft/cache copy first before requesting a cloud signed URL — reducing cloud egress to **0 bytes** (`NFR-021`).
     - **"Save Copy to Device" (`FR-061`):** Export cached/downloaded `.m4a` via `share_plus` / Android MediaStore/Downloads copy ONLY after displaying the explicit Arabic privacy notice that exported files are outside cloud retention and local JSON backups.
- **Alternatives Rejected:** Raw `.aac`/ADTS (inaccurate seeking on ExoPlayer); Opus/`.ogg` (inconsistent Android hardware recording across older OEMs); unbounded cache (fills user storage on budget Android phones); streaming without disk cache (doubles/triples egress against the 5 GB free cap).
- **Consequences:** Seek accuracy within ±0.1–0.3s (beating ±0.5s NFR), zero repeat egress on replays, clean protection against budget phone storage bloat.

---

## ADR-007: Two-Phase Atomic Audio Upload, TUS Resumability & Storage Consistency (`OQ-004`)
- **Context:** Mobile networks drop mid-upload. `RULE-010`, `FR-030`–`FR-032`, `NFR-005`, `NFR-015`, and `NFR-016` require: (a) zero phantom submissions before audio is validated server-side, (b) duplicate prevention via `client_submission_id`, (c) server-enforced quotas and magic-byte `.m4a` validation, (d) upload progress + cancellation + retry/resumability, and (e) 24-hour orphan audio cleanup.
- **Decision (Resolves Upload Part of `OQ-004`):**
  1. **Private Bucket:** Single private Supabase Storage bucket `recitations` (`public = false`, `file_size_limit = 10485760`, `allowed_mime_types = ['audio/mp4', 'audio/x-m4a', 'audio/m4a']`).
  2. **Deterministic Object Key:** `<student_id>/<client_submission_id>.m4a` — naturally scopes every upload under the student's `auth.uid()` prefix and prevents filename collisions.
  3. **Two-Phase Upload Protocol (Zero Phantom Submissions):**
     - **Phase 1 — `initiate-upload` (Edge Function):** Authenticates student JWT; verifies active `teacher_student_links` (`teacher_id <> student_id`), optional `assignment_id`/`parent_submission_id`, canonical Quran segments, per-student quotas (4/day, 125/30d, 5 concurrent unevaluated), file size ≤ 10 MB, duration 2–900s, and **Global Storage Circuit Breaker (<90% / 900 MB)** (`FR-062`, `FR-063`). Checks idempotency: if `client_submission_id` already exists in `recitation_submissions` with `status = 'submitted'`, returns existing submission immediately (`200 OK`, idempotent retry). Otherwise inserts/reuses a staging row in `upload_intents` (`status = 'uploading'`, `expires_at = now() + 24h`) and mints a short-lived signed upload token / authorizes object path `<student_id>/<client_submission_id>.m4a`.
     - **Phase 2 — Binary Transfer (Client → Supabase Storage):**
       - Files **≤ 6 MB** (typical 4-min file is ~1.5 MB): Direct streaming HTTP `PUT` to Supabase signed upload URL with byte-level `Stream` progress and `CancelToken`/client close support.
       - Files **> 6 MB** (long 12–15 min recordings up to 10 MB): **Supabase Storage TUS Resumable Upload** (`/storage/v1/upload/resumable`) with 2 MB chunks and persisted TUS upload URL in local `OnlineRecitationDrafts.tusUploadUrl` so mid-upload disconnects resume from the last chunk rather than restarting from 0%.
     - **Phase 3 — `finalize-submission` (Edge Function):** Verifies the uploaded object exists in `recitations`, downloads its **first 32 bytes** (Range request `bytes=0-31`) to verify ISO BMFF / MP4 **`ftyp`** magic bytes (`M4A ` / `isom` / `mp42` / `mp41` / `iso2`), verifies actual object byte size matches ≤ 10 MB, re-checks quotas & circuit breaker inside a DB transaction, atomically inserts `recitation_submissions` (`status = 'submitted'`, `audio_status = 'available'`, `audio_expires_at = now() + 60 days`), inserts `recitation_submission_segments`, updates linked assignment (`status = 'submitted'`), marks `upload_intents.status = 'completed'`, inserts teacher `notifications` row, and triggers asynchronous FCM push (`ADR-009`).
  4. **Orphan Cleanup:** Any `upload_intents` row remaining in `'uploading'` after 24 hours (or storage object without a matching `recitation_submissions` row) is deleted from Storage and marked `'expired'` by the daily retention job (`FR-060`).
- **Alternatives Rejected:** Direct client insert into `recitation_submissions` before upload completes (allows phantom submissions and bypassed quotas/magic-byte checks); proxying 10 MB binary files through Deno Edge Functions (risks 256 MB RAM / 2s CPU Edge Function limits and doubles bandwidth).
- **Consequences:** Teacher inbox NEVER sees an incomplete/corrupt submission; retries are 100% idempotent; long recordings resume cleanly on mobile networks; server strictly enforces all quotas and `.m4a` integrity even against a tampered client.

---

## ADR-008: Backend Execution Tiering (PostgREST+RLS vs. Postgres RPCs vs. 6 Edge Functions)
- **Context:** Balance simplicity (no over-engineered custom backend) with strict security (`NFR-001`–`NFR-007`) and Supabase Free limits (100 functions max, 500K invocations/mo).
- **Decision:** Partition backend operations cleanly across three tiers:
  1. **Tier 1 — Direct PostgREST + Strict RLS:** Simple paginated reads (inbox, submission history, assignments, evaluations, notifications, reference Quran tables) and single-table owner-scoped operations (teacher saving evaluation draft, teacher managing timestamp notes while evaluation is `draft`, updating profile display name).
  2. **Tier 2 — PostgreSQL `SECURITY DEFINER` RPCs (with `SET search_path = public` & explicit `auth.uid()` checks):** Atomic multi-table DB state transitions that do NOT need external HTTP/Storage admin calls:
     - `rpc_generate_invite_code()` (revokes previous active code, generates collision-free 8-char code excluding `0/O/1/I`)
     - `rpc_lookup_invite_code(code)` (rate-limited 10 fails/hr, returns teacher display name preview only)
     - `rpc_redeem_invite_code(code)` (rate-limited 10 fails/hr, enforces `teacher_id <> student_id`, enforces single active/pending link, creates `pending` link + notification)
     - `rpc_respond_connection_request(link_id, decision, rejection_reason)` (approve/reject + notification)
     - `rpc_cancel_connection_request(link_id)` (student cancels pending)
     - `rpc_upsert_assignment(...)` / `rpc_cancel_assignment(assignment_id)`
     - `rpc_start_submission_review(submission_id)` (`submitted → in_review`, atomic withdrawal lock)
     - `rpc_publish_evaluation(submission_id, ...)` (atomic `draft → published`, `submission → evaluated`, `audio_expires_at = published_at + 14d`, assignment status sync, notification insert)
     - `rpc_edit_published_evaluation(evaluation_id, ...)` (`edit_version += 1`, `edited_at = now()`, assignment reconciliation, notification insert)
     - `rpc_get_operator_health()` (aggregate storage bytes, quota %, pending count, last retention run — `FR-064`)
  3. **Tier 3 — 6 Focused Supabase Edge Functions (Deno/TypeScript):** Exclusively for privileged operations requiring Storage Admin API, Auth Admin API, magic-byte inspection, or external FCM HTTP v1 calls:
     1. `initiate-upload` — Pre-flight quota/circuit-breaker check + signed upload URL / Signed TUS authorization
     2. `finalize-submission` — Magic-byte `.m4a` verification + atomic submission creation via `internal_finalize_submission`
     3. `get-audio-url` — Authorized short-lived signed download URL (TTL **10 minutes**, strictly ≤ 15 min per `NFR-004`; requires `active` link for teachers)
     4. `lifecycle-action` — Privileged storage-deleting actions (`withdraw_submission`, `terminate_link`, `delete_cloud_account`) atomically with DB state updates & Auth Admin deletion
     5. `dispatch-push` — FCM HTTP v1 metadata-only sender invoked exclusively by the authoritative `AFTER INSERT ON public.notifications` trigger (`X-Internal-Secret`)
     6. `retention-sweep` — Scheduled daily hybrid retention, day 7/14/45 reminders, 24h orphan purge, and 75% storage check (`X-Cron-Secret`)
- **Alternatives Rejected:** Putting all business logic in Flutter client (violates `NFR-001` and allows race conditions/quota bypasses); building 25+ micro-Edge Functions (fragmented maintenance and cold-start overhead).
- **Consequences:** Zero secrets in client; atomic DB transactions; minimal Edge Function cold starts (~6 invocations/submission lifecycle = 0.2% of 500K free cap in pilot).

---

## ADR-009: 3-Layer Zero-Budget Notification Architecture & FCM HTTP v1
- **Context:** `DEC-011` approves 3-layer notifications in MVP: Persistent In-App Feed + Supabase Realtime + FCM background push (`$0` Firebase Spark) with graceful degradation and metadata-only push payloads (`NFR-012`, `NFR-018`).
- **Decision:**
  1. **Layer 1 (Authoritative):** Every workflow event atomically inserts a row into `public.notifications` inside the originating RPC/Edge Function transaction (idempotent via optional `dedupe_key` so retries never duplicate alerts).
  2. **Layer 2 (Foreground Live):** Flutter subscribes to Supabase Realtime `postgres_changes` (`INSERT` filtered by `recipient_id=eq.<uid>`) while foregrounded, refreshing unread badge counts, Teacher Inbox, Student Assignments, and Submission History automatically.
  3. **Layer 3 (Background Push — Additive Only):** A single authoritative `AFTER INSERT ON public.notifications` PostgreSQL trigger invokes `dispatch-push` asynchronously via `pg_net` with `X-Internal-Secret` read from Supabase Vault (no duplicate direct calls from Edge Functions). `dispatch-push` reads `device_tokens` for `recipient_id`, mints a short-lived Google OAuth2 access token from the Firebase service-account JSON stored in **Supabase Edge Function Secrets (`FIREBASE_SERVICE_ACCOUNT_JSON`)**, and posts to FCM HTTP v1 (`https://fcm.googleapis.com/v1/projects/<project_id>/messages:send`).
  4. **Contextual Safe Push Payload Contract (`NFR-012`, amended 2026-12-24 by owner decision):** Push payloads forward server-authored `notifications.title_ar` and `notifications.body_ar` (including `portion_label_ar`, `recitation_type`, and `display_name` so teachers see which student submitted and students see which page/surah was evaluated or assigned) with static Arabic fallbacks and URL stripping, plus opaque `entity_type` and `entity_id` for deep-link routing — **NEVER** phone/email, signed audio URLs, numeric scores, or teacher evaluation note text.
  5. **Token Hygiene & Graceful Degradation:** Register/refresh FCM token on login and `onTokenRefresh`; remove token on cloud sign-out/account delete; prune `UNREGISTERED`/`INVALID_ARGUMENT` tokens returned by FCM; swallow FCM transport errors with structured logging so core RPCs never fail due to push outages (`FR-059`).
- **Alternatives Rejected:** Firebase Cloud Functions trigger (requires Blaze credit card, violating `BC-001`); storing Firebase server key in Flutter client (critical security violation `NFR-007`); legacy FCM HTTP API (deprecated by Google).
- **Consequences:** `$0` background push, strict privacy on lock screens, 100% resilience when FCM is blocked by OEM battery savers (`RISK-011`).

---

## ADR-010: Automated Retention, Inactivity-Pause Mitigation & Weekly Logical DB Backup (`OQ-002`)
- **Context:** `FR-060` requires automated server-side hybrid retention independent of app opens. Supabase Free auto-pauses after **7 days of inactivity** (which pauses `pg_cron`) and has **no native daily DB backups** (`RISK-002`, `RISK-003`).
- **Decision (Resolves `OQ-002`):** Implement a **Dual-Trigger Zero-Budget Ops Pattern**:
  1. **Primary Trigger — `pg_cron` + `pg_net` (inside Supabase):** Daily at `03:00 UTC`, invokes Edge Function `retention-sweep` authenticated with a shared secret header (`X-Cron-Secret` stored in Supabase Vault + Edge Function Secret). Also schedules a weekly `pg_cron` maintenance statement: `DELETE FROM cron.job_run_details WHERE end_time < now() - interval '7 days';` so `pg_cron` logs never bloat the 500 MB DB cap.
  2. **Secondary Trigger & Keep-Alive — GitHub Actions Scheduled Workflow (`.github/workflows/ops-maintenance.yml`):**
     - **Daily (`03:30 UTC`):** Calls `retention-sweep` (idempotent — processes only remaining unpurged items and records a lightweight `ops_heartbeat` timestamp in Postgres). Because this is an *external* HTTPS request to Supabase, it simultaneously prevents the **7-day inactivity pause** (`RISK-002`) and acts as automatic failover if `pg_cron` missed a run.
     - **Weekly (Sunday `04:00 UTC`):** Runs `pg_dump --format=custom --no-owner` against the Supabase direct/session connection string (stored in GitHub Actions Encrypted Secrets), encrypts the dump with `openssl enc -aes-256-cbc -pbkdf2 -iter 600000 -salt` (`BACKUP_ENCRYPTION_KEY` secret — note: OpenSSL `enc` CLI does not support AEAD/GCM), and uploads as a **private GitHub Actions artifact** retained for 30 days (`RISK-003`, `$0`).
- **Alternatives Rejected:** Client-triggered retention cleanup (explicitly forbidden by BRD / Prompt 02 §7.12); `pg_cron`-only without external keep-alive (vulnerable to 7-day inactivity pause during holidays); paid backup add-on (violates `BC-001`).
- **Consequences:** Guaranteed daily retention enforcement, automated inactivity-pause immunity, and encrypted off-platform logical DB backups at `$0/month`.

---

## ADR-011: Prerequisite `BackupService` 5-Table & Transactional Hardening
- **Context:** `CSA-001 §4.5` and `BRD §3` (`FR-055`, `AC-026`) identified that existing `BackupService` (`lib/domain/services/backup_service.dart`) omits 5 tables (`Groups`, `GroupMembers`, `GroupScheduleSlots`, `ScheduleExceptions`, `JuzQuarterProgress`) and executes `restore()` outside `_db.transaction(...)`.
- **Decision:** Before adding `v11` online link metadata to `BackupService`:
  1. Bump JSON backup schema marker (`backupFormatVersion: 2`, while remaining 100% readable for unversioned `v1`–`v10` backups).
  2. Export & restore **all 17 existing tables** plus `v11` local link metadata (`Users.cloudUserId`, `Students.cloudStudentId`, `Students.cloudLinkId`, `Sessions.onlineSubmissionId`, `Sessions.source`, multi-row `SessionMemorizations.sortOrder`).
  3. Explicitly **exclude** ephemeral/cloud-managed tables from local JSON backups (`OnlineRecitationDrafts` audio file paths, `AudioCacheEntries`, cloud OAuth tokens, and cloud audio blobs — per `DEC-009` C1 & `RULE-018`). Also skip exporting static seeded reference tables (`MushafPages`, `JuzQuarters`) — re-verify they remain intact on restore.
  4. Wrap the entire `restore()` delete + insert sequence in `_db.transaction(() async { ... })` preserving static seeded tables (`Surahs`, `MushafPages`, `JuzQuarters`) untouched (avoiding SQLite FK `787` errors from `MushafPages`/`JuzQuarters → Surahs`) and clearing user tables in strict reverse-FK order (`ScheduleExceptions`, `GroupScheduleSlots`, `GroupMembers`, `SessionEvaluations`, `SessionRevisions`, `SessionMemorizations`, `SessionAttendances`, `MemorizedRanges`, `JuzQuarterProgress`, `Goals`, `Schedules`, `Sessions`, `Groups`, `Students`, `JuzSurahRanges`, `Users`) with parent-first insertion order.
- **Alternatives Rejected:** Leaving the 5-table bug unfixed (risks FK restore failures and silent data loss when teachers restore backups after adopting online features).
- **Consequences:** Atomic all-or-nothing local backup/restore; preserves backward compatibility with pre-`v10` backups; clean boundary between local backup and cloud re-sync.

---

## ADR-012: Golden Test Reconciliation & Multi-Layer Verification Strategy (`OQ-005`)
- **Context:** `test/widgets/shared_widgets_golden_test.dart` has 8 pre-existing ~0.18% pixel-diff failures on Windows (`CSA-001 §3.2`, `OQ-005`), causing `flutter test` to report 189/197 instead of 100% green.
- **Decision (Resolves `OQ-005`):**
  1. Reconcile the 8 pre-existing golden failures in Phase 0 (Repository Preparation) as a dedicated, isolated commit — either regenerating the baselines on the authoritative `windows-latest` CI toolchain or configuring a documented golden comparator tolerance (≤0.5% font anti-aliasing tolerance matching Flutter's cross-environment Cairo Skia rendering) — **never** deleting or skipping the golden tests (Global Rules §6).
  2. Establish a 5-layer verification pyramid in Gate D: (1) Dart unit/DAO/service/migration tests (`flutter test`), (2) Widget/RTL/Design-System tests, (3) Local Supabase CLI PostgreSQL + `pgTAP`/SQL RLS negative denial test suite (`AC-027`), (4) Deno Edge Function contract tests, and (5) Hosted-backend + two-physical-Android-device E2E & Tajweed listening gate (`AC-001`, `AC-015`).
- **Alternatives Rejected:** Deleting or skipping `shared_widgets_golden_test.dart` (violates Global Rules §6); ignoring pre-existing red CI tests (masks regressions during online feature development).
- **Consequences:** Clean 100% green baseline before writing the first line of online-recitation code.
