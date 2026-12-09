# Samma3ly — Online Recitation Decision Register

- **Document ID:** DR-001
- **Status:** Living Document (Gate A — Elicitation in Progress)
- **Last Updated:** 2026-12-09
- **Governance:** Material business decisions are never resolved silently. Every `APPROVED` entry records the exact owner approval and evaluates cascading impacts on prior decisions and requirements.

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
| **DEC-009** | Integration With Existing Local Sessions, Progress & Backup | 3 | `PENDING` | — |
| **DEC-010** | Audio Retention Policy, Unevaluated Audio & Quotas | 3 | `PENDING` | — |
| **DEC-011** | Notification Strategy (In-App + Realtime vs. FCM Push) | 3 | `PENDING` | — |
| **DEC-012** | Minors, Parental Consent & Account/Data Deletion Policy | 3 | `PENDING` | — |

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

## Package 3 — Integration, Retention, Notifications & Privacy (PENDING OWNER DECISION)

### DEC-009 — Integration With Existing Local Sessions, Memorization Progress, Reports & Backup/Restore
- **Business Context:** Existing Samma3ly stores individual sessions (`Sessions` + `SessionMemorizations` [1:1 `session_id UNIQUE`] + `SessionRevisions` [1:N] + `SessionEvaluations` + `SessionAttendances`), maintains two separate progress systems (`ProgressService`/`MemorizedRanges` computed from sessions vs. manual `JuzQuarterProgress` 240 quarters), builds `ReportsScreen` over `Sessions`, and uses local JSON `BackupService` (currently missing 5 tables). With `DEC-005` A2 (multi-surah segments per recitation) and `DEC-008` B1 (post-publication edits), we must avoid duplicate sessions, conflicting progress truth, or broken backups.
- **Options:**
  - **Local Session Generation:**
    - **Option A1 (Recommended):** **Automatically upsert a linked local individual `Session`** (keyed by `online_submission_id` for idempotency) **only upon teacher evaluation publication** (never on raw student upload), when the online student is linked to a local `Student` (`DEC-004`). Post-publication edits (`DEC-008` B1) idempotently update that same linked session. Multi-surah new-memorization recitations (`DEC-005` A2) are represented cleanly without breaking existing single-surah sessions or v1–v10 backup compatibility.
    - **Option A2:** **Manual one-tap "Record to Local Session"** action after evaluation publication (teacher opts in per evaluation).
    - **Option A3:** Keep online recitations completely isolated from local `Sessions` (local reports and student history exclude online recitations).
  - **Memorization Progress Update (`ProgressService`, `MemorizedRanges`, `JuzQuarterProgress`):**
    - **Option B1 (Recommended):** **Never advance progress on `يُعاد` (Needs Repeat)** and **never silently auto-mark manual `JuzQuarterProgress` quarters** (preserving the teacher's manual-quarter control). When a **New Memorization** online recitation is published with **`اجتاز` (Passed)**: (a) `ProgressService` naturally reflects the linked local session (per `A1`), AND (b) offer the teacher a quick **confirmation prompt / shortcut** to update `MemorizedRanges` and/or corresponding `JuzQuarterProgress` quarters (using the canonical 240-quarter table from `DEC-005` A2!).
    - **Option B2:** Automatically mark `MemorizedRanges` and corresponding `JuzQuarterProgress` quarters as completed whenever New Memorization is published with `اجتاز` (no confirmation).
    - **Option B3:** Never update `ProgressService`, `MemorizedRanges`, or `JuzQuarterProgress` from online recitations.
  - **Backup & Restore Boundary:**
    - **Option C1 (Recommended):** Local JSON `BackupService` covers **local offline teacher data only** (explicitly excluding cloud audio files and cloud auth credentials); cloud recitation history lives canonically in cloud PostgreSQL and re-syncs upon sign-in. Local backup/restore must preserve local-to-cloud student/session link metadata cleanly (and the existing 5-table backup gap + transactional restore is flagged as a prerequisite hardening item).
    - **Option C2:** Bundle downloaded cloud audio files inside local JSON/ZIP backups.
- **Advantages / Disadvantages:** `A1 + B1 + C1` satisfies Business Objective #13 seamlessly, makes online recitations immediately visible in existing Reports/Dashboard/Student History without double-counting, and avoids silently overriding manual teacher-controlled quarters or bloating local backup files with audio blobs.
- **Cost Implications:** `$0`.
- **Security & Privacy Implications:** Local JSON backups never contain cloud OAuth tokens or raw student audio blobs (`C1`).
- **Impact on Existing Functionality:** Preserves existing manual `JuzQuarterProgress` semantics (`B1`) and backward-compatible local backups (`C1`); ensures online evaluations feed into existing Reports (`A1`).
- **Recommendation:** **Option A1 + Option B1 + Option C1**.
- **Dependencies:** Depends on `DEC-004`, `DEC-005`, `DEC-008`.
- **Approval Status:** `PENDING`

---

### DEC-010 — Cloud Audio Retention Policy, Unevaluated Audio Rule & Storage/Rate Quotas
- **Business Context:** Under `DEC-006` (48 kbps target ≈ 1.5 MB / 4 min, max 15 min / 10 MB), Supabase Free's **1 GB storage** holds ~55 active students at flat 30-day retention — or **~100–120+ students** if evaluated cloud audio expires sooner while keeping textual evaluations permanently. Requirement 5.11 prohibits deleting unevaluated recordings without an explicitly approved policy and requires retention enforcement independent of app opens.
- **Options:**
  - **Cloud Audio Retention Duration:**
    - **Option A1 (Recommended — Hybrid Retention):**
      - **Evaluated recordings:** Auto-delete cloud audio **14 days after evaluation publication** (giving the student 2 weeks to review timestamped audio feedback and optionally save a local copy; textual scores, notes, and timestamps remain permanently).
      - **Unevaluated (`submitted` / `in_review`) recordings:** Protected from normal short expiry — retained up to **60 days** (with teacher reminder alerts at day 7 & day 14 and a pre-expiry warning to both parties at day 45 so permanently abandoned recordings cannot deadlock the 1 GB storage cap).
    - **Option A2 (Flat 30-Day Retention):** Auto-delete evaluated cloud audio **30 days after submission**; retain unevaluated recordings up to 60 days (or indefinitely — warning: indefinite retention risks permanent storage exhaustion if a teacher goes inactive).
    - **Option A3 (Aggressive 7-Day Post-Evaluation):** Auto-delete evaluated cloud audio **7 days after evaluation publication**; retain unevaluated recordings up to 30 days.
  - **Local Audio Caching & Download:**
    - **Option B1 (Recommended):** Transparently cache played `.m4a` files in bounded app cache (eliminating repeat cloud egress on teacher replays/seeks), **plus** an explicit **"Save copy to device"** option for student/teacher before cloud expiry (with a clear privacy notice that saved local copies are excluded from cloud deletion and JSON backups).
    - **Option B2:** Bounded temporary playback cache only; no explicit "Save copy to device" feature.
  - **Server-Enforced Quotas & Quota-Exhaustion Behavior (BC-001 Guardrails):**
    - **Option C1 (Recommended):** Enforce configurable server-side quotas:
      - Per student: max **3 submissions/day**, max **25 submissions/month**, max **5 concurrent unevaluated submissions**, max **10 MB/file** (`DEC-006`).
      - Global storage circuit breaker: operator alert at **75% (750 MB)**; gracefully block new audio uploads at **90% (900 MB)** with a clear Arabic explanation while keeping all read operations, evaluations, and offline functionality working (zero billable overages).
    - **Option C2:** Rely exclusively on Supabase platform freeze at 100% (1 GB) without app-level per-student or 90% circuit-breaker limits.
- **Advantages / Disadvantages:** `A1 + B1 + C1` roughly doubles Supabase Free capacity (~100–120 students at 48 kbps instead of ~55), prevents repeat-playback egress spikes, protects unevaluated recordings fairly without allowing permanent deadlocks, and prevents unexpected platform lockouts.
- **Cost Implications:** Keeps operation strictly at `$0` (hard-prevents overage/platform lockouts) and maximizes active student headroom on Supabase Free.
- **Security & Privacy Implications:** Automated server-side scheduled purge (`pg_cron` + Edge Function) enforces data minimization of student voice recordings without waiting for users to open the app.
- **Impact on Existing Functionality:** None on offline features; offline teacher app stays 100% functional even if cloud storage hits the 90% upload circuit breaker.
- **Recommendation:** **Option A1 + Option B1 + Option C1**.
- **Dependencies:** Depends on `DEC-004`, `DEC-006`, `DEC-007`; directly governs `COST_AND_CAPACITY_ANALYSIS.md`.
- **Approval Status:** `PENDING`

---

### DEC-011 — Notification Strategy (In-App + Realtime vs. Background Push Notifications)
- **Business Context:** Online workflows generate 7 core notification events: (1) connection request, (2) connection accepted/rejected, (3) new teacher-assigned task (`DEC-005` B2), (4) new student submission, (5) published evaluation, (6) edited evaluation (`DEC-008` B1), (7) retake requested (`يُعاد`). Requirement 5.10 mandates that notifications must never be the sole discovery mechanism and the workflow must survive push failures. FCM is verified `$0` on Firebase Spark (no credit card / no Blaze required).
- **Options:**
  - **Option A (Recommended):** **3-Layer Zero-Budget Notification Strategy in MVP** — Persistent In-App Notification Feed (authoritative) + Supabase Realtime live UI updates + Background Push Notifications via **FCM (Firebase Spark `$0`)** dispatched from Supabase Edge Functions (with graceful degradation if FCM fails or permission is denied).
  - **Option B:** Persistent In-App Notification Feed + Supabase Realtime **only** in MVP (defer FCM background push to post-MVP).
- **Advantages / Disadvantages:** Option A actually eliminates the need for students/teachers to message each other on WhatsApp ("I sent my recitation!") when the app is closed, at `$0` cost. Option B avoids Firebase project setup in MVP but degrades asynchronous responsiveness.
- **Cost Implications:** `$0` for both options (FCM Spark = `$0`, Supabase Edge Functions = 500K/mo free).
- **Security & Privacy Implications:** Push payloads contain **metadata only** (no sensitive PII, no audio URLs, no detailed scores/notes on lock screens); device tokens are bound to authenticated user IDs and purged on logout/account deletion.
- **Impact on Existing Functionality:** Reuses existing Android `POST_NOTIFICATIONS` permission (`AndroidManifest.xml`) and complements local `NotificationService` review/group reminders without replacing them.
- **Recommendation:** **Option A**.
- **Dependencies:** Depends on `DEC-002`, `DEC-005`, `DEC-008`.
- **Approval Status:** `PENDING`

---

### DEC-012 — Minors, Parental Consent & Cloud Account/Data Deletion Policy
- **Business Context:** Many Quran students are minors (under 13–18) whose voice recordings are personal data and who may not hold a personal Google account (`DEC-001`). Section 6.2 mandates recording consent, data minimization, appropriate treatment of minors, parental consent, and account/recording deletion.
- **Options:**
  - **Minors & Parental Consent:**
    - **Option A1 (Recommended):** During Student onboarding, require explicit **age/guardian acknowledgement** (if the student is a minor, require explicit **parent/guardian consent confirmation** and explicitly support a parent/guardian operating Student Mode via the parent's Google account on behalf of their child), show a concise Arabic **Recording Privacy & Audio Retention Notice** before first recording, and enforce **strict cloud data minimization** (sync only display name, Google auth identity, optional guardian-consent flag, and recitation records — **never** upload local teacher student PII such as phone numbers, home addresses, or parent phone numbers to the cloud).
    - **Option A2:** Restrict online accounts strictly to users aged 18+ (excludes young Quran students).
  - **Account & Recording Deletion:**
    - **Option B1 (Recommended):** Provide an in-app self-service **"حذف حسابي السحابي" (Delete My Online Account)** workflow (with explicit destructive confirmation) that: (1) immediately signs out and revokes tokens/FCM tokens, (2) deletes all cloud audio files owned by the user, (3) terminates all active relationships and cancels pending assignments/submissions, (4) permanently deletes the user's cloud profile and auth account — while **explicitly preserving the teacher's local offline SQLite database** on-device (never wiping offline local records during cloud account deletion).
    - **Option B2:** Handle account deletion manually via external contact/email instead of self-service in-app.
- **Advantages / Disadvantages:** `A1 + B1` is practical and ethical for Quran circles with children, minimizes cloud PII exposure, complies with Google Play/modern privacy expectations for future distribution, and keeps local offline teacher data safe from accidental cloud deletion.
- **Cost Implications:** `$0` (deleting cloud audio/records reduces storage usage).
- **Security & Privacy Implications:** Strongest data minimization (zero phone/address PII in cloud), verifiable consent audit timestamp, full self-service right-to-erasure for cloud voice data.
- **Impact on Existing Functionality:** Zero impact on local offline teacher student records (`Students.phone`, `address`, `parentPhone` stay 100% device-local).
- **Recommendation:** **Option A1 + Option B1**.
- **Dependencies:** Depends on `DEC-001`, `DEC-002`, `DEC-004`, `DEC-010`.
- **Approval Status:** `PENDING`
