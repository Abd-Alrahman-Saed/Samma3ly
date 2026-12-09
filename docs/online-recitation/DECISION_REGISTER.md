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
| **DEC-005** | Quran Portion Representation & Pre-Assigned Tasks | 2 | `PENDING` | — |
| **DEC-006** | Audio Recording Format, Bitrate, Duration & Size Limits | 2 | `PENDING` | — |
| **DEC-007** | Submission Lifecycle, Withdrawal & Retake Linkage | 2 | `PENDING` | — |
| **DEC-008** | Evaluation Model, Post-Publication Edits & Versioning | 2 | `PENDING` | — |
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

## Package 2 — Core Recitation Workflow (PENDING OWNER DECISION)

### DEC-005 — Quran Portion Representation & Pre-Assigned Recitation Tasks
- **Business Context:** The repository currently seeds `Surahs` (114 rows with `ayahCount`) and `JuzSurahRanges` (135 rows mapping Juz `1..30` to `surahId/fromAyah/toAyah`), plus `isFullSurah` (`QuranUtils.rangeLabel`). It does **not** contain a Mushaf page table (`1..604`) or a Juz-quarter-to-Ayah mapping table (manual `JuzQuarterProgress` stores only `(juzNumber, quarterIndex)`). Supporting conflicting representations without a canonical model risks mismatches between online submissions, local `SessionMemorizations`/`SessionRevisions`, and `ProgressService`.
- **Options:**
  - **Portion Representation:**
    - **Option A1 (Recommended):** Canonical **Surah + From-Ayah / To-Ayah** (with the existing **"Full Surah"** toggle) as the single structured domain representation in MVP, plus Recitation Type (**حفظ جديد / New Memorization** vs **مراجعة / Revision**) and optional student notes. Optional free-text/metadata hint or post-MVP addition of verified Madinah Mushaf page (`1..604`) & Juz-quarter lookup tables that resolve cleanly into Surah/Ayah ranges.
    - **Option A2:** Introduce a verified 604-page Madinah Mushaf + 240-quarter lookup dataset in MVP so students can pick by Surah+Ayah, Page range, or Juz/Quarter (each auto-resolving to canonical Surah/Ayah ranges).
    - **Option A3:** Allow unstructured free-text portion descriptions (e.g., "page 52–54") without canonical Surah/Ayah fields.
  - **Teacher Pre-Assigned Tasks (Homework/Assignments):**
    - **Option B1 (Recommended for MVP):** Student-initiated portion selection only in MVP (student chooses what to recite and submits); formal Teacher-Assigned Recitation Tasks deferred to post-MVP to keep MVP scope lean.
    - **Option B2:** Include Teacher-Assigned Recitation Tasks (with due date + target portion) in MVP, allowing students to submit either against an assignment or ad-hoc.
- **Advantages / Disadvantages:**
  - `A1`: 100% reuses existing `Surahs` / `SessionMemorizations` / `SessionRevisions` schema with zero range-conflict bugs and zero risk of unverified page-edition discrepancies (Madinah 15-line vs Indo-Pak vs Warsh). Trade-off: students who think in Mushaf page numbers must pick Surah + Ayah (or mention page in notes) until post-MVP.
  - `A2`: Better UX for page/quarter memorizers, but requires sourcing, licensing, cross-checking, and seeding a 604-page & 240-quarter Hafs dataset and handling multi-surah page ranges (a single Mushaf page can span 2–3 surahs, which does not fit a single `(surahId, fromAyah, toAyah)` row!).
  - `B1`: Keeps MVP focused on the core 13-step end-to-end submission/evaluation loop without adding an assignment-management subsystem.
- **Cost Implications:** `$0` for all options (small static metadata).
- **Security & Privacy Implications:** None directly; canonical validation prevents malformed Quran ranges server-side.
- **Impact on Existing Functionality:** `A1` aligns 1:1 with `SessionMemorizations`, `SessionRevisions`, `ProgressService`, and `Goals` (all operate on `(surahId, fromAyah, toAyah)`). `A2` would require multi-segment range support if a page spans multiple surahs.
- **Recommendation:** **Option A1 + Option B1** (canonical Surah + From/To Ayah + Full-Surah toggle + New Memorization/Revision + optional student notes; Mushaf page/quarter picker and Teacher Assignments deferred post-MVP).
- **Dependencies:** Depends on `DEC-003`; blocks `DEC-007`, `DEC-008`, `DEC-009`.
- **Approval Status:** `PENDING`

---

### DEC-006 — Audio Recording Quality, Bitrate, Max Duration & File-Size Limits
- **Business Context:** Audio must be clear enough for Quran teachers to assess pronunciation (*makharij*), *ghunnah*, *madd*, and Tajweed rules — yet small enough to stay within Supabase Free's **1 GB storage** and **5 GB/mo egress** caps (BC-001). Android hardware encoders natively support AAC-LC in `.m4a` containers (seekable in `just_audio`), though some devices handle `48 kbps` more reliably and crisply than `32 kbps`.
- **Options:**
  - **Audio Format & Bitrate:**
    - **Option A1 (Recommended):** **AAC-LC mono in `.m4a` container**, target **48 kbps** (at 22.05/24 kHz or 44.1 kHz, ~1.44–1.50 MB per 4-minute recitation), **subject to a mandatory real-device Quran listening validation gate** (testing 32 kbps vs 48 kbps on actual Android hardware before finalizing the runtime constant; fall back to 32 kbps only if listening tests prove indistinguishable Tajweed clarity).
    - **Option A2:** Lock strictly to **32 kbps** AAC-LC mono `.m4a` (~1.0 MB per 4 min) to maximize free-tier headcount (~83 students at 30d retention).
    - **Option A3:** **64 kbps** AAC-LC mono `.m4a` (~2.0 MB per 4 min) for higher acoustic margin.
  - **Duration & File-Size Caps (Configurable, Server-Enforced):**
    - **Option B1 (Recommended):** **Max 10 minutes** per recording and **max 6 MB** per uploaded file (generous enough for 2–4 Mushaf pages of measured recitation, while blocking accidental 1-hour recordings that would blow storage).
    - **Option B2:** **Max 15 minutes** and **max 10 MB** per file.
    - **Option B3:** **Max 5 minutes** and **max 3 MB** per file.
- **Advantages / Disadvantages:**
  - `A1` honors the prompt's explicit directive (*"Do not prioritize file size at the expense of acceptable recitation audio quality"*): at 48 kbps, the 15-student pilot still uses only ~270 MB storage (27% of 1 GB) and ~540 MB egress (10.8% of 5 GB), leaving 3.7× storage headroom while materially reducing Tajweed compression artifacts.
  - `B1` (10 min / 6 MB) prevents abuse and aligns with practical asynchronous recitation lengths (average 4 min; 10 min covers longer revision portions).
- **Cost Implications:**
  - Pilot (15 students, 12 rec/mo, 4 min avg, 30d retention): `32 kbps` = 180 MB (18%) · `48 kbps` = 270 MB (27%) · `64 kbps` = 360 MB (36%).
  - 1 GB storage ceiling at 30d retention: `32 kbps` ≈ 83 students · `48 kbps` ≈ 55 students · `64 kbps` ≈ 41 students (doubled if post-review retention is shortened in `DEC-010`).
- **Security & Privacy Implications:** Server-enforced MIME/magic-byte validation (`audio/mp4` / `.m4a`) and hard file-size limit prevent storage exhaustion and malicious file uploads.
- **Impact on Existing Functionality:** None (net-new audio capability; adds `RECORD_AUDIO` permission on Android with explicit runtime rationale).
- **Recommendation:** **Option A1 + Option B1** (AAC-LC mono `.m4a`, 48 kbps target validated via real-device Quran listening test against 32 kbps; max 10 min / 6 MB server-enforced, configurable).
- **Dependencies:** Blocks `DEC-007`, `DEC-010` and final Cost & Capacity baseline.
- **Approval Status:** `PENDING`

---

### DEC-007 — Submission Lifecycle, Withdrawal & Retake Linkage
- **Business Context:** Asynchronous uploads over unreliable mobile networks require a crystal-clear state machine so a submission never appears "delivered" until both metadata and audio are verified on the backend, while clearly defining cancellation/withdrawal rules and how repeated attempts (`يُعاد`) link back to prior submissions.
- **Options:**
  - **Student Withdrawal / Cancellation Policy:**
    - **Option A1 (Recommended):** Students may delete local `draft`s freely, cancel an in-flight `uploading` transfer, and **withdraw a `submitted` recitation ONLY while it is still unreviewed (before the teacher starts evaluating / saves a draft evaluation)**; withdrawing deletes the cloud audio immediately and marks the submission `withdrawn` (or removes it from the teacher's pending queue). Once the teacher begins reviewing (`in_review`) or publishes (`evaluated`), the student cannot withdraw it.
    - **Option A2:** Once `submitted`, a student can never withdraw — only wait for the teacher to review.
    - **Option A3:** Students can delete submissions even after evaluation is published.
  - **Retake / Repeated Attempt Linkage:**
    - **Option B1 (Recommended):** When a teacher publishes an outcome of **`يُعاد` (Needs Repeat)**, the student gets a one-tap **"إعادة التسميع" (Submit Retake)** action that pre-fills the same Quran portion and links the new submission to the prior submission via `parent_submission_id` (forming an ordered attempt thread: Attempt 1 → Attempt 2 → …), while still permitting normal new submissions at any time.
    - **Option B2:** Every submission is completely standalone with no parent/attempt link.
- **Advantages / Disadvantages:**
  - `A1` saves teacher time when a student accidentally uploads the wrong clip (and reclaims storage immediately), without letting students erase teacher work in progress or tamper with published evaluation history.
  - `B1` preserves a clear learning progression across retries without complicating the database (single nullable self-FK `parent_submission_id` + `attempt_number`).
- **Cost Implications:** `A1` immediately deletes withdrawn audio blobs, conserving free-tier storage.
- **Security & Privacy Implications:** State transitions enforced server-side (preventing a student from withdrawing a submission after `in_review`/`evaluated`, and preventing spoofed delivery states via client-generated idempotency keys + storage verification).
- **Impact on Existing Functionality:** None directly; maps cleanly onto Samma3ly's existing `RecitationOutcome.repeat` (`يُعاد`) concept.
- **Recommendation:** **Option A1 + Option B1**.
- **Dependencies:** Depends on `DEC-003`, `DEC-005`, `DEC-006`; blocks `DEC-008`, `DEC-009`, `DEC-010`.
- **Approval Status:** `PENDING`

---

### DEC-008 — Evaluation Model, Post-Publication Edits & Versioning
- **Business Context:** Existing Samma3ly evaluates recitations using 4 criteria (`الحفظ`, `التجويد`, `الطلاقة`, `التشكيل`) on a `0.0–10.0` scale plus an independent quick decision (`اجتاز` / `يُعاد`). Online recitation adds general textual feedback and **timestamped audio notes** (e.g., `00:35 — إدغام بغنة ناقص`, optionally tagged with an Ayah number). We must also decide whether a teacher can edit an evaluation after publishing it to the student.
- **Options:**
  - **Evaluation Structure:**
    - **Option A1 (Recommended):** Reuse the exact existing **4-criteria (`0.0–10.0`) scoring model** (optional/nullable if a teacher only wants to give a quick outcome + notes, or all 4 scored with `finalScore` computed identically via `GradeUtils`) **+** mandatory quick outcome (**`اجتاز`** or **`يُعاد`**) **+** optional general feedback note **+** 0..N **timestamped notes** (`timestamp_ms`, `note_text`, optional `ayah_number`, optional category tag like Tajweed/Hifz/Fluency/Tashkeel). Teachers can save evaluation drafts locally/in-cloud and resume before publishing.
    - **Option A2:** Require all 4 numeric scores to be non-zero before publishing (no quick outcome-only evaluation).
  - **Post-Publication Editing & Versioning:**
    - **Option B1 (Recommended):** Allow the teacher to **edit a published evaluation** (e.g., to fix a typo or score mistake), updating `updated_at` and incrementing an `edit_version` counter (recording `edited_at` / "تم التعديل" badge visible to the student and notifying the student of the update), **without** maintaining a full multi-snapshot version-diff history in MVP.
    - **Option B2:** Published evaluations are strictly immutable (cannot be edited once published).
    - **Option B3:** Full immutable snapshot versioning (storing every historical revision of scores and notes).
- **Advantages / Disadvantages:**
  - `A1` maintains 100% terminology and scale consistency with existing Samma3ly (`الحفظ / التجويد / الطلاقة / التشكيل`, `0–10`, `اجتاز / يُعاد`) while adding timestamped audio feedback cleanly.
  - `B1` is pragmatic for real Quran teachers (typos and accidental score taps happen!) while remaining transparent to students (`تم التعديل` + notification) and avoiding unnecessary snapshot complexity in MVP.
- **Cost Implications:** Negligible text/JSON DB footprint (~1–2 KB per evaluation).
- **Security & Privacy Implications:** Only the submission's authorized `teacher_id` may author, save drafts of, publish, or edit an evaluation; students have strictly read-only access and only after `status = 'published'`.
- **Impact on Existing Functionality:** Zero conflicting evaluation scale; integrates seamlessly with `SessionEvaluations` / `SessionRevisions` / `GradeUtils` (exact mapping decided in `DEC-009`).
- **Recommendation:** **Option A1 + Option B1**.
- **Dependencies:** Depends on `DEC-005`, `DEC-007`; blocks `DEC-009`, `DEC-011`.
- **Approval Status:** `PENDING`

---

## Package 3 — Integration, Retention, Notifications & Privacy (OUTLINE — NEXT TURN)

- **DEC-009:** Integration with Existing Local Sessions, Memorization Progress (`ProgressService` vs `JuzQuarterProgress`), Reports & Backup/Restore.
- **DEC-010:** Cloud Audio Retention Policy, Unevaluated Audio Rule, Local Download/Cache & Per-User/Global Quotas.
- **DEC-011:** Notification Strategy (In-App + Realtime vs. FCM Push in MVP).
- **DEC-012:** Minors, Parental Consent, Privacy & Account/Data Deletion Policy.
