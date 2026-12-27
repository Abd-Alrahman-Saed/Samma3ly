# Samma3ly — Online Recitation Decision Register

- **Document ID:** DR-001
- **Status:** `APPROVED & FROZEN` (`BRD v1.0.0-approved` — `2026-12-09`)
- **Last Updated:** 2026-12-09
- **Governance:** Material business decisions are never resolved silently. Every `APPROVED` entry records the exact owner approval and evaluates cascading impacts on prior decisions and requirements.

### Gate Approval Records
- **Gate A — Discovery and Requirements Elicitation:** `APPROVED` (`2026-12-09`) — Owner stated: *"Gate A Approval: I hereby approve Gate A (Discovery and Requirements Elicitation). Please record Gate A approval and proceed to draft the complete Gate B BRD package."*
- **Gate B — BRD Approval and Freeze (`v1.0.0-approved`):** `APPROVED & FROZEN` (`2026-12-09`) — Owner stated: *"approve Gate B and authorize freezing BRD"*

---

## Decision Summary Index

| ID | Decision Title | Package | Status | Approved Option |
| :--- | :--- | :---: | :---: | :--- |
| **DEC-001** | Authentication Method & Account Recovery | 1 | `APPROVED` | Option A — Google Sign-In (OAuth) only for MVP |
| **DEC-002** | Role Architecture, Mode Switching & Offline Continuity | 1 | `APPROVED` | Option B — Dual-role cloud account with in-app mode switcher + Offline Teacher Mode |
| **DEC-003** | Teacher–Student Connection, Approval & Cardinality | 1 | `APPROVED` | Option A1 (revocable invite code + mandatory teacher approval) + Option B2 (strictly 1 active teacher per student in MVP) |
| **DEC-004** | Local Student Mapping & Relationship Termination | 1 | `APPROVED` | Option A1 (teacher explicitly links approved online student to existing local student or creates new) + Option B1 (soft-terminate, cancel/delete pending audio, keep published text evaluations read-only) |
| **DEC-005** | Quran Portion Representation & Pre-Assigned Tasks | 2 | `APPROVED` | Option A2 (canonical 604-page & 240-quarter Madinah Mushaf tables + Surah/Ayah/Full Surah + multi-surah segments) + Option B2 (Teacher-Assigned Recitation Tasks in MVP) |
| **DEC-006** | Audio Recording Format, Bitrate, Duration & Size Limits | 2 | `APPROVED` | Option A1 (AAC-LC mono `.m4a` targeting 48 kbps, gated by 32 vs 48 kbps real-device Tajweed listening test) + Option B2 (max 15 min / max 10 MB, server-enforced & configurable) |
| **DEC-007** | Submission Lifecycle, Withdrawal & Retake Linkage | 2 | `APPROVED` | Option A1 (delete drafts, cancel uploads, withdraw unreviewed `submitted` only) + Option B1 (one-tap retake linked via `parent_submission_id` & `attempt_number` after `يُعاد`) |
| **DEC-008** | Evaluation Model, Post-Publication Edits & Versioning | 2 | `APPROVED` | Option A1 (mandatory `اجتاز`/`يُعاد`, optional 4-criteria `0–10`, optional general notes, 0..N timestamped notes, draft save/resume) + Option B1 (post-publication teacher edits with `edit_version`, `edited_at`, `"تم التعديل"` badge & student notification) |
| **DEC-009** | Integration With Existing Local Sessions, Progress & Backup | 3 | `APPROVED` | Option A1 (idempotent auto-upsert linked local Session on publish/edit) + Option B1 (no progress on `يُعاد`; `ProgressService` via linked session on New Mem `اجتاز` + quick confirmation shortcut for `MemorizedRanges`/`JuzQuarterProgress`) + Option C1 (local JSON backup covers local data + link metadata only; 5-table/tx gap flagged as prerequisite hardening) |
| **DEC-010** | Audio Retention Policy, Unevaluated Audio & Quotas | 3 | `APPROVED` | Option A1 (hybrid retention: delete evaluated cloud audio 14 days post-publication, protect unevaluated up to 60d with reminders/warnings) + Option B1 (bounded local cache + explicit "Save copy to device") + Option C1 (server quotas: 4/day, 125/30d, 5 pending, 10 MB/file + 75% warning & 90% upload circuit breaker; amended 2026-12-27 from 3/day, 25/mo) |
| **DEC-011** | Notification Strategy (In-App + Realtime vs. FCM Push) | 3 | `APPROVED` | Option A — 3-layer zero-budget notifications in MVP (persistent in-app feed + Supabase Realtime + FCM background push via Firebase Spark `$0` & Edge Functions with graceful degradation) |
| **DEC-012** | Minors, Parental Consent & Account/Data Deletion Policy | 3 | `APPROVED` | Option A1 (age/guardian consent acknowledgement, explicit parent-operated Student Mode via parent Google account, Arabic recording/retention notice, strict cloud data minimization) + Option B1 (self-service in-app "حذف حسابي السحابي" deleting cloud audio/account/links while preserving local offline SQLite teacher data) |

---

## Package 1 — Identity, Roles & Teacher–Student Relationships (APPROVED)

### DEC-001 — Authentication Method & Account Recovery
- **Business Context:** Supabase's built-in email service is capped at 2 emails/hour and restricted to team members. Free SMTP relays (Brevo/Resend) require owning a custom domain for DMARC compliance, conflicting with BC-001 (no mandatory paid domain). SMS authentication is paid.
- **Options Considered:**
  - **Option A (Recommended & Approved):** Google Sign-In (OAuth) as the sole MVP cloud authentication method.
  - **Option B:** Google Sign-In + Email/Password via Gmail App-Password SMTP fallback.
  - **Option C:** Email/Password with Custom SMTP using a custom domain.
- **Advantages / Disadvantages of Approved Option:** Zero cost, zero credit card, zero domain, zero SMTP maintenance, native 1-tap Android auth, Google-managed account recovery. Disadvantage: requires a Google account (young minors without a personal Google account must be handled under `DEC-012`).
- **Cost Implications:** `$0` permanently.
- **Security & Privacy Implications:** Strongest zero-budget security posture; no app-managed passwords or password-reset attack surface; relies on Google OAuth + Supabase JWTs.
- **Impact on Existing Functionality:** None for offline-only teachers.
- **Dependencies:** Blocks `DEC-002`, `DEC-003`, `DEC-012`.
- **Approval Status:** `APPROVED`
- **Approval Evidence (`2026-12-09`):** Owner stated: *"DEC-001: Approved Option A (Google Sign-In / OAuth only for MVP)."*

---

### DEC-002 — Role Architecture, Mode Switching & Offline Teacher Continuity
- **Business Context:** Samma3ly currently launches directly into a passwordless offline local teacher workspace (`SetupScreen` -> `AppShell`). BC-002 & BC-004 mandate preserving offline teacher operation without forced cloud registration; BC-003 prefers a single Flutter app.
- **Options Considered:**
  - **Option A:** Single immutable per-account role (`teacher` or `student`) + Offline Teacher Mode.
  - **Option B (Approved):** Single cloud account can hold **both** `teacher` and `student` roles with an explicit in-app mode switcher, while preserving offline-only teacher mode without mandatory cloud sign-up.
- **Advantages / Disadvantages of Approved Option:** Supports real-world Quran educators who teach students while also reciting to a senior Sheikh on a single Google account. Trade-off: increases navigation, state-isolation, and authorization design care (requires explicit mode indicator and strict server-side self-linking guards).
- **Cost Implications:** `$0`.
- **Security & Privacy Implications (Cascading Impact):**
  1. Server-side RBAC/RLS **must not** rely on a single scalar role or the client's currently active UI mode; it must authorize every action via capability flags/roles **and** explicit relationship ownership (`teacher_id = auth.uid()` vs `student_id = auth.uid()`).
  2. Server-side constraints **must forbid self-linking and self-submission** (`teacher_id <> student_id`).
  3. Enabling Teacher vs. Student capability on an account must remain explicit and auditable; Teacher mode data and Student mode data must be visually and logically isolated in the UI to prevent accidental submissions or mode confusion.
- **Impact on Existing Functionality:** Existing offline teacher installations upgrade seamlessly into Offline Teacher Mode with zero login wall; online capabilities are opt-in via Google Sign-In.
- **Dependencies:** Depends on `DEC-001`; blocks `DEC-003`, `DEC-004`, `DEC-009`, `DEC-011`.
- **Approval Status:** `APPROVED`
- **Approval Evidence (`2026-12-09`):** Owner stated: *"DEC-002: Approved Option B (single cloud account can hold both teacher and student roles with an in-app mode switcher, while preserving offline-only teacher mode without mandatory cloud sign-up)."*

---

### DEC-003 — Teacher–Student Connection Mechanism, Approval & Cardinality
- **Business Context:** Teachers and students must form authorized links without a public directory (out of scope) or paid domain (required for Android App Links), while protecting teacher storage quotas from unauthorized uploads.
- **Options Considered:**
  - **Connection/Approval:** Option A1 (revocable invite code + mandatory teacher approval) vs Option A2 (auto-approve on code entry).
  - **Cardinality:** Option B1 (multi-teacher up to 5) vs Option B2 (strictly 1 active teacher per student in MVP; multi-teacher deferred post-MVP).
- **Approved Options:** **Option A1 + Option B2**.
- **Advantages / Disadvantages:** Invite codes work over WhatsApp/SMS/in-person with `$0` domain cost; mandatory teacher approval prevents unauthorized quota consumption; single active teacher keeps student submission UX simple (no teacher selector per upload). Disadvantage: students studying under two teachers simultaneously cannot link both in MVP (deferred post-MVP).
- **Cost Implications:** Mandatory approval protects the 1 GB free storage quota from unauthorized uploads.
- **Security & Privacy Implications (Cascading Impact):**
  1. Server-side constraint enforces **at most 1 active relationship (`status = 'active'`) per `student_id`** (and prevents sending a new request while an active relationship exists, or requires ending the current relationship first — exact state rule finalized in BRD).
  2. Server-side constraint enforces `teacher_id <> student_id` (required by `DEC-002` Option B).
  3. Underlying relationship model should still use a dedicated relationship entity/table (with a partial unique index for `status = 'active'`) so post-MVP multi-teacher expansion avoids a breaking schema rewrite.
- **Impact on Existing Functionality:** None on offline-only students.
- **Dependencies:** Depends on `DEC-001`, `DEC-002`; blocks `DEC-004`, `DEC-007`, `DEC-010`.
- **Approval Status:** `APPROVED`
- **Approval Evidence (`2026-12-09`):** Owner stated: *"DEC-003: Approved Option A1 (revocable invite code + mandatory teacher approval) and Option B2 (strictly 1 active teacher per student in MVP to keep the UX and model simple; multi-teacher deferred post-MVP)."*

---

### DEC-004 — Local Student Mapping & Relationship Termination
- **Business Context:** Existing teachers hold local `Students` records (auto-increment integer IDs, sessions, goals, progress). Connecting online students must prevent duplicate records and unauthorized hijacking of local histories, and ending a relationship must handle pending audio and historical feedback cleanly.
- **Options Considered:**
  - **Mapping:** Option A1 (teacher explicitly links approved online student to an existing local student or creates a new local student) vs Option A2 (keep online students completely separate).
  - **Termination:** Option B1 (soft-terminate relationship, block new submissions, cancel/delete pending unevaluated audio, preserve read-only published textual evaluations) vs Option B2 (hard-delete all history on unlink).
- **Approved Options:** **Option A1 + Option B1**.
- **Advantages / Disadvantages:** Eliminates duplicate student records and prevents automatic name/phone mis-matching; preserves student learning history and teacher audit trail while immediately terminating ongoing access and reclaiming pending audio storage.
- **Cost Implications:** Cancelling/deleting unevaluated pending audio on termination immediately frees cloud storage.
- **Security & Privacy Implications (Cascading Impact):**
  1. Teacher-only explicit linking guarantees a student cannot claim or view another student's local history.
  2. Local-to-online binding is strictly **1-to-1 per teacher** (one local student maps to at most one cloud student account, preventing accidental cross-student data merging).
  3. Under `DEC-003` Option B2, if a student ends a relationship with Teacher 1 and connects to Teacher 2, Teacher 1's published text evaluations remain read-only for the student, while Teacher 2 has zero access to Teacher 1's evaluations or audio.
  4. If a student later reconnects with the *same* teacher, the teacher can re-bind to the existing local student record without duplication.
- **Impact on Existing Functionality:** Requires a nullable local-to-cloud mapping column/table in a future Drift migration; unlinked offline students remain unaffected.
- **Dependencies:** Depends on `DEC-002`, `DEC-003`; blocks `DEC-009`, `DEC-010`, `DEC-012`.
- **Approval Status:** `APPROVED`
- **Approval Evidence (`2026-12-09`):** Owner stated: *"DEC-004: Approved Option A1 (teacher explicitly links approved online student to an existing local student or creates a new one) and Option B1 (soft-terminate relationship, cancel/delete pending unevaluated audio, keep published textual evaluations read-only)."*

---

## Package 2 — Core Recitation Workflow (APPROVED)

### DEC-005 — Quran Portion Representation & Pre-Assigned Recitation Tasks
- **Business Context:** The repository currently seeds `Surahs` (114 rows with `ayahCount`) and `JuzSurahRanges` (135 rows mapping Juz `1..30` to `surahId/fromAyah/toAyah`), plus `isFullSurah` (`QuranUtils.rangeLabel`). It does **not** contain a Mushaf page table (`1..604`) or a Juz-quarter-to-Ayah mapping table (manual `JuzQuarterProgress` stores only `(juzNumber, quarterIndex)`). Supporting conflicting representations without a canonical model risks mismatches between online submissions, local `SessionMemorizations`/`SessionRevisions`, and `ProgressService`.
- **Options Considered:**
  - **Portion Representation:** Option A1 (Surah+Ayah + Full Surah only in MVP), **Option A2 (Approved)** (source, verify, and seed canonical Madinah Mushaf 604-page and 240-quarter lookup tables alongside Surah + Ayah / Full Surah selection, supporting multi-surah segments), Option A3 (free-text only).
  - **Pre-Assigned Tasks:** Option B1 (student-initiated only in MVP), **Option B2 (Approved)** (include Teacher-Assigned Recitation Tasks in MVP alongside ad-hoc student submissions).
- **Approved Options:** **Option A2 + Option B2**.
- **Advantages / Disadvantages:** Matches how real Quran circles assign and recite (by Mushaf pages, Hizb quarters, or Surah/Ayah ranges) and gives teachers structured assignment tracking in MVP. Trade-off: increases MVP scope (requires verified 604-page & 240-quarter Hafs lookup tables, multi-surah segment representation, and an assignment lifecycle).
- **Cost Implications:** `$0` (small static lookup metadata + lightweight assignment rows in Postgres).
- **Security & Privacy Implications:** Server-side range validation against the canonical Madinah Mushaf reference tables prevents malformed or out-of-bounds Quran references; only an active linked teacher may assign tasks to a student.
- **Impact on Existing Functionality & Cascading Impacts:**
  1. **Canonical Resolution Rule:** Every recitation or assignment stores BOTH the user's selection metadata (`selection_mode`: `surah_ayah | full_surah | page_range | juz_quarter`, plus e.g. `from_page..to_page` or `juz_number + from_quarter..to_quarter`) AND the **resolved canonical ordered list of `1..N` `(surah_id, from_ayah, to_ayah)` segments**, eliminating conflicts across representations.
  2. **Dataset Verification Gate:** The 604-page and 240-quarter Madinah 15-line Hafs lookup tables must be cross-verified programmatically against at least two authoritative open Quran metadata sources (matching the discipline used for `_juzRangeData` in `app_database.dart`).
  3. **Multi-Surah Local Integration (`DEC-009`):** Because existing `SessionMemorizations` enforces `session_id UNIQUE` (single surah per individual session) while a Mushaf page/quarter can span 2–3 surahs, `DEC-009` must define how multi-surah new-memorization recitations map into local sessions without breaking v1–v10 backup compatibility.
  4. **Assignment Lifecycle & Termination (`DEC-004`):** Ending a teacher–student relationship must cancel any open/pending assignments (`status = 'cancelled'`) while keeping completed assignment history read-only.
  5. **Notifications (`DEC-011`):** Adds a mandatory notification event for **"New recitation task assigned by teacher"**.
- **Dependencies:** Depends on `DEC-003`; blocks `DEC-007`, `DEC-008`, `DEC-009`, `DEC-011`.
- **Approval Status:** `APPROVED`
- **Approval Evidence (`2026-12-09`):** Owner stated: *"DEC-005: Approved Option A2 (source, verify, and seed canonical Madinah Mushaf 604-page and 240-quarter lookup tables alongside Surah + Ayah / Full Surah selection, supporting multi-surah segments) and Option B2 (include Teacher-Assigned Recitation Tasks in MVP alongside ad-hoc student submissions)."*

---

### DEC-006 — Audio Recording Quality, Bitrate, Max Duration & File-Size Limits
- **Business Context:** Audio must preserve Tajweed clarity (*makharij*, *ghunnah*, *madd*) while respecting Supabase Free's **1 GB storage** and **5 GB/mo egress** caps (BC-001). Android hardware encoders natively support AAC-LC in `.m4a` containers (seekable in `just_audio`), though some devices handle `48 kbps` more reliably and crisply than `32 kbps`.
- **Options Considered:**
  - **Format & Bitrate:** **Option A1 (Approved)** (AAC-LC mono `.m4a` targeting 48 kbps, gated by a real-device 32 vs 48 kbps Tajweed listening test), Option A2 (locked 32 kbps), Option A3 (64 kbps).
  - **Duration & File-Size Caps:** Option B1 (10 min / 6 MB), **Option B2 (Approved)** (max 15 minutes / max 10 MB, server-enforced and configurable), Option B3 (5 min / 3 MB).
- **Approved Options:** **Option A1 + Option B2**.
- **Advantages / Disadvantages:** Prioritizes acceptable Tajweed assessment quality over aggressive compression and accommodates longer revision sessions (up to 15 min). Trade-off: higher per-file footprint (~1.5 MB avg for 4 min, up to 10 MB max) shrinks flat-30-day free-tier headcount from ~83 students (`32 kbps`) to **~55 students (`48 kbps`)**, making strict per-user quotas and post-evaluation retention rules (`DEC-010`) essential.
- **Cost Implications (Cascading Impact on Capacity Analysis):**
  - Pilot (15 students, 12 rec/mo, 4 min avg): `~270 MB/mo` at 48 kbps (27% of Supabase Free 1 GB storage — 3.7× headroom; ~540 MB egress at 2× remote downloads = 10.8% of 5 GB).
  - Single worst-case 15-min recording: `~5.4–5.6 MB` at 48 kbps (`~7.2 MB` if device encoder defaults to 64 kbps), cleanly within the 10 MB cap.
- **Security & Privacy Implications:** Server-enforced MIME/magic-byte check (`audio/mp4` / `.m4a`) and hard configurable 10 MB / 15-min validation prevent storage exhaustion and arbitrary file uploads.
- **Impact on Existing Functionality:** None (net-new audio capability; adds Android `RECORD_AUDIO` runtime permission with clear Arabic rationale).
- **Dependencies:** Blocks `DEC-007`, `DEC-010`, and final `COST_AND_CAPACITY_ANALYSIS.md`.
- **Approval Status:** `APPROVED`
- **Approval Evidence (`2026-12-09`):** Owner stated: *"DEC-006: Approved Option A1 (AAC-LC mono .m4a targeting 48 kbps, gated by a real-device 32 vs 48 kbps Tajweed listening test) and Option B2 (max 15 minutes / max 10 MB, server-enforced and configurable)."*

---

### DEC-007 — Submission Lifecycle, Withdrawal & Retake Linkage
- **Business Context:** Asynchronous uploads over unreliable mobile networks require a deterministic state machine so a submission never appears "delivered" until both metadata and audio are validated server-side, alongside clear withdrawal and retake-linkage rules.
- **Options Considered:**
  - **Withdrawal Policy:** **Option A1 (Approved)** (delete local drafts freely, cancel in-flight uploads, withdraw `submitted` recitations only while still unreviewed; blocked once `in_review` or `evaluated`), Option A2 (no withdrawal after submission), Option A3 (delete anytime).
  - **Retake Linkage:** **Option B1 (Approved)** (one-tap retake pre-filling portion and linked via `parent_submission_id` & `attempt_number` after `يُعاد`), Option B2 (standalone submissions).
- **Approved Options:** **Option A1 + Option B1**.
- **Advantages / Disadvantages:** Immediately reclaims free-tier audio storage on mistaken uploads while protecting teacher work in progress and published history; builds a clear attempt chain across retries.
- **Cost Implications:** Immediate cloud audio deletion on withdrawal conserves 1 GB storage quota.
- **Security & Privacy Implications (Cascading Impact):**
  1. Server-side state machine enforces valid transitions and idempotency keys (`client_submission_id`) to prevent duplicate submissions or premature "delivered" status.
  2. When a retake is launched from an assignment-linked submission (`DEC-005` B2), the retake **inherits `assignment_id`** so the assignment tracks through to final completion (`اجتاز`).
- **Impact on Existing Functionality:** Aligns cleanly with Samma3ly's existing `RecitationOutcome.repeat` (`يُعاد`).
- **Dependencies:** Depends on `DEC-003`, `DEC-005`, `DEC-006`; blocks `DEC-008`, `DEC-009`, `DEC-010`.
- **Approval Status:** `APPROVED`
- **Approval Evidence (`2026-12-09`):** Owner stated: *"DEC-007: Approved Option A1 (student can delete drafts, cancel uploads, and withdraw unreviewed submissions only) and Option B1 (one-tap retake linked via parent_submission_id and attempt_number after يُعاد)."*

---

### DEC-008 — Evaluation Model, Post-Publication Edits & Versioning
- **Business Context:** Existing Samma3ly evaluates on 4 criteria (`الحفظ`, `التجويد`, `الطلاقة`, `التشكيل`) from `0.0–10.0` plus an independent quick outcome (`اجتاز` / `يُعاد`). Online recitation adds general feedback and timestamped audio notes, and must clarify post-publication edit rights.
- **Options Considered:**
  - **Evaluation Structure:** **Option A1 (Approved)** (mandatory `اجتاز`/`يُعاد` outcome, optional 4-criteria `0.0–10.0` scores via `GradeUtils`, optional general notes, 0..N timestamped notes, draft save/resume), Option A2 (mandatory numeric scores).
  - **Post-Publication Edits:** **Option B1 (Approved)** (allow teacher edits after publication with `edit_version` counter, `edited_at`, `"تم التعديل"` badge, and student notification; full snapshot diffs deferred post-MVP), Option B2 (strictly immutable), Option B3 (full snapshot history).
- **Approved Options:** **Option A1 + Option B1**.
- **Advantages / Disadvantages:** 100% consistent with existing Samma3ly terminology and scale; pragmatic teacher error-correction with student transparency.
- **Cost Implications:** Negligible text/JSON DB footprint (~1–2 KB/evaluation).
- **Security & Privacy Implications (Cascading Impact):**
  1. Only the submission's authorized `teacher_id` may author, save drafts of, publish, or edit an evaluation; students have strictly read-only access and only after `status = 'published'`.
  2. If a teacher edits a published evaluation (`DEC-008` B1) that was previously synced into a local teacher `Session` (`DEC-009`), the local session **must be updated idempotently** (never duplicated), and if an outcome flips between `يُعاد` and `اجتاز`, linked assignment status (`DEC-005` B2) must update consistently.
- **Impact on Existing Functionality:** Zero conflicting evaluation systems; directly extends `GradeUtils` and `RecitationOutcome`.
- **Dependencies:** Depends on `DEC-005`, `DEC-007`; blocks `DEC-009`, `DEC-011`.
- **Approval Status:** `APPROVED`
- **Approval Evidence (`2026-12-09`):** Owner stated: *"DEC-008: Approved Option A1 (mandatory اجتاز/يُعاد outcome, optional 4-criteria 0–10 scores, optional general notes, 0..N timestamped notes, draft save/resume) and Option B1 (allow post-publication teacher edits with edit_version, edited_at, "تم التعديل" badge, and student notification; defer full snapshot history post-MVP)."*

---

## Package 3 — Integration, Retention, Notifications & Privacy (APPROVED)

### DEC-009 — Integration With Existing Local Sessions, Memorization Progress, Reports & Backup/Restore
- **Business Context:** Existing Samma3ly stores individual sessions (`Sessions` + `SessionMemorizations` [1:1 `session_id UNIQUE`] + `SessionRevisions` [1:N] + `SessionEvaluations` + `SessionAttendances`), maintains two separate progress systems (`ProgressService`/`MemorizedRanges` computed from sessions vs. manual `JuzQuarterProgress` 240 quarters), builds `ReportsScreen` over `Sessions`, and uses local JSON `BackupService` (currently missing 5 tables). With `DEC-005` A2 (multi-surah segments per recitation) and `DEC-008` B1 (post-publication edits), we must avoid duplicate sessions, conflicting progress truth, or broken backups.
- **Approved Options:** **Option A1 + Option B1 + Option C1**
  - **Local Session Generation (`A1`):** Auto-upsert a linked local individual `Session` (idempotently keyed by `online_submission_id`) only upon teacher evaluation publication/edit when the online student is linked locally (`DEC-004`). Multi-surah new-memorization segments (`DEC-005` A2) must be stored cleanly without breaking single-surah sessions or v1–v10 backup compatibility.
  - **Memorization Progress (`B1`):** Never advance progress on `يُعاد` and never silently auto-mark manual `JuzQuarterProgress` quarters. On New Memorization `اجتاز`, update `ProgressService` via the linked local session and present a quick teacher confirmation shortcut to mark `MemorizedRanges` / `JuzQuarterProgress` quarters.
  - **Backup & Restore (`C1`):** Local JSON `BackupService` covers offline local teacher data + link metadata only (excluding cloud audio blobs and cloud auth tokens); existing 5-table omission and non-transactional `restore()` are flagged as prerequisite hardening.
- **Cost / Security / Impact:** `$0`; local backups exclude cloud tokens/audio; online evaluations flow into Reports & Student History without double-counting.
- **Dependencies:** Depends on `DEC-004`, `DEC-005`, `DEC-008`.
- **Approval Status:** `APPROVED`
- **Approval Evidence (`2026-12-09`):** Owner stated: *"DEC-009: Approved Option A1 (auto-upsert linked local individual Session idempotently on evaluation publication/edit), Option B1 (never advance progress on يُعاد; update ProgressService via linked session on New Memorization اجتاز and show quick teacher confirmation shortcut to mark MemorizedRanges / JuzQuarterProgress quarters), and Option C1 (local JSON BackupService covers offline local teacher data + link metadata only, excluding cloud audio/auth tokens, with existing 5-table/transactional gap flagged as prerequisite hardening)."*

---

### DEC-010 — Cloud Audio Retention Policy, Unevaluated Audio Rule & Storage/Rate Quotas
- **Business Context:** Under `DEC-006` (48 kbps target ≈ 1.5 MB / 4 min, max 15 min / 10 MB), Supabase Free's **1 GB storage** requires hybrid retention and strict quotas to maintain `$0/month` headroom while protecting unevaluated recordings and preserving textual feedback permanently.
- **Approved Options:** **Option A1 + Option B1 + Option C1**
  - **Hybrid Retention (`A1`):** Auto-delete evaluated cloud audio **14 days post-publication** (textual feedback remains permanently); protect unevaluated (`submitted`/`in_review`) audio up to **60 days** with teacher reminders at day 7 & 14 and both-party pre-expiry warning at day 45; purge orphaned uploads after 24h. Enforced server-side independently of app opens.
  - **Caching & Local Save (`B1`):** Bounded local playback cache (eliminating repeat download egress) + explicit **"Save copy to device"** option before expiry with explicit privacy notice.
  - **Quotas & Circuit Breaker (`C1`):** Server-enforced configurable per-student limits (**4/day**, **125/rolling 30 days**, **5 concurrent unevaluated**, **10 MB/file**) + global storage circuit breaker (**75% / 750 MB** operator warning; **90% / 900 MB** graceful upload block while reads, evaluations, and offline mode continue). *(Amended `2026-12-27` via migration `0025_update_recitation_quotas.sql` from `3/day`, `25/rolling 30 days` so daily streaks are never interrupted.)*
- **Cost / Security / Impact:** Keeps operation strictly `$0` with ~93–104 student headroom at 48 kbps (~140–156 at 32 kbps) and zero billable overages.
- **Dependencies:** Depends on `DEC-004`, `DEC-006`, `DEC-007`; directly governs `COST_AND_CAPACITY_ANALYSIS.md`.
- **Approval Status:** `APPROVED`
- **Approval Evidence (`2026-12-09`):** Owner stated: *"DEC-010: Approved Option A1 (hybrid retention: delete evaluated cloud audio 14 days post-publication while keeping text feedback forever; protect unevaluated audio up to 60 days with reminders/warnings), Option B1 (bounded local playback cache + explicit "Save copy to device" with privacy notice), and Option C1 (server-enforced quotas: 3/day, 25/mo, 5 concurrent unevaluated, 10 MB/file + 75% warning & 90% upload circuit breaker)."*

---

### DEC-011 — Notification Strategy (In-App + Realtime vs. Background Push Notifications)
- **Business Context:** Online workflows generate 9 notification event types (requests, approvals/rejections, termination, assignments, submissions, published/edited evaluations, retakes, pending/expiry alerts). Push must never be a single point of failure.
- **Approved Option:** **Option A** — 3-Layer Zero-Budget Notification Strategy in MVP: Persistent In-App Notification Feed (authoritative) + Supabase Realtime live updates + FCM background push via Firebase Spark (`$0`, no credit card) dispatched from Supabase Edge Functions (metadata-only payloads; graceful degradation if FCM fails or permissions are denied).
- **Cost / Security / Impact:** `$0`; reuses existing Android `POST_NOTIFICATIONS` permission without replacing local `NotificationService` review/group reminders.
- **Dependencies:** Depends on `DEC-002`, `DEC-005`, `DEC-008`, `DEC-010`.
- **Approval Status:** `APPROVED`
- **Approval Evidence (`2026-12-09`):** Owner stated: *"DEC-011: Approved Option A (3-layer zero-budget notifications in MVP: persistent in-app feed + Supabase Realtime + FCM background push via Firebase Spark $0 & Supabase Edge Functions with graceful degradation)."*

---

### DEC-012 — Minors, Parental Consent & Cloud Account/Data Deletion Policy
- **Business Context:** Many Quran students are minors whose voice recordings are personal data and who may not have personal Google accounts (`DEC-001`).
- **Approved Options:** **Option A1 + Option B1**
  - **Minors & Privacy (`A1`):** Explicit age/guardian consent acknowledgement during student onboarding, explicit support for parent-operated Student Mode via a parent's Google account, concise Arabic recording/retention privacy notice prior to first recording, and strict cloud data minimization (never sync local teacher PII such as phone, home address, or parent phone to the cloud).
  - **Self-Service Deletion (`B1`):** In-app **"حذف حسابي السحابي"** flow with destructive confirmation that revokes tokens/FCM, purges owned cloud audio, ends active links, cancels pending assignments/submissions, and deletes cloud profile/auth — while strictly preserving on-device local offline SQLite teacher data.
- **Cost / Security / Impact:** `$0`; strongest privacy/minimization posture while protecting teacher offline data (`BC-002`).
- **Dependencies:** Depends on `DEC-001`, `DEC-002`, `DEC-004`, `DEC-010`.
- **Approval Status:** `APPROVED`
- **Approval Evidence (`2026-12-09`):** Owner stated: *"DEC-012: Approved Option A1 (age/guardian consent acknowledgement, explicit parent-operated Student Mode via parent Google account, Arabic recording/retention notice, strict cloud data minimization) and Option B1 (self-service in-app "حذف حسابي السحابي" deleting cloud audio/account/links while preserving local offline SQLite teacher data)."*
