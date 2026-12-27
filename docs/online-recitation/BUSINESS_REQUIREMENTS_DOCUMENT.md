# Samma3ly — Online Recitation Platform
# Business Requirements Document (BRD)

- **Document ID:** BRD-001
- **Version:** `1.0.0-approved`
- **Status:** `APPROVED & FROZEN` (`2026-12-09`)
- **Date:** 2026-12-09
- **Repository Baseline:** `https://github.com/Abd-Alrahman-Saed/Samma3ly` (`main` @ `7cc6c68`, branch `docs-online-recitation-brd`)
- **Gate A Status:** `APPROVED` (`2026-12-09` — recorded in `DECISION_REGISTER.md`)
- **Gate B Status:** `APPROVED & FROZEN` (`2026-12-09` — Owner stated: *"approve Gate B and authorize freezing BRD"*)
- **Companion Authoritative Documents (Single Source of Truth — Do Not Duplicate Conflictingly):**
  - `CURRENT_STATE_ASSESSMENT.md` (CSA-001)
  - `FEASIBILITY_ASSESSMENT.md` (FA-001)
  - `DECISION_REGISTER.md` (DR-001)
  - `COST_AND_CAPACITY_ANALYSIS.md` (CCA-001)
  - `REQUIREMENTS_TRACEABILITY_MATRIX.md` (RTM-001)
  - `BRD_HANDOFF.md` (HND-001)

---

## 1. Executive Summary

This Business Requirements Document (BRD) defines the complete, approved business scope, functional and non-functional requirements, enforceable business rules, lifecycle models, privacy/security posture, and acceptance criteria for transforming **Samma3ly** (`com.samma3ly.app`) from a single-teacher, offline-only Quran memorization tracker into an end-to-end **asynchronous online Quran recitation and evaluation platform** — while strictly preserving 100% of existing offline capabilities (**BC-002**, **BC-004**) and operating at **`$0/month` recurring cost** (**BC-001**).

All **12 material business decisions (`DEC-001` through `DEC-012`)** have been formally resolved and approved by the project owner during Gate A. This document serves as the binding business baseline for the subsequent technical architecture and Master Implementation Planning phase once Gate B approval and freeze are granted.

---

## 2. Project Background

Samma3ly is an Arabic-first (RTL), Android-first Flutter application currently used by Quran teachers to manage students, individual and group (*halaqah*) sessions, 4-criteria recitation evaluations (`الحفظ`, `التجويد`, `الطلاقة`, `التشكيل`), memorization progress, goals, schedules, local reminders, reports, and local JSON backups. All current functionality operates exclusively on-device using Drift/SQLite (`schemaVersion = 10`, 17 tables).

In practice, teachers and students frequently need asynchronous remote recitation between live circles (for daily *wird*, homework, travel, illness, or busy schedules). Today they rely on external messaging apps (WhatsApp, Telegram) to send voice notes and write unstructured text replies — disconnecting remote recitations from the student's formal memorization history, scores, and progress reports.

---

## 3. Current-State Assessment

The complete evidence-based assessment of the repository, schema, domain logic, Android configuration, build/test baseline (`flutter analyze` PASS; `flutter test` 189/189 functional tests PASS, 8 golden pixel-diff failures), and technical debt is maintained in **`CURRENT_STATE_ASSESSMENT.md` (CSA-001)**.

Key baseline facts governing this BRD:
1. Single passwordless local teacher (`Users` table), local integer PKs across all 17 tables, no `Student` role, no cloud SDK, no `INTERNET` or `RECORD_AUDIO` Android permissions.
2. Authoritative visual language in `docs/DESIGN_SPEC.md` (Arabic `ar_SA` RTL, light mode only, `Cairo` + `Reem Kufi`, custom SVG stroke icons).
3. Established evaluation model: 4 criteria (`0.0–10.0`), `GradeUtils` bands, independent `RecitationOutcome` (`اجتاز` / `يُعاد`).
4. Existing technical debt flagged as prerequisite hardening (`DEC-009` C1): `BackupService` currently omits 5 of 17 tables (`Groups`, `GroupMembers`, `GroupScheduleSlots`, `ScheduleExceptions`, `JuzQuarterProgress`) and executes `restore()` outside a database transaction.

---

## 4. Business Problem

1. **Fragmented Workflow:** Remote Quran recitations occur outside Samma3ly on WhatsApp/Telegram, forcing teachers to manually track who submitted, scroll through chat threads to locate voice notes, and re-enter evaluations into Samma3ly (or skip recording them altogether).
2. **Low-Precision Feedback:** External chat apps lack timestamp-anchored Tajweed corrections tied to exact recitation moments and Ayah references, making it difficult for students to revisit specific mistakes.
3. **Disconnected Learning History:** Remote recitations fail to update student learning histories, teacher reports, and memorization progress consistently.
4. **Privacy & Storage Exposure:** Voice recordings of students (including minors) remain indefinitely scattered across personal messaging chats with no structured retention, consent, or access-revocation controls.

---

## 5. Business Objectives

| Objective ID | Business Objective | Primary Success Measure |
| :--- | :--- | :--- |
| **OBJ-01** | Deliver a complete, self-contained 13-step asynchronous online Quran recitation and evaluation workflow inside Samma3ly (supporting both teacher-assigned tasks and ad-hoc submissions) with zero reliance on WhatsApp, Telegram, or email attachments. | End-to-end UAT (`AC-001`) completes cleanly across two physical Android devices. |
| **OBJ-02** | Preserve 100% of existing offline single-teacher capabilities and local user data with zero forced cloud migration or regressions. | Existing offline test suite + upgrade tests pass with zero data loss (`AC-002`). |
| **OBJ-03** | Operate the MVP reliably at `$0/month` recurring cost with no payment method activation and hard safeguards against uncontrolled storage/egress growth. | Pilot (15 students, 180 rec/mo) stays ≤30% of free storage/egress; server quotas & 90% upload circuit breaker enforced (`AC-031`, `AC-032`). |
| **OBJ-04** | Deliver Tajweed-grade recitation audio clarity and precise timestamp-anchored teacher feedback inside the established Arabic RTL design system. | Real-device Arabic Quran Tajweed listening test passes (`AC-015`) and timestamp jump accuracy ≤ ±0.5s (`AC-021`). |
| **OBJ-05** | Unify published online evaluations cleanly with Samma3ly's student learning history, reports, and approved memorization progress rules without duplicate sources of truth. | Published/edited evaluations idempotently upsert linked local sessions and follow `DEC-009` progress rules (`AC-024`, `AC-025`). |
| **OBJ-06** | Enforce strong server-side authorization, private audio access, minor/guardian privacy safeguards, and self-service cloud data deletion. | Server-side RLS denial tests pass across cross-user/cross-teacher/self-link scenarios (`AC-027`–`AC-030`). |

---

## 6. Stakeholders and Actors

| Actor | Description | Primary Modes / Goals |
| :--- | :--- | :--- |
| **Offline-Only Teacher** | Existing or new teacher using Samma3ly without a cloud account. | Full local student, group, session, progress, report, reminder, and JSON backup management offline (`BC-002`, `BC-004`). |
| **Online Teacher** | Authenticated cloud user acting in **Teacher Mode**. | Generates revocable invite codes, approves/links students, assigns recitation tasks, listens to submissions, authors timestamped evaluations, publishes/edits feedback, views unified reports. |
| **Online Student** | Authenticated cloud user acting in **Student Mode**. | Connects to 1 active teacher (`DEC-003`), views assignments, selects Quran portions (Surah/Ayah, Full Surah, Page, Juz/Quarter), records/previews/drafts/submits recitations, reviews timestamped feedback, submits retakes. |
| **Dual-Role User (Teacher + Student)** | Authenticated cloud user holding both Teacher and Student capabilities (`DEC-002`). | Switches cleanly between Teacher Mode and Student Mode on one Google account (e.g., teaches juniors while reciting to a senior Sheikh), strictly barred from self-linking. |
| **Parent / Guardian (Minor Proxy)** | Parent operating Student Mode via the parent's Google account on behalf of a minor child (`DEC-012`). | Provides guardian consent acknowledgement, assists child in recording/submitting recitations, reviews teacher feedback, controls cloud account deletion. |
| **Project Owner / Operator** | Solo student owner operating the platform at `$0/month`. | Monitors free-tier storage/quota alerts (75%/90%), manages releases via GitHub Releases, governs any future billing decision. |

---

## 7. Product Scope

### 7.1 In Scope (MVP Release — Android-First)
1. **Cloud Identity & Mode Switching:** Google Sign-In (OAuth) only (`DEC-001`), dual-role cloud account with explicit in-app Teacher/Student mode switcher, full Offline Teacher Mode preserved (`DEC-002`), self-service cloud account deletion (`DEC-012`).
2. **Teacher–Student Linking:** Revocable invite codes, mandatory teacher approval, strictly 1 active teacher per student (`DEC-003`), explicit 1-to-1 local student linking or new local student creation, soft relationship termination (`DEC-004`).
3. **Canonical Quran Portions & Teacher Assignments:** Verified Madinah 15-line Hafs 604-page & 240-quarter lookup tables + Surah/Ayah & Full-Surah selection supporting multi-surah segments, New Memorization vs. Revision, optional notes, and Teacher-Assigned Recitation Tasks alongside ad-hoc student submissions (`DEC-005`).
4. **Audio Recording & Offline Drafts:** `.m4a` AAC-LC mono targeting `48 kbps` (gated by 32 vs. 48 kbps listening test), max 15 min / 10 MB configurable caps (`DEC-006`), pause/resume, preview/seek, re-record, local draft persistence across restarts, interruption/storage-full handling.
5. **Reliable Submission & Retakes:** Progress display, upload cancellation, failure retry, network recovery, client idempotency keys, server-verified delivery state, withdrawal while unreviewed, one-tap retake linked via `parent_submission_id` & `attempt_number` (`DEC-007`).
6. **Teacher Inbox & Timestamped Evaluation:** Pending/reviewed inbox with filters, cached audio playback (play/pause/seek/replay/speed), general notes, 0..N timestamped notes (optional Ayah & category), draft save/resume, mandatory `اجتاز`/`يُعاد`, optional 4-criteria `0.0–10.0` scores, post-publication edits with `edit_version`, `edited_at`, `"تم التعديل"` badge & student notification (`DEC-008`).
7. **Existing App Integration:** Idempotent auto-upsert of linked local `Session` on evaluation publication/edit, `ProgressService` update on New Memorization `اجتاز` + quick confirmation shortcut for `MemorizedRanges`/`JuzQuarterProgress`, local JSON backup boundary + prerequisite 5-table/transactional hardening (`DEC-009`).
8. **3-Layer Zero-Budget Notifications:** Persistent in-app notification feed + Supabase Realtime + FCM background push (Firebase Spark `$0`) via Edge Functions with graceful degradation (`DEC-011`).
9. **Hybrid Retention & Quotas:** Automated server-side purge (14d post-evaluation, 60d max unevaluated with reminders/warnings), bounded local playback cache + explicit "Save copy to device", per-student rate/count quotas, 75% warning & 90% global upload circuit breaker (`DEC-010`).
10. **Minors & Privacy Safeguards:** Age/guardian consent acknowledgement, parent-operated Student Mode guidance, Arabic recording/retention notice, strict cloud PII minimization (`DEC-012`).

### 7.2 Deferred (Post-MVP — Explicitly Out of Initial Release)
- Multi-teacher support per student (`DEC-003` B2).
- Email/password or additional OAuth providers (Apple, Microsoft).
- Full immutable multi-snapshot evaluation version diff history (`DEC-008` B1).
- Automatic/unconfirmed marking of manual `JuzQuarterProgress` quarters.
- iOS / Web / Desktop online recitation releases (`BC-005` Android-first).
- Audio storage migration to Cloudflare R2 or Supabase Pro upgrade (subject to explicit owner billing approval).
- Richer assignment templates, recurring assignments, and group-wide broadcast assignments.

---

## 8. Out-of-Scope Functionality

Explicitly excluded unless authorized via formal change control:
- Live audio or video calls / real-time conferencing.
- AI-based Quran recitation correction, automated speech recognition (ASR), or automated Tajweed detection.
- Subscription, billing, in-app purchases, or payment processing.
- Public teacher marketplace, searchable teacher directory, or ratings/reviews.
- Dedicated parent application or dedicated web administration portal.
- External analytics/telemetry platforms or enterprise/institutional multi-school hierarchy.
- Separate student and teacher Flutter codebases (`BC-003`).

---

## 9. Business Constraints

| ID | Constraint | Mandatory Enforcement Standard |
| :--- | :--- | :--- |
| **BC-001** | **Zero-Budget Operation** | `$0/month` recurring cost; no credit card / billing activation; no mandatory paid domain, VPS, paid store account, or paid APIs; no automatic billable overages. |
| **BC-002** | **Preserve Existing Functionality** | 100% of existing offline teacher features and locally stored user data (students, groups, sessions, evaluations, notes, schedules, goals, progress, reports, reminders, backups) remain intact and regression-free. |
| **BC-003** | **Single Application** | One Flutter codebase and single Android APK (`com.samma3ly.app`) serving offline teacher, online teacher, and online student workflows. |
| **BC-004** | **Offline Compatibility** | Existing local features work with zero connectivity; online features degrade gracefully offline; students can record, preview, and persist drafts locally before connectivity returns. |
| **BC-005** | **Android-First Release** | Initial production MVP targets Android (distributed via signed APK on GitHub Releases), preserving clean cross-platform abstractions without expanding MVP platform scope. |

---

## 10. Assumptions and Dependencies

### 10.1 Assumptions
- **ASM-001:** Target Android users have a Google account (or, for minors, a parent/guardian's Google account) and Google Play Services available for Google Sign-In and FCM.
- **ASM-002:** Target devices have a functional microphone, Android storage headroom (≥50 MB free for recording/caching), and intermittent mobile/Wi-Fi connectivity.
- **ASM-003:** Pilot volume stays near 1 teacher / 15 students / 12 recordings per student per month / 4-minute average duration (modelled up to 500 students in `COST_AND_CAPACITY_ANALYSIS.md`).
- **ASM-004:** Canonical Madinah 15-line Hafs Mushaf page (`1..604`) and Juz-quarter (`1..240`) boundaries are sourced from open-licensed authoritative Quran metadata (`api.quran.com` / `api.alquran.cloud` / Tanzil) and cross-verified programmatically.

### 10.2 External Dependencies
- **DEP-001:** Continued availability of Supabase Free tier terms (500 MB DB, 1 GB storage, 5 GB uncached egress, 50K MAU, 500K Edge Functions, `pg_cron`) — verified `2026-12-09`.
- **DEP-002:** Continued availability of free Google Cloud Console OAuth client credentials without billing — verified `2026-12-09`.
- **DEP-003:** Continued availability of Firebase Cloud Messaging (FCM) at `$0` on the Firebase Spark plan — verified `2026-12-09`.
- **DEP-004:** Continued availability of GitHub Releases for zero-cost signed APK distribution and GitHub Actions for optional scheduled backup/keep-alive automation.

---

## 11. Business Requirements

| ID | Business Requirement | Traces To | Priority |
| :--- | :--- | :--- | :---: |
| **BR-001** | Users can authenticate online using zero-cost Google Sign-In while existing and new teachers can continue operating Samma3ly fully offline without cloud registration. | OBJ-02, BC-001, BC-002, DEC-001, DEC-002 | Must |
| **BR-002** | A single authenticated cloud account can activate and switch between Teacher Mode and Student Mode cleanly inside one application without compromising authorization boundaries. | OBJ-01, BC-003, DEC-002 | Must |
| **BR-003** | Teachers and students establish explicit, teacher-approved relationships via revocable invite codes (1 active teacher per student in MVP), with explicit local-student mapping and clean soft termination. | OBJ-01, OBJ-06, DEC-003, DEC-004 | Must |
| **BR-004** | Students and teachers can specify Quran recitation portions unambiguously by Surah/Ayah, Full Surah, Madinah Mushaf Page range, or Juz/Quarter (with multi-surah support), for both Teacher-Assigned Tasks and ad-hoc submissions. | OBJ-01, OBJ-05, DEC-005 | Must |
| **BR-005** | Students can record, preview, edit/re-record, and persist recitation audio drafts locally offline at Tajweed-acceptable audio quality within server-enforced duration and file-size limits. | OBJ-01, OBJ-04, BC-004, DEC-006 | Must |
| **BR-006** | Students can reliably submit recordings to their active teacher with progress tracking, network recovery, duplicate prevention, unreviewed withdrawal, and linked retakes after `يُعاد`. | OBJ-01, DEC-007 | Must |
| **BR-007** | Teachers receive submissions asynchronously in a structured inbox across devices and can listen using cached seekable playback (with speed control) and save/resume evaluation drafts. | OBJ-01, OBJ-04, DEC-008 | Must |
| **BR-008** | Teachers evaluate recitations using Samma3ly's existing 4-criteria (`0–10`) model, mandatory `اجتاز`/`يُعاد` decision, general notes, and timestamp-anchored audio notes, and may publish or edit published evaluations transparently. | OBJ-01, OBJ-04, DEC-008 | Must |
| **BR-009** | Students receive and review published evaluations, jump directly to timestamped audio positions while audio is retained, and view permanent textual learning history after audio expires. | OBJ-01, OBJ-04, DEC-008, DEC-010 | Must |
| **BR-010** | Published (and edited) online evaluations integrate idempotently with local teacher sessions, reports, and approved memorization progress rules without breaking local backups or manual `JuzQuarterProgress`. | OBJ-02, OBJ-05, BC-002, DEC-009 | Must |
| **BR-011** | Users receive timely awareness of workflow events via persistent in-app notifications, Realtime updates, and zero-cost FCM background push without making push a single point of failure. | OBJ-01, BC-001, DEC-011 | Must |
| **BR-012** | Cloud audio storage and egress stay strictly within zero-budget free limits via automated server-side hybrid retention, client playback caching, per-student quotas, and a 90% upload circuit breaker. | OBJ-03, BC-001, DEC-010 | Must |
| **BR-013** | All online operations enforce strict server-side authorization, private signed-URL audio delivery, zero embedded secrets, minor/parental consent safeguards, cloud data minimization, and self-service cloud account deletion. | OBJ-06, DEC-001, DEC-002, DEC-012 | Must |
| **BR-014** | All new user interfaces adhere strictly to `docs/DESIGN_SPEC.md` (Arabic-first RTL, light mode, Cairo/Reem Kufi typography, accessible controls, simple onboarding for non-technical users). | OBJ-04, BC-002, BC-003 | Must |

---

## 12. Functional Requirements

> Priority uses **MoSCoW** (`Must`, `Should`, `Could`, `Won't`). Every `Must` requirement traces to a `BR`/`DEC` and maps to measurable acceptance criteria in Section 22 and `REQUIREMENTS_TRACEABILITY_MATRIX.md`.

### 12.1 Identity, Authentication, Roles & Mode Switching (`BR-001`, `BR-002`, `DEC-001`, `DEC-002`, `DEC-012`)
- **FR-001 (Must):** Preserve zero-login **Offline Teacher Mode**: existing installations with a local `Users` record open directly to the teacher dashboard offline; new installations choosing Teacher setup may start offline with a name only, with optional opt-in to enable online features later.
- **FR-002 (Must):** Provide **Google Sign-In (OAuth)** for online registration and login (sole MVP cloud auth method), persisting authenticated sessions securely across app restarts and handling token refresh automatically.
- **FR-003 (Must):** On first cloud sign-in, let the user select their initial primary mode (**Teacher Mode** or **Student Mode**) and set their Arabic display name; allow enabling the second role capability later from Profile/Settings.
- **FR-004 (Must):** When a cloud account holds both Teacher and Student capabilities, display an explicit, clearly labeled **Teacher / Student Mode Switcher** and persistent mode indicator so both contexts have separate navigation shells and never mix state.
- **FR-005 (Must):** Allow an existing Offline Teacher to link their local teacher profile to a cloud account (activating Online Teacher capability) without altering or losing any local SQLite data.
- **FR-006 (Must):** Support secure cloud sign-out that revokes the device's active cloud session and FCM push token while preserving the user's local offline teacher database intact.
- **FR-007 (Must):** Provide a self-service **"حذف حسابي السحابي" (Delete My Online Account)** flow with explicit destructive confirmation that deletes all cloud audio owned by the user, terminates active links, cancels pending assignments/submissions, revokes tokens, and deletes the cloud profile/auth record — while leaving local offline SQLite teacher data untouched.
- **FR-008 (Must):** During Student Mode onboarding, present an explicit age/minor acknowledgement step: if the student is a minor, require explicit **parent/guardian consent confirmation** (timestamped) and clearly explain parent-operated Student Mode via a parent's Google account.

### 12.2 Teacher–Student Relationships & Local Mapping (`BR-003`, `DEC-003`, `DEC-004`)
- **FR-009 (Must):** Allow an Online Teacher to generate, view, copy/share, and **revoke/regenerate** a unique shareable **Invite Code** (e.g., 8-character uppercase alphanumeric, excluding ambiguous glyphs `0/O/1/I`). Revoking immediately invalidates the old code for new requests without affecting existing active students.
- **FR-010 (Must):** Allow an Online Student (who has no active teacher and no pending request) to enter an Invite Code, preview the teacher's display name, and submit a **Connection Request** (`status = 'pending'`).
- **FR-011 (Must):** Reject any connection request where `student_id == teacher_id` (self-linking ban under `DEC-002`), where the code is invalid/revoked, or where the student already has an `active` teacher or `pending` request (`DEC-003` B2).
- **FR-012 (Must):** Display incoming pending connection requests to the teacher with explicit **Approve** and **Reject** actions (optional rejection reason); allow a student to cancel their own pending request before approval.
- **FR-013 (Must):** Upon approving a student connection request, require the teacher to explicitly either **(a) Link to an existing unlinked local `Student` record** (1-to-1 binding) or **(b) Create a new local `Student` record** pre-filled with the online student's display name (`DEC-004` A1).
- **FR-014 (Must):** Allow teachers to view/manage their connected online students (with linked local student reference) and allow students to view their single connected active teacher's display name and connection status.
- **FR-015 (Must):** Allow either the teacher or the student to **Terminate (End)** an active relationship with explicit confirmation (`status = 'ended'`). Termination immediately blocks new submissions and assignments, cancels open/pending assignments, cancels and deletes pending unevaluated cloud audio, revokes ongoing audio access, and retains published textual evaluations read-only for both parties (`DEC-004` B1).
- **FR-016 (Must):** Support reconnecting a previously ended student–teacher pair cleanly: if the same student requests and is re-approved by the same teacher, offer re-binding to the previously linked local `Student` record without creating duplicates.

### 12.3 Quran Portion Selection & Teacher-Assigned Tasks (`BR-004`, `DEC-005`)
- **FR-017 (Must):** Seed and bundle canonical, cross-verified **Madinah 15-line Hafs Mushaf lookup tables** covering all **604 pages** and all **240 Juz quarters** (30 Juz × 8 quarters) alongside existing `Surahs` (114) and `JuzSurahRanges` (135).
- **FR-018 (Must):** Allow students (and teachers creating assignments) to select a Quran portion via any of four modes: **(1) Surah + From/To Ayah**, **(2) Full Surah**, **(3) Mushaf Page / Page Range (`1–604`)**, or **(4) Juz & Quarter / Quarter Range (`1..30`, `1..8`)**, auto-resolving every selection into a canonical ordered list of **`1..N` `(surah_id, from_ayah, to_ayah)` segments** (supporting multi-surah pages/quarters) and displaying a human-readable Arabic summary.
- **FR-019 (Must):** Require specifying the Recitation Type (**حفظ جديد / New Memorization** or **مراجعة / Revision**) and allow optional student notes (e.g., max 500 characters) before recording/submitting.
- **FR-020 (Must):** Allow an Online Teacher to create, view, edit (while open), and cancel **Assigned Recitation Tasks** for any connected active student, specifying: target Quran portion (`FR-018`), Recitation Type (`FR-019`), optional due date, and optional teacher instructions.
- **FR-021 (Must):** Display assigned tasks to the student in a clear **"المهام المطلوبة" (Assigned Tasks)** list showing status (`assigned`, `submitted`, `needs_repeat`, `completed`, `cancelled`), due date, portion, and a one-tap **"ابدأ التسميع"** action that pre-fills the recording workflow and binds `assignment_id`.
- **FR-022 (Must):** Allow students to also submit **ad-hoc recitations** (`assignment_id = null`) without requiring a prior teacher assignment.

### 12.4 Audio Recording & Local Drafts (`BR-005`, `DEC-006`, `DEC-012`)
- **FR-023 (Must):** Request Android microphone permission (`RECORD_AUDIO`) at point-of-use with a clear Arabic explanation, handle denial/permanently-denied states gracefully (deep-link to Android App Settings), and display the concise Arabic **Recording Privacy & Audio Retention Notice** (`DEC-012`) before the student's first recording.
- **FR-024 (Must):** Record audio in **AAC-LC mono inside an `.m4a` container**, targeting configurable `48 kbps` (validated against `32 kbps` via mandatory real-device Tajweed listening test `AC-015`), with Start, Stop, Pause/Resume (where supported by Android API), live elapsed duration timer, visual audio-level indicator, and hard auto-stop with warning before the configurable max duration (**15 minutes**).
- **FR-025 (Must):** Provide pre-submission local audio preview with play/pause, accurate seek bar, current/total time display, **Re-record** (with overwrite confirmation), and **Delete draft** (immediately deleting local `.m4a` file).
- **FR-026 (Must):** Persist unsent recordings and portion metadata locally as **Drafts** so drafts survive app restarts, background kills, and offline periods, and remain resumable/submittable once connectivity returns (`BC-004`).
- **FR-027 (Must):** Handle recording interruptions cleanly: incoming phone calls / audio-focus loss / app backgrounding must safely pause or finalize and save the recorded segment without file corruption; check available device storage before recording (require safe headroom, e.g., ≥20 MB free) and alert clearly if storage is insufficient.
- **FR-028 (Must):** Enforce client-side pre-flight checks against configurable max duration (**15 min**), min duration (e.g., ≥2 seconds to block empty taps), and max file size (**10 MB**), explaining clearly in Arabic if a recording exceeds limits.

### 12.5 Audio Submission & Upload Reliability (`BR-006`, `DEC-006`, `DEC-007`, `DEC-010`)
- **FR-029 (Must):** Display a pre-submission summary screen showing the target active teacher, Quran portion (and linked assignment/retake if applicable), Recitation Type, recording duration/file size, and optional notes before triggering upload.
- **FR-030 (Must):** Upload recitation audio over HTTPS to private cloud storage with a visible upload progress bar, safe **Cancel upload** control, automatic/manual **Retry** on transient network failure, and resumption/recovery after connectivity loss.
- **FR-031 (Must):** Guarantee **atomic delivery confirmation and idempotency**: assign a client-generated UUID (`client_submission_id`) per draft submission, verify both uploaded audio object (existence, MIME/magic-byte `.m4a`, size ≤ 10 MB) and database metadata on the server before transitioning status to `submitted`, and never mark a submission as "delivered" prior to server confirmation.
- **FR-032 (Must):** Prevent duplicate submissions from double-taps, retries, or concurrent network responses via server-side uniqueness on `client_submission_id`.
- **FR-033 (Must):** Allow a student to **withdraw** a `submitted` recitation ONLY while its server status is still `submitted` (unreviewed by teacher); withdrawal transitions status to `withdrawn`, removes it from the teacher's pending inbox, and immediately deletes the cloud audio object. Block withdrawal once `in_review` or `evaluated`.
- **FR-034 (Must):** Display a paginated **Student Submission History** showing status (`draft`, `uploading`, `upload_failed`, `submitted`, `in_review`, `evaluated`, `withdrawn`, `expired`), Quran portion, submission date, duration, attempt number, and evaluation outcome badge (`اجتاز` / `يُعاد`).
- **FR-035 (Must):** When a submission is evaluated as **`يُعاد` (Needs Repeat)**, display a prominent one-tap **"إعادة التسميع" (Submit Retake)** action that pre-fills the same Quran portion, Recitation Type, and `assignment_id` (if any), and links the new submission via `parent_submission_id` and incremented `attempt_number` (`DEC-007` B1).

### 12.6 Teacher Recitation Inbox (`BR-007`, `DEC-004`, `DEC-005`, `DEC-008`)
- **FR-036 (Must):** Provide an online **Teacher Recitation Inbox** displaying submissions asynchronously regardless of whether the teacher was offline or the app was closed when submitted.
- **FR-037 (Must):** Each inbox card displays: student display name (and linked local student name if different), Quran portion label, Recitation Type, linked assignment badge (if applicable), attempt number (if retake), submission timestamp, recording duration, audio availability/expiry countdown, and clear status badge (`بانتظار التقييم` / `مسودة تقييم` / `تم التقييم — اجتاز` / `تم التقييم — يُعاد`).
- **FR-038 (Must):** Support inbox filtering by status (Pending / Draft Evaluation / Reviewed), student, and Recitation Type, with pagination for growing histories.
- **FR-039 (Must):** Allow teachers to open a submission, transition unreviewed submissions cleanly into `in_review` when evaluation starts/drafts are saved, and resume unfinished evaluation drafts across sessions/devices.

### 12.7 Audio Playback & Timestamped Evaluation (`BR-007`, `BR-008`, `DEC-008`, `DEC-010`)
- **FR-040 (Must):** Stream/download submission audio via **short-lived private signed URLs** and cache played `.m4a` files in bounded local app cache (`DEC-010` B1) so seeking and replaying incur zero repeat cloud egress.
- **FR-041 (Must):** Provide full audio playback controls for teachers: Play/Pause, scrubbable seek bar, skip backward/forward (±5s or ±10s) to replay recitation segments, playback speed control (`0.75×`, `1.0×`, `1.25×`, `1.5×`), and clear loading/offline/expired-audio states.
- **FR-042 (Must):** Allow teachers to capture **0..N timestamp-anchored notes** while listening: one-tap "Add note at current position" captures `timestamp_ms`, note text, optional Ayah reference (within the submission's resolved segments), and optional category tag (`تجويد`, `حفظ`, `طلاقة`, `تشكيل`, `عام`), with full edit/delete of notes before publication and tap-to-seek on any note chip.
- **FR-043 (Must):** Allow teachers to record an optional **General Feedback Note** and optional **4-criteria numeric scores (`0.0–10.0`)** matching existing Samma3ly labels (**الحفظ**, **التجويد**, **الطلاقة**, **التشكيل**) with live computed `finalScore` and `GradeUtils` grade band, plus a **mandatory quick outcome (`اجتاز` or `يُعاد`)** (`DEC-008` A1).
- **FR-044 (Must):** Allow teachers to **Save Evaluation Draft** (persisted so unfinished reviews are never lost on app close or interruption) and **Resume** drafts later.

### 12.8 Evaluation Publication, Post-Publication Edits & Student Feedback Review (`BR-008`, `BR-009`, `DEC-008`, `DEC-010`)
- **FR-045 (Must):** Provide an idempotent **Publish Evaluation** action (with confirmation review summary) that transitions the evaluation to `published`, submission to `evaluated`, updates any linked assignment status (`completed` on `اجتاز`, `needs_repeat` on `يُعاد`), sets the 14-day post-publication cloud audio expiry timestamp, and triggers notifications (`DEC-011`).
- **FR-046 (Must):** Allow the authoring teacher to **Edit a Published Evaluation** (scores, outcome, general note, timestamped notes), incrementing `edit_version`, setting `edited_at`, showing a **"تم التعديل"** badge to the student, re-syncing linked assignment & local session state idempotently, and notifying the student (`DEC-008` B1).
- **FR-047 (Must):** Allow students to open any published evaluation and view: outcome badge (`اجتاز` / `يُعاد`), `"تم التعديل"` badge if edited, individual 4-criteria scores & overall grade (if entered), general feedback note, chronological list of timestamped notes (with optional Ayah/category tags), and audio expiry indicator.
- **FR-048 (Must):** While recitation audio remains available (from the student's local file/cache or private signed cloud URL prior to expiry), tapping any timestamped note seeks the student's audio player directly to that timestamp (±0.5s) and plays the segment.
- **FR-049 (Must):** Once cloud audio expires or is deleted, continue displaying the full textual evaluation (scores, outcome, general notes, and timestamped feedback notes with their timestamp labels) clearly indicating **"انتهت صلاحية التسجيل الصوتي — التقييم النصي محفوظ"** (`DEC-010`).

### 12.9 Integration With Existing Samma3ly Functionality (`BR-010`, `DEC-009`)
- **FR-050 (Must):** When a teacher publishes an online evaluation for a locally linked student (`DEC-004`), **automatically upsert a linked local individual `Session`** (idempotently keyed by `online_submission_id`), populating date/time, attendance (`حاضر`), `recitationOutcome` (`اجتاز`/`يُعاد`), Quran portion segments (handling multi-surah portions cleanly without breaking single-surah sessions), 4-criteria scores (when provided), and general notes (`DEC-009` A1).
- **FR-051 (Must):** When a teacher edits a published online evaluation (`FR-046`), idempotently **update** the corresponding linked local `Session` rather than creating a duplicate session.
- **FR-052 (Must):** Ensure linked local sessions created from published online evaluations automatically appear in existing **Student Details**, **Sessions List**, **Dashboard**, and **Reports** (including shareable student report cards) with a clear indicator distinguishing online recitations.
- **FR-053 (Must):** Enforce approved memorization progress rules (`DEC-009` B1):
  - Never advance memorization progress when outcome is **`يُعاد`**.
  - Never silently auto-mark manual **`JuzQuarterProgress`** quarters.
  - When a **New Memorization** online recitation is published with **`اجتاز`**, trigger `ProgressService` sync over the linked local session AND present a non-intrusive **quick teacher confirmation shortcut** to mark corresponding `MemorizedRanges` and/or `JuzQuarterProgress` quarters (mapped via the canonical 240-quarter lookup table from `DEC-005` A2).
- **FR-054 (Must):** Keep local JSON **`BackupService`** scoped strictly to local offline teacher data plus local-to-cloud link metadata (explicitly excluding cloud audio blobs and cloud auth tokens), preserving backward compatibility with existing backup JSON files (`DEC-009` C1).
- **FR-055 (Must — Prerequisite Hardening):** Remediate `BackupService`'s existing 5-table omission (`Groups`, `GroupMembers`, `GroupScheduleSlots`, `ScheduleExceptions`, `JuzQuarterProgress`) and wrap `restore()` in a SQLite transaction before shipping online link metadata in local backups (`DEC-009` C1).

### 12.10 Notifications (`BR-011`, `DEC-011`)
- **FR-056 (Must):** Maintain a **Persistent In-App Notification Feed** (with unread badge count, mark-as-read, and deep-link navigation to the target request, assignment, submission, or evaluation) for all workflow events:
  1. New teacher–student connection request.
  2. Connection request accepted or rejected.
  3. Relationship terminated.
  4. New teacher-assigned recitation task.
  5. New student recitation submission received.
  6. Evaluation published.
  7. Published evaluation edited.
  8. Retake requested (`يُعاد`).
  9. Pending unevaluated submission reminders (day 7 / day 14) and pre-expiry warning (day 45).
- **FR-057 (Must):** Deliver **Realtime UI updates** (via Supabase Realtime) while the app is open so teacher inbox, student feedback, assignments, and unread badges refresh promptly without manual restart.
- **FR-058 (Must):** Dispatch **Background Push Notifications via FCM (Firebase Spark `$0`)** from server-side Edge Functions using metadata-only payloads (no sensitive PII, no signed URLs, no detailed scores/notes on lock screens).
- **FR-059 (Must):** Ensure the core workflow operates 100% reliably if FCM push fails, is delayed, or OS notification permission is denied (pull-to-refresh + authoritative in-app feed + inbox state).

### 12.11 Audio Retention, Local Saving & Resource Quotas (`BR-012`, `DEC-010`)
- **FR-060 (Must):** Enforce automated server-side **Hybrid Audio Retention** on a scheduled job independent of app opens:
  - Delete evaluated cloud audio **14 days after evaluation publication** (`audio_expires_at = published_at + 14 days`), marking `audio_status = 'expired'` while preserving all textual evaluation data permanently.
  - Retain unevaluated (`submitted` / `in_review`) cloud audio up to **60 days** (teacher reminders at day 7 & 14; warning to both parties at day 45; purge and mark `expired` at day 60).
  - Immediately delete cloud audio on withdrawal (`FR-033`), relationship termination of pending items (`FR-015`), or cloud account deletion (`FR-007`).
  - Purge orphaned storage uploads (objects without finalized submission metadata after 24 hours) daily.
- **FR-061 (Must):** Provide a bounded app-local audio playback cache (LRU eviction) AND an explicit **"حفظ نسخة على الجهاز" (Save copy to device)** option for authorized student/teacher while audio is available, showing an explicit privacy notice that local saved copies remain outside cloud retention/deletion and JSON backups (`DEC-010` B1).
- **FR-062 (Must):** Enforce configurable **server-side quotas** per student (max **3 submissions/day**, max **25 submissions/rolling 30 days**, max **5 concurrent unevaluated submissions**, max **10 MB/file**, max **15 min duration**) and return clear, localized Arabic quota messages when exceeded.
- **FR-063 (Must):** Enforce a **Global Storage Circuit Breaker** (`DEC-010` C1): emit an operator warning alert when aggregate cloud audio storage reaches **75% (750 MB)** and gracefully block new audio uploads at **90% (900 MB)** with an informative Arabic notice, while keeping all read operations, evaluations, notifications, and offline teacher workflows 100% available.
- **FR-064 (Should):** Provide a concise **Storage & Usage Status** indicator for the operator (or via Supabase query/dashboard view) to monitor aggregate bucket usage, pending unevaluated count, and retention job health.

---

## 13. Non-Functional Requirements

### 13.1 Security (`NFR-001`–`NFR-008`)
- **NFR-001 (Must — Server-Enforced Authorization):** 100% of cloud database tables and storage buckets MUST enforce Row-Level Security (RLS) / server-side access checks keyed by `auth.uid()` and explicit relationship ownership (`teacher_id` / `student_id`), never trusting client-supplied user IDs, roles, or UI mode state.
- **NFR-002 (Must — Cross-User & Cross-Teacher Isolation):** Zero unauthorized reads or writes across users or across teachers (including after a student switches teachers under `DEC-003`/`DEC-004`).
- **NFR-003 (Must — Anti-Self-Linking & Privilege Escalation Guard):** Database constraints and RLS MUST reject `teacher_id = student_id`, reject student mutations to evaluation tables, and reject teacher mutations to student-owned audio uploads.
- **NFR-004 (Must — Private Audio & Signed URLs):** Cloud audio storage MUST be strictly private (no public bucket URLs); playback downloads MUST use short-lived signed URLs (TTL ≤ 15 minutes) minted only for the submission's authorized student or active/authoring teacher.
- **NFR-005 (Must — Input & File Validation):** Server MUST validate audio MIME type/magic bytes (`audio/mp4` / `.m4a`), file size ≤ configured cap (`10 MB`), duration ≤ configured cap (`15 min`), Quran range validity against canonical tables, and text field length caps.
- **NFR-006 (Must — Rate Limiting & Abuse Prevention):** Server MUST rate-limit invite-code lookup/redeem attempts (e.g., max 10 failed attempts/hour per user to prevent brute-force enumeration), connection requests, and audio submissions (`FR-062`).
- **NFR-007 (Must — Secret Hygiene):** Administrative credentials, PostgreSQL passwords, Supabase `service_role` keys, and Firebase private service-account keys MUST NEVER be committed to Git or embedded in the Flutter APK. Only public client identifiers (Supabase URL + publishable `anon` key, Google OAuth client IDs, Firebase Android config) may reside in the client.
- **NFR-008 (Must — Transport Security):** 100% of network traffic (API, Auth, Storage, Realtime, Push) MUST use HTTPS / WSS with TLS 1.2+.

### 13.2 Privacy (`NFR-009`–`NFR-013`)
- **NFR-009 (Must — Cloud Data Minimization):** Cloud profile/student tables MUST store only display name, Google auth identifier, role capabilities, optional guardian-consent flag/timestamp, and recitation data. Local teacher PII (`Students.phone`, `address`, `parentName`, `parentPhone`) MUST NEVER be uploaded to the cloud (`DEC-012`).
- **NFR-010 (Must — Recording Consent & Transparency):** Clear Arabic recording privacy & retention disclosure MUST be acknowledged before first audio recording; Android microphone permission requested only when initiating recording.
- **NFR-011 (Must — Minors & Parental Consent):** Minor onboarding MUST capture explicit guardian consent acknowledgement and support parent-operated Student Mode (`DEC-012`).
- **NFR-012 (Must — Metadata-Only Push Payloads):** FCM push notifications MUST NOT include sensitive student PII, signed audio URLs, or detailed evaluation notes/scores.
- **NFR-013 (Must — Verifiable Deletion & Retention):** Cloud account deletion (`FR-007`) and scheduled retention purges (`FR-060`) MUST remove audio blobs from object storage (not merely hide DB references) within the defined SLA (immediate for account/withdrawal/termination; within 24 hours of expiry for scheduled retention).

### 13.3 Reliability (`NFR-014`–`NFR-018`)
- **NFR-014 (Must — Zero Data Loss on Offline & Restart):** Local recitation drafts and unpublished teacher evaluation drafts MUST survive force-close, OS process kill, and network loss without corruption.
- **NFR-015 (Must — Idempotency):** Submission finalization (`client_submission_id`), evaluation publication/edit, and local session upsert (`online_submission_id`) MUST be idempotent across retries and flaky networks.
- **NFR-016 (Must — DB/Storage Consistency & Orphan Reconciliation):** Failed/aborted uploads MUST never leave "delivered" phantom submissions in the teacher inbox; orphaned storage objects MUST be reconciled and purged within 24 hours.
- **NFR-017 (Must — Graceful Degradation):** Backend unavailability, Supabase inactivity pause, 90% storage circuit breaker, or FCM outage MUST display clear Arabic status/retry messages while preserving 100% offline teacher functionality and local student draft recording.
- **NFR-018 (Must — Notification Decoupling):** All core workflows MUST remain 100% completable via pull-to-refresh / app navigation even if Realtime and FCM are both offline.

### 13.4 Performance (`NFR-019`–`NFR-022`)
- **NFR-019 (Must — Recording & Playback Responsiveness):** Recording start latency ≤ 1.0 second on target mid-range Android devices; local/cached playback start and timestamp jump latency ≤ 500 ms (timestamp accuracy within ±0.5s).
- **NFR-020 (Must — Pagination):** Teacher inbox, student submission history, assignments list, and notification feed MUST use cursor/offset pagination (default page size 20) to prevent unbounded memory/egress growth.
- **NFR-021 (Must — Cache-First Egress Control):** Replaying an already-downloaded recitation on the same device MUST serve from bounded local cache (0 bytes additional cloud egress).
- **NFR-022 (Must — Audio Quality Without Bloat):** Default recording configuration (`AAC-LC mono .m4a`, `48 kbps` target, subject to `AC-015` 32 vs. 48 kbps listening test) MUST produce ≤ 1.6 MB per 4-minute recitation while preserving intelligible Tajweed articulation.

### 13.5 Maintainability (`NFR-023`–`NFR-025`)
- **NFR-023 (Must — Architectural Boundary Preservation):** All cloud/Supabase/FCM SDK dependencies MUST be isolated behind domain repository/service interfaces (`lib/domain/repositories/`, `lib/data/remote/`), keeping `lib/domain/` free of cloud SDK imports and existing offline repositories intact.
- **NFR-024 (Must — Drift Migration Discipline):** All local SQLite schema additions MUST follow strict append-only Drift `schemaVersion` increments (`v11+`) with `SchemaVerifier` migration tests and preserved `drift 2.34.0` pin compatibility (or formally verified upgrade).
- **NFR-025 (Must — Automated Test Coverage):** New domain logic, state transitions, quota checks, Quran range resolution, RLS policies, and local-session integration MUST ship with automated tests (including negative/denial-path tests).

### 13.6 Usability (`NFR-026`–`NFR-028`)
- **NFR-026 (Must — Design System & Arabic RTL Fidelity):** All new screens MUST strictly adhere to `docs/DESIGN_SPEC.md` (Arabic `ar_SA` RTL, light mode, `Cairo`/`Reem Kufi`, custom SVG icons, `#FAF8F3`/`#1B5E4A`/`#FFFFFF`/`#EEE8DA`, minimum 44 px touch targets).
- **NFR-027 (Must — Clear State & Error Communication):** Every network, permission, storage, quota, expiry, and upload state MUST display concise, actionable Arabic user guidance (zero raw stack traces or English HTTP codes).
- **NFR-028 (Must — Accessible Audio & Onboarding Simplicity):** Audio recorder and player controls MUST include clear Arabic semantic labels, high-contrast active states, and a ≤ 3-step guided onboarding flow suitable for non-technical teachers and students.

---

## 14. Business Rules

| Rule ID | Business Rule | Source |
| :--- | :--- | :--- |
| **RULE-001** | Cloud authentication in MVP uses Google Sign-In (OAuth) exclusively; no passwords are stored or reset by Samma3ly. | DEC-001, BC-001 |
| **RULE-002** | Existing and new teachers may operate Samma3ly indefinitely in Offline Teacher Mode without creating a cloud account. | DEC-002, BC-002, BC-004 |
| **RULE-003** | A single cloud account may hold both Teacher and Student capabilities, but a user MUST NEVER link to themselves, assign tasks to themselves, submit recitations to themselves, or evaluate their own submissions (`teacher_id <> student_id`). | DEC-002 |
| **RULE-004** | Every teacher–student online relationship requires a valid non-revoked Invite Code AND explicit Teacher Approval before becoming `active`. | DEC-003 |
| **RULE-005** | In MVP, a student may have at most **one `active` teacher relationship** and cannot submit a new connection request while an `active` relationship or `pending` request already exists. | DEC-003 |
| **RULE-006** | Upon approving an online student, the teacher must explicitly bind them 1-to-1 to an unlinked local `Student` record or create a new local `Student` record; no automatic name/phone matching is permitted. | DEC-004 |
| **RULE-007** | Terminating a relationship (`status = 'ended'`) immediately blocks new submissions and assignments, cancels open assignments, cancels/deletes pending unevaluated cloud audio, revokes ongoing cloud audio access, and retains published textual evaluations read-only for both sides. | DEC-004, DEC-005 |
| **RULE-008** | Every online recitation and assignment stores both its selection mode (`surah_ayah`, `full_surah`, `page_range`, `juz_quarter`) and its resolved canonical ordered list of `1..N` `(surah_id, from_ayah, to_ayah)` segments against the verified Madinah 15-line Hafs reference tables. | DEC-005 |
| **RULE-009** | Recitation audio MUST be recorded in AAC-LC mono `.m4a` targeting 48 kbps (validated against 32 kbps via `AC-015`), with server-enforced configurable caps of **15 minutes** and **10 MB** per file. | DEC-006 |
| **RULE-010** | A submission MUST NOT enter `submitted` (delivered) status until both the cloud audio object and database record are validated server-side under a unique `client_submission_id`. | DEC-007 |
| **RULE-011** | Students may delete local `draft`s, cancel in-flight uploads, and withdraw `submitted` recitations ONLY while unreviewed; once `in_review` or `evaluated`, student withdrawal is forbidden. | DEC-007 |
| **RULE-012** | Retakes initiated from an evaluated `يُعاد` submission pre-fill the same portion and link via `parent_submission_id`, incremented `attempt_number`, and inherited `assignment_id` (if applicable). | DEC-007, DEC-005 |
| **RULE-013** | Every published evaluation MUST include a mandatory `RecitationOutcome` (`اجتاز` or `يُعاد`). The 4 criteria (`الحفظ`, `التجويد`, `الطلاقة`, `التشكيل`, `0.0–10.0`), general notes, and timestamped notes (`0..N`) are optional; when numeric scores are entered, `finalScore` and grade band MUST use Samma3ly's exact existing `GradeUtils` formula. | DEC-008 |
| **RULE-014** | Only the submission's authorized `teacher_id` may author, save drafts of, publish, or edit an evaluation. Students may read an evaluation ONLY after `status = 'published'`. | DEC-008 |
| **RULE-015** | Editing a published evaluation increments `edit_version`, updates `edited_at`, displays `"تم التعديل"` to the student, notifies the student, and idempotently reconciles linked assignment status and linked local teacher `Session`. | DEC-008, DEC-009 |
| **RULE-016** | A local individual `Session` is automatically upserted (keyed by `online_submission_id`) ONLY when the teacher publishes or edits an evaluation for a locally linked student — never on raw student submission. | DEC-009 |
| **RULE-017** | Memorization progress MUST NEVER advance on `يُعاد`. Manual `JuzQuarterProgress` quarters MUST NEVER be auto-marked silently. On New Memorization `اجتاز`, `ProgressService` updates via the linked local session and offers the teacher a quick confirmation shortcut to mark `MemorizedRanges`/`JuzQuarterProgress`. | DEC-009 |
| **RULE-018** | Local JSON `BackupService` covers local offline teacher data and link metadata only (excluding cloud audio and auth tokens); cloud recitation data re-syncs from PostgreSQL on login. | DEC-009 |
| **RULE-019** | Evaluated cloud audio is purged automatically **14 days after evaluation publication** while textual feedback remains permanently. Unevaluated audio is protected up to **60 days** (reminders at day 7 & 14; warning at day 45; purge at day 60). Orphaned uploads are purged after 24 hours. | DEC-010 |
| **RULE-020** | Server enforces configurable per-student quotas (**4/day**, **125/rolling 30 days**, **5 concurrent unevaluated**, **10 MB/file**) and a global storage circuit breaker (**75% / 750 MB** operator warning; **90% / 900 MB** graceful upload pause while reads and offline features continue). | DEC-010, BC-001 |
| **RULE-021** | Push notifications (FCM Spark `$0`) carry metadata only and are strictly additive; core workflows MUST remain fully functional if FCM fails or permissions are denied. | DEC-011 |
| **RULE-022** | Cloud data minimization prohibits uploading local teacher student PII (`phone`, `address`, `parentName`, `parentPhone`) to the cloud. Minors require explicit guardian consent acknowledgement (or parent-operated Student Mode). | DEC-012 |
| **RULE-023** | Self-service cloud account deletion (`"حذف حسابي السحابي"`) deletes cloud audio, active links, pending items, tokens, and cloud profile/auth identity while strictly preserving local offline SQLite teacher data on-device. | DEC-012, BC-002 |
| **RULE-024** | No paid resource, credit card, domain purchase, or billable tier upgrade may be provisioned or activated without explicit prior approval from the project owner. | BC-001 |

---

## 15. Role and Permission Matrix

| Capability / Action | Offline Teacher | Online Teacher Mode | Online Student Mode | Dual-Role Account | Ended Link / Unrelated User |
| :--- | :---: | :---: | :---: | :---: | :---: |
| Local Students, Groups, Sessions, Goals, Schedules, Progress, Reports, JSON Backup | Full | Full | N/A (Local Teacher data stays in Teacher Mode) | Full (Teacher Mode only) | Local device only |
| Generate / Revoke Invite Code | — | Own codes only | — | Teacher Mode only | Denied |
| Submit Connection Request | — | — | Yes (if no active/pending link; `<> self`) | Student Mode (`<> self`) | Denied if unrelated |
| Approve / Reject Connection & Link Local Student | — | Own incoming requests only | — | Teacher Mode (`<> self`) | Denied |
| Terminate Active Relationship | — | Own active links | Own active link | Own active links | Denied |
| Create / Edit / Cancel Assigned Tasks | — | Own active students only | Read-only (own tasks) | Per active relationship role | Denied |
| Record / Edit / Delete Local Drafts | — | — | Own device drafts | Student Mode only | Local device only |
| Upload / Submit Recitation | — | — | To own single active teacher only | Student Mode (`<> self`) | Denied |
| Withdraw Unreviewed Submission (`submitted`) | — | — | Own unreviewed submission only | Student Mode only | Denied |
| Play Cloud Audio (via Short-Lived Signed URL) | — | Own active/assigned submissions (while unexpired) | Own submissions (while unexpired) | Strictly per submission ownership | Denied |
| Save / Resume Evaluation Draft & Timestamp Notes | — | Own received submissions only | Denied (drafts invisible to student) | Teacher Mode (`<> self`) | Denied |
| Publish / Edit Evaluation | — | Own received submissions only | Read-only after `published` | Teacher Mode (`<> self`) | Denied |
| Read Published Textual Evaluations (Post-Expiry / Post-End) | — | Own authored evaluations (read-only after end) | Own received evaluations (read-only) | Own records only | Denied |
| Delete Cloud Account (`حذف حسابي السحابي`) | N/A | Own cloud account (preserves local SQLite) | Own cloud account | Own cloud account (preserves local SQLite) | Denied |

---

## 16. End-to-End Business Workflows

### 16.1 Primary 13-Step End-to-End Recitation Workflow (Ad-Hoc & Teacher-Assigned)
1. **Access & Onboarding:** Student opens Samma3ly, signs in with Google (`FR-002`), completes display name + minor/guardian acknowledgement (`FR-008`), and enters Student Mode.
2. **Connect With Teacher:** Teacher generates an Invite Code (`FR-009`) and shares it with the student. Student enters the code (`FR-010`) → Teacher receives notification, approves the request, and explicitly links the student to an existing or new local `Student` record (`FR-013`).
3. **Select Quran Portion (or Open Assignment):** Either (a) Teacher creates an Assigned Recitation Task (`FR-020`) and student taps **"ابدأ التسميع"** (`FR-021`), OR (b) student starts an ad-hoc recitation (`FR-022`) and selects Surah+Ayah, Full Surah, Mushaf Page range, or Juz/Quarter + Recitation Type + optional notes (`FR-018`, `FR-019`).
4. **Record Audio:** App checks microphone permission & first-time privacy notice (`FR-023`) and device storage (`FR-027`). Student records AAC-LC mono `.m4a` (`FR-024`), optionally pausing/resuming, with local draft persistence (`FR-026`).
5. **Preview & Refine:** Student listens to the local recording, seeks to verify clarity, and optionally re-records or saves as draft (`FR-025`, `FR-026`).
6. **Submit to Teacher:** Student reviews summary (`FR-029`) and taps Submit. App enforces local & server quotas (`FR-028`, `FR-062`, `FR-063`), uploads `.m4a` with progress/retry (`FR-030`), and finalizes delivery atomically on server confirmation (`FR-031`, `FR-032`).
7. **Asynchronous Receipt:** Teacher receives in-app notification + Realtime update + FCM push (`FR-056`–`FR-058`); submission remains persistently available in Teacher Inbox (`FR-036`) even if teacher was offline.
8. **Listen & Cache:** Teacher opens the submission (`in_review`), app fetches a short-lived signed URL and caches the `.m4a` locally (`FR-040`), and teacher listens with seek/replay/speed controls (`FR-041`).
9. **Annotate & Evaluate:** Teacher taps to add timestamp-anchored Tajweed/Hifz notes (`FR-042`), enters optional 4-criteria (`0–10`) scores and general feedback, selects mandatory outcome (`اجتاز` or `يُعاد`, `FR-043`), optionally saving/resuming drafts (`FR-044`).
10. **Publish Evaluation:** Teacher publishes (`FR-045`); evaluation locks out student withdrawal permanently, sets 14-day cloud audio expiry, updates linked assignment status, and notifies the student.
11. **Student Reviews Feedback:** Student opens the published evaluation (`FR-047`), views outcome/scores/notes, taps timestamped notes to jump directly to exact recitation moments (`FR-048`), and optionally saves a local copy before audio expires (`FR-061`). If `يُعاد`, student can tap **"إعادة التسميع"** to submit a linked retake (`FR-035`).
12. **Permanent Learning History:** Evaluation text, scores, outcome, and timestamp labels persist permanently in student & teacher histories even after cloud audio expires after 14 days (`FR-049`, `FR-060`).
13. **Local Sessions, Reports & Progress Integration:** On evaluation publication (and any subsequent teacher edit `FR-046`), Samma3ly idempotently upserts a linked local individual `Session` (`FR-050`, `FR-051`), updating teacher Reports/Dashboard (`FR-052`); on New Memorization `اجتاز`, `ProgressService` updates and the teacher gets a quick confirmation shortcut to mark `MemorizedRanges`/`JuzQuarterProgress` (`FR-053`).

### 16.2 Offline Draft & Network-Loss Recovery Workflow
1. Student records recitation with no internet → saved safely as local `draft` (`FR-026`).
2. App is closed or device restarts → draft persists and remains playable locally.
3. Student taps Submit on flaky network → upload drops mid-transfer → status becomes `upload_failed` (never `submitted`), local `.m4a` stays intact, and student taps Retry when online (`FR-030`, `FR-031`).
4. Server verifies `client_submission_id` so retries never create duplicates (`FR-032`).

### 16.3 Relationship Termination & Account Deletion Workflows
- **Termination (`FR-015`):** Either party confirms termination → link becomes `ended`, open assignments become `cancelled`, unreviewed `submitted`/`in_review` audio is purged immediately, active upload/assignment rights revoke immediately, and published text evaluations remain read-only.
- **Cloud Account Deletion (`FR-007`):** User confirms `"حذف حسابي السحابي"` → sessions & FCM tokens revoked, owned cloud audio deleted from storage, active links ended, pending items cancelled, cloud profile/auth deleted; on-device offline SQLite teacher database remains 100% intact.

---

## 17. Submission, Evaluation, Assignment, Relationship & Audio Lifecycle Definitions

### 17.1 Submission Lifecycle
```text
[draft (local)] ──(submit)──▶ [uploading (local)] ──(network fail)──▶ [upload_failed (local)] ──(retry)──▶ [uploading]
      │                              │                                        │
   (delete)                       (cancel)                                 (delete)
      ▼                              ▼                                        ▼
  [deleted]                       [draft]                                 [deleted]

[uploading] ──(server verifies audio + metadata)──▶ [submitted (cloud)]
                                                          │
                       ┌──────────────────┬───────────────┼──────────────────────┐
                (student withdraws)  (teacher opens/  (link ended /           (60d no review)
                                      saves draft)     account deleted)
                       ▼                  ▼               ▼                      ▼
                  [withdrawn]        [in_review]     [cancelled]             [expired]
               (cloud audio purged)       │        (cloud audio purged)   (cloud audio purged)
                                          │
                        ┌─────────────────┼──────────────────┐
                 (teacher publishes)  (link ended)     (60d no publish)
                        ▼                 ▼                  ▼
                   [evaluated]       [cancelled]         [expired]
               (text permanent;    (audio purged)      (audio purged)
                audio expires +14d)
```

### 17.2 Evaluation Lifecycle
- `draft` (visible to teacher only; resumable; editable) ──(publish)──▶ `published` (`edit_version = 1`, visible read-only to student; triggers local session upsert + notifications) ──(teacher edit)──▶ `published` (`edit_version += 1`, `edited_at` set, `"تم التعديل"` badge shown, student notified, linked local session & assignment status updated idempotently).

### 17.3 Teacher-Assigned Task Lifecycle (`DEC-005` B2)
- `assigned` ──(student submits linked recitation)──▶ `submitted` ──(teacher publishes `اجتاز`)──▶ `completed`.
- `submitted` ──(teacher publishes `يُعاد`)──▶ `needs_repeat` ──(student submits linked retake)──▶ `submitted`.
- `assigned` / `submitted` / `needs_repeat` ──(teacher cancels task OR relationship ends)──▶ `cancelled` (if `submitted`, pending audio purged on relationship end).
- Post-publication edit flipping `اجتاز` ↔ `يُعاد` updates assignment status correspondingly (`completed` ↔ `needs_repeat`).

### 17.4 Relationship Lifecycle (`DEC-003`, `DEC-004`)
- `pending` ──(teacher approves + links local student)──▶ `active` ──(either party ends / account deleted)──▶ `ended`.
- `pending` ──(teacher rejects)──▶ `rejected` (student may request another teacher).
- `pending` ──(student cancels)──▶ `cancelled`.

### 17.5 Cloud Audio Asset Lifecycle (`DEC-010`)
- `uploading` ──(server verification)──▶ `available` (private bucket, short-lived signed URLs only).
- `uploading` (unfinalized > 24h) ──(daily orphan purge)──▶ `deleted` (removed from object storage).
- `available` ──(14d post-evaluation OR 60d unevaluated OR withdrawal OR link end on pending OR account delete)──▶ `expired` / `deleted` (object removed from storage; DB retains textual submission/evaluation metadata).

---

## 18. Data Ownership and Retention Policies

| Data Category | Primary Owner | Canonical Store | Retention Policy | On Relationship End | On Cloud Account Deletion |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Local Offline Teacher Data (Students, Groups, Sessions, Goals, Schedules, Progress) | Teacher | Device SQLite (Drift) | Indefinite (user-controlled + JSON backup) | Preserved locally | **Strictly preserved locally (`DEC-012`)** |
| Local Unsent Recitation Drafts | Student | Device local storage | Until submitted or deleted by student | Preserved locally as unsent drafts (cannot submit to ended teacher) | Cleared on sign-out/delete confirmation |
| Cloud Recitation Audio (`.m4a`) | Submitting Student (licensed to active Teacher for evaluation) | Private Cloud Storage | **14 days post-evaluation publication**; max **60 days** if unevaluated; **24h** if orphaned (`DEC-010`) | Pending audio purged immediately; ongoing signed-URL access revoked | **Purged immediately from object storage** |
| Published Textual Evaluations, Scores & Timestamp Notes | Co-authored record (Student learning history + Teacher evaluation record) | Cloud PostgreSQL (+ linked local `Session` on teacher device) | Permanent while account exists (independent of audio retention) | Retained **read-only** for both parties (`DEC-004`) | User's cloud profile/auth & personal access deleted (`DEC-012`); teacher's already-synced local `Session` stays on teacher's device |
| Teacher-Assigned Tasks | Teacher (assigned to Student) | Cloud PostgreSQL | Completed tasks retained as history; open tasks expire on cancel/end | Open tasks `cancelled`; completed tasks read-only | Open tasks cancelled; user cloud records deleted |
| Device Local Saved Audio Copies ("Save copy to device") | Saving User | User's local device | User-controlled (explicit privacy notice) | User-controlled | User-controlled |

---

## 19. Privacy and Security Requirements

Detailed requirements are specified in Sections **13.1 (`NFR-001`–`NFR-008`)** and **13.2 (`NFR-009`–`NFR-013`)** and enforced via **RULE-001, RULE-003, RULE-004, RULE-006, RULE-007, RULE-014, RULE-021, RULE-022, RULE-023**.

Mandatory security verification gates before production release:
1. Automated RLS denial-path tests confirming: (a) Student A cannot read/write Student B's submissions, audio URLs, or evaluations; (b) Teacher A cannot read Teacher B's students, submissions, or evaluations (including former students); (c) Dual-role User X cannot link to, submit to, or evaluate User X; (d) Student cannot read `draft` evaluations or write to evaluation tables; (e) Ended relationship immediately denies new uploads, new assignments, and new signed URLs.
2. Static repository & APK audit confirming zero service-role keys, DB passwords, or Firebase private keys in code or build artifacts.
3. Server-side validation rejecting oversized (>10 MB), non-M4A, or quota-exceeding uploads even if the Flutter client is bypassed.

---

## 20. Cost and Capacity Analysis

The full mathematical model, formulas, verified provider limits (`2026-12-09`), 15/50/100/200/500-student projections (both Model A `32 kbps / 30d` baseline and Model B `48 kbps / 14d post-eval` approved target), expansion thresholds, and zero-budget operating strategy are maintained in **`COST_AND_CAPACITY_ANALYSIS.md` (CCA-001)**.

Executive summary of capacity on **Supabase Free (`$0/mo`, 1 GB storage, 5 GB uncached egress)**:
- **Pilot (15 students):** `144 MB` storage (**14.4%**, **6.9× headroom**) and `368–570 MB/mo` egress (**7.4–11.4%**) under approved Model B (`48 kbps`, 14d post-eval retention) → **HIGH-MARGIN PASS**.
- **50 students:** `480 MB` storage (**48.0%**) and `1.23–1.90 GB/mo` egress (**24.5–38.0%**) → **PASS**.
- **First Expansion Threshold:** Storage hits **75% warning (750 MB)** at **~78 students** and **90% upload circuit breaker (900 MB)** at **~93 students** (or **~140 students** if `32 kbps` passes the Tajweed listening test `AC-015`).
- **Post-Free Path (Requires Explicit Owner Approval):** Supabase Pro (`$25/mo`) cleanly scales to **500+ students** (100 GB storage, 250 GB egress, 8 GB DB, automated daily backups, no inactivity pause).

---

## 21. MVP Prioritization (MoSCoW)

| Priority | Included Capabilities |
| :--- | :--- |
| **Must Have (MVP Launch Gate)** | Offline Teacher Mode preservation (`FR-001`, `FR-005`), Google OAuth (`FR-002`), Dual-Role Mode Switcher (`FR-003`, `FR-004`), Self-Service Cloud Account Deletion (`FR-007`), Minor/Guardian Consent (`FR-008`), Revocable Invite Code + Teacher Approval + 1 Active Teacher + 1-to-1 Local Linking + Soft Termination (`FR-009`–`FR-016`), Canonical 604-Page & 240-Quarter Madinah Mushaf Picker + Teacher-Assigned Tasks (`FR-017`–`FR-022`), AAC-LC `.m4a` Recorder + Local Drafts (`FR-023`–`FR-028`), Reliable Atomic Upload + Withdrawal + Retakes (`FR-029`–`FR-035`), Teacher Inbox (`FR-036`–`FR-039`), Cached Playback + Timestamped Notes + 4-Criteria/Outcome Evaluation + Drafts + Publish/Edit (`FR-040`–`FR-049`), Idempotent Local Session Integration + Approved Progress Rules + `BackupService` Hardening (`FR-050`–`FR-055`), 3-Layer Notifications incl. FCM Spark (`FR-056`–`FR-059`), Hybrid Server Retention + Local Save + Server Quotas + 90% Circuit Breaker (`FR-060`–`FR-063`), All `Must` NFRs (`NFR-001`–`NFR-028`). |
| **Should Have (MVP Quality Target)** | Operator Storage & Usage Status overview (`FR-064`). |
| **Could Have (Post-MVP Fast-Follow)** | Multi-teacher support per student (`DEC-003`), recurring/group-broadcast assignments, full evaluation version snapshot diff history (`DEC-008`), additional auth providers (Apple/Email+Custom Domain). |
| **Won't Have (Out of Scope)** | Live audio/video calls, AI Tajweed/ASR correction, payments/subscriptions, public teacher marketplace, separate parent app, admin web portal, separate student/teacher codebases. |

---

## 22. Business Acceptance Criteria

| AC ID | Acceptance Criterion (Measurable Verification) | Traces To |
| :--- | :--- | :--- |
| **AC-001** | **Full End-to-End Loop (Zero External Apps):** On two separate physical Android devices (Student & Teacher), execute all 13 workflow steps (connect via invite code → approve & link → assign/select portion → record → preview → submit → receive while teacher offline → play & add ≥2 timestamped notes + 4 scores + `اجتاز`/`يُعاد` → publish → student receives, taps timestamp note, sees updated history → teacher sees linked local session & report) with zero WhatsApp/external tools. | OBJ-01, BR-001..BR-011 |
| **AC-002** | **Offline Preservation & Upgrade Safety:** Upgrading an existing v10 local database with students, groups, sessions, goals, schedules, and `JuzQuarterProgress` succeeds with zero data loss; all existing offline features remain 100% functional in Airplane Mode with no Google Sign-In required; existing automated test suite passes. | OBJ-02, BC-002, BC-004, FR-001, FR-005 |
| **AC-003** | **Google OAuth & Persistent Session:** User signs in via Google OAuth (`$0`, no SMTP), closes and reopens the app, and remains authenticated; signing out revokes cloud session & FCM token without touching local offline teacher SQLite data. | BR-001, FR-002, FR-006 |
| **AC-004** | **Dual-Role Switcher & Self-Link Prevention:** A single Google account activates both Teacher and Student modes, switches cleanly between isolated Teacher and Student shells, and is rejected server-side if attempting to redeem its own invite code or submit to itself. | BR-002, FR-003, FR-004, FR-011, NFR-003 |
| **AC-005** | **Invite Code Revocation & Approval Gate:** Revoking an invite code immediately blocks new requests using the old code while leaving existing linked students unaffected; a pending student cannot submit audio until teacher explicitly approves. | BR-003, FR-009, FR-010, FR-012 |
| **AC-006** | **Single Active Teacher Enforcement:** A student with 1 active teacher (or 1 pending request) is blocked server-side from submitting a second connection request until the current link/request ends. | BR-003, FR-010, FR-011, RULE-005 |
| **AC-007** | **1-to-1 Local Student Mapping:** Approving a student forces explicit linking to an unlinked local `Student` or creating a new one; attempting to link two different online students to the same local `Student` is rejected; reconnecting the same student reuses their local record without duplication. | BR-003, FR-013, FR-016 |
| **AC-008** | **Relationship Termination Hygiene:** Terminating an active link immediately blocks new submissions/assignments, cancels open assignments, purges pending unevaluated cloud audio from storage, revokes audio URLs, and retains published textual evaluations read-only for both parties. | BR-003, FR-015, RULE-007 |
| **AC-009** | **Canonical 604-Page & 240-Quarter Verification:** Automated verification test confirms all 604 Madinah Mushaf pages and 240 Juz quarters are contiguous (1:1 → 114:6), gapless, overlap-free, in-bounds against `Surahs.ayahCount`, and cross-checked against two authoritative open Quran sources; multi-surah page selections (e.g., Page 604: Surahs 112–114) resolve to ordered segments accurately. | BR-004, FR-017, FR-018 |
| **AC-010** | **Teacher-Assigned Tasks End-to-End:** Teacher creates an assignment (portion, type, due date, instructions); student receives notification, taps **"ابدأ التسميع"** (portion pre-filled), submits, and assignment status transitions `assigned → submitted → needs_repeat → submitted → completed` across a retake cycle. | BR-004, FR-020, FR-021, FR-035 |
| **AC-011** | **Ad-Hoc Submission Support:** Student submits a recitation without any teacher assignment across all 4 selection modes (`surah_ayah`, `full_surah`, `page_range`, `juz_quarter`) and both types (`حفظ جديد`, `مراجعة`). | BR-004, FR-018, FR-019, FR-022 |
| **AC-012** | **Microphone Permission & First-Time Privacy Disclosure:** First recording prompts clear Arabic privacy/retention notice + Android `RECORD_AUDIO` permission; denying permission shows recoverable Arabic guidance without crashing. | BR-005, FR-023, NFR-010 |
| **AC-013** | **Local Draft Persistence & Interruption Handling:** Recording survives app backgrounding/incoming call interruption cleanly without corrupted `.m4a`; saved draft persists across force-close and Airplane Mode; low-storage device condition (<20 MB) is caught gracefully before recording. | BR-005, FR-026, FR-027, NFR-014 |
| **AC-014** | **Configurable Duration & File-Size Enforcement:** Recording auto-stops cleanly at 15 min; both client pre-flight and direct server API test reject files >10 MB or non-`.m4a` payloads. | BR-005, FR-024, FR-028, NFR-005 |
| **AC-015** | **Mandatory Real-Device Arabic Quran Tajweed Listening Gate:** Record actual Arabic Quran recitations (including *ghunnah*, *qalqalah*, *madd*, and subtle *makharij* contrasts such as `س/ص`, `ت/ط`, `ح/ه`) on ≥2 physical Android devices at `32 kbps` and `48 kbps` AAC-LC mono `.m4a`; verified by a Quran teacher/project owner that selected bitrate delivers clear Tajweed assessment with zero seeking glitches in `just_audio` and file size ≤ 1.6 MB / 4 min. | OBJ-04, BR-005, DEC-006, NFR-022 |
| **AC-016** | **Atomic Upload, Retry & Duplicate Prevention:** Disconnecting network mid-upload transitions state to `upload_failed` (never `submitted`, invisible in teacher inbox); retrying on reconnect with same `client_submission_id` succeeds once with zero duplicate rows; orphaned storage object test confirms cleanup within 24h. | BR-006, FR-030, FR-031, FR-032, NFR-015, NFR-016 |
| **AC-017** | **Student Withdrawal Guard:** Student withdraws a `submitted` (unreviewed) recitation → cloud audio deleted immediately and removed from teacher pending inbox; once teacher opens/saves a draft (`in_review`) or publishes (`evaluated`), withdrawal is rejected server-side. | BR-006, FR-033, RULE-011 |
| **AC-018** | **Retake Linkage:** After teacher publishes `يُعاد`, student taps **"إعادة التسميع"** → new submission pre-fills exact portion and records `parent_submission_id` and `attempt_number = 2` (and inherits `assignment_id` if applicable). | BR-006, FR-035, RULE-012 |
| **AC-019** | **Teacher Offline Delivery & Inbox Filtering:** Student submits while teacher device is offline/killed; when teacher reconnects, submission appears in inbox with accurate metadata and responds to status/student/type filters and pagination (20/page). | BR-007, FR-036, FR-037, FR-038, NFR-020 |
| **AC-020** | **Cached Audio Playback & Speed Control:** Teacher plays a submission, seeks repeatedly, replays segments, and changes speed (`0.75×`–`1.5×`); network trace confirms 2nd+ playback on same device uses **0 bytes** cloud egress from local cache. | BR-007, FR-040, FR-041, NFR-021 |
| **AC-021** | **Timestamped Notes & Seek Accuracy:** Teacher adds ≥3 timestamped notes (with optional Ayah/category), saves draft, closes app, resumes draft, edits/deletes a note, and publishes; student taps each note and player seeks within **±0.5s** of recorded timestamp. | OBJ-04, BR-008, BR-009, FR-042, FR-044, FR-048, NFR-019 |
| **AC-022** | **Existing Evaluation Scale Compatibility:** Entering 4 criteria (`الحفظ`, `التجويد`, `الطلاقة`, `التشكيل` `0–10`) produces identical `finalScore` and `GradeUtils` band as offline Samma3ly; publishing with mandatory `اجتاز`/`يُعاد` only (empty numeric scores) is permitted cleanly. | BR-008, FR-043, FR-045, RULE-013 |
| **AC-023** | **Post-Publication Evaluation Edit Transparency:** Teacher edits a published evaluation → `edit_version` increments, `edited_at` updates, student sees `"تم التعديل"` badge and receives notification, and linked assignment status reconciles if outcome changed. | BR-008, FR-046, FR-047, RULE-015 |
| **AC-024** | **Idempotent Local Session & Report Integration:** Publishing an evaluation for a locally linked student auto-creates 1 linked local `Session` visible in Student Details, Sessions, Dashboard, and Reports; editing the evaluation updates that exact session (count remains 1); raw student submission creates 0 local sessions. | OBJ-05, BR-010, FR-050, FR-051, FR-052 |
| **AC-025** | **Approved Memorization Progress Rules:** Publishing `يُعاد` makes zero changes to `ProgressService`, `MemorizedRanges`, or `JuzQuarterProgress`; publishing New Memorization `اجتاز` updates `ProgressService` via linked session, does NOT silently mutate `JuzQuarterProgress`, and presents quick confirmation shortcut to mark corresponding `MemorizedRanges`/`JuzQuarterProgress`. | OBJ-05, BR-010, FR-053, RULE-017 |
| **AC-026** | **Local Backup Hardening & Boundary:** Local JSON backup exports all 17+ local tables (remediating the 5-table gap) plus local-to-cloud link metadata, excludes cloud audio blobs and OAuth tokens, and restores atomically inside a SQLite transaction without breaking pre-v10 backups. | BR-010, FR-054, FR-055, RULE-018 |
| **AC-027** | **RLS Cross-User & Cross-Teacher Isolation Suite:** Automated server-side RLS test suite passes 100% denial checks across Student A vs. Student B, Teacher A vs. Teacher B (including former students), Student write to evaluations, Student read of draft evaluations, and Ended link upload/signed-URL attempts. | OBJ-06, BR-013, NFR-001, NFR-002, NFR-003, NFR-004 |
| **AC-028** | **Zero Embedded Secrets & Private Bucket Check:** Repository/APK scan confirms zero `service_role`, DB password, or Firebase private key strings; unauthenticated HTTP GET to any storage object URL returns `401/403`; signed URLs expire within ≤15 min. | OBJ-06, BR-013, NFR-004, NFR-007, NFR-008 |
| **AC-029** | **Minors, Cloud Data Minimization & Self-Service Deletion:** Cloud DB inspection confirms zero student phone/address/parent-phone fields exist in cloud tables; minor onboarding records guardian consent timestamp; invoking `"حذف حسابي السحابي"` deletes cloud audio/links/profile/auth immediately while leaving local offline SQLite teacher DB untouched. | OBJ-06, BR-013, FR-007, FR-008, NFR-009, NFR-011, NFR-013 |
| **AC-030** | **3-Layer Notifications & Push-Failure Resilience:** All 9 notification event types persist in the in-app feed, update live via Realtime, and deliver metadata-only FCM pushes (zero PII/URLs in payload); disabling FCM/OS notifications still allows 100% completion of the recitation workflow via in-app feed and inbox refresh. | BR-011, FR-056..FR-059, NFR-012, NFR-018 |
| **AC-031** | **Server-Side Hybrid Retention & Post-Expiry Text Persistence:** Automated scheduled job (running with all clients closed) purges cloud audio 14 days post-evaluation and 60 days unevaluated (after day 7/14/45 alerts); after expiry, student & teacher still view complete scores, general notes, and timestamp labels with clear audio-expired banner; explicit "Save copy to device" works prior to expiry with privacy notice. | OBJ-03, BR-009, BR-012, FR-049, FR-060, FR-061 |
| **AC-032** | **Server Quotas, 90% Circuit Breaker & Zero-Budget Compliance:** Automated test confirms server rejects 4th daily submission, 26th monthly submission, 6th concurrent unevaluated submission, and >10 MB uploads with localized Arabic messages; simulating 75% bucket usage triggers operator warning and 90% gracefully blocks new uploads while keeping reads, evaluations, and offline mode working; total recurring bill verified `$0.00` with no credit card attached. | OBJ-03, BC-001, BR-012, FR-062, FR-063, NFR-017 |
| **AC-033** | **Arabic RTL & Design-System Compliance:** All new screens pass RTL layout inspection (`ar_SA`), match `docs/DESIGN_SPEC.md` color/font/card/icon tokens, enforce ≥44 px touch targets, and display zero untranslated English error strings. | BR-014, NFR-026, NFR-027, NFR-028 |

---

## 23. Risks and Mitigations

| Risk ID | Risk Description | Likelihood | Impact | Mitigation |
| :--- | :--- | :---: | :---: | :--- |
| **RISK-001** | **Supabase Free 1 GB Storage Exhaustion** if user count exceeds ~93 active students (at 48 kbps, 14d post-eval) or many long 15-min files are uploaded. | Medium | High | Per-student quotas (`FR-062`), 14d post-evaluation automated purge (`FR-060`), 75% alert & 90% upload circuit breaker (`FR-063`), and optional bitrate tuning to 32 kbps if `AC-015` passes. |
| **RISK-002** | **Supabase Free 7-Day Inactivity Pause** pauses project during quiet periods (e.g., Ramadan break / holidays). | Medium | High | Daily server retention/health job (`pg_cron` + optional GitHub Actions ping) keeps DB active while pruning `cron.job_run_details` older than 7 days (`FEASIBILITY_ASSESSMENT.md`). |
| **RISK-003** | **No Native Automated Backups on Supabase Free** creates data-loss exposure on operator error or cloud incident. | Low | High | Implement scheduled weekly external logical backup (e.g., GitHub Actions `pg_dump` to private encrypted artifact/storage) during technical implementation. |
| **RISK-004** | **Android Hardware AAC Encoder Variance** (some budget ROMs distort low-bitrate mono AAC or misreport durations). | Medium | High | Mandatory physical-device Tajweed listening test (`AC-015`) across ≥2 Android devices before release; strictly use `.m4a` container (`record` + `just_audio`). |
| **RISK-005** | **Dual-Role Account Confusion or RLS Bypass (`DEC-002`)** leading to self-linking or Teacher/Student state leakage. | Low | High | DB `CHECK (teacher_id <> student_id)`, relationship-scoped RLS policies (`NFR-001`–`NFR-003`), visually distinct Teacher/Student navigation shells, and mandatory RLS denial tests (`AC-027`). |
| **RISK-006** | **Mushaf Page/Quarter Dataset Inaccuracy (`DEC-005` A2)** causing wrong Ayah boundaries for a selected page or quarter. | Low | High | Programmatic cross-verification against two independent authoritative Hafs Madinah sources + automated contiguity/bounds test (`AC-009`), matching `_juzRangeData` rigor. |
| **RISK-007** | **Multi-Surah New Memorization vs. `SessionMemorizations.session_id UNIQUE` (`DEC-005` + `DEC-009`)** causing local integration bugs or backup regressions. | Medium | Medium | Address explicitly in technical design via append-only Drift migration (`v11+`) + `SchemaVerifier` tests + backward-compatible `BackupService` hardening (`FR-055`, `AC-026`). |
| **RISK-008** | **Students Without a Google Account (`DEC-001`)** (e.g., young children without personal devices/Google accounts). | Medium | Medium | Explicitly support parent-operated Student Mode via a parent's Google account with guardian consent (`FR-008`, `DEC-012`). |
| **RISK-009** | **Flaky Mobile Networks Mid-Upload** causing phantom submissions or lost student recordings. | High | High | Local-first draft persistence (`FR-026`), retryable uploads (`FR-030`), server-verified atomic delivery (`FR-031`), `client_submission_id` idempotency (`FR-032`), 24h orphan storage purge (`FR-060`). |
| **RISK-010** | **Free-Tier Provider Policy Changes** (Supabase or FCM Spark narrowing free quotas in future). | Low | High | Isolate all cloud calls behind repository interfaces (`NFR-023`) and stick to standard PostgreSQL + S3-like storage semantics so migration to self-hosted Supabase, Appwrite, or custom backend + R2 stays viable. |
| **RISK-011** | **FCM Background Push Suppression on Aggressive Android OEMs** (Xiaomi/Huawei/Oppo battery savers). | High | Medium | 3-layer notifications (`FR-056`–`FR-059`): in-app feed + Realtime + inbox pull-to-refresh ensure zero workflow breakage if push is delayed or blocked. |
| **RISK-012** | **Scope Creep From Expanded MVP (`DEC-005` A2/B2 + `DEC-002` B + `DEC-011` A)** delaying first usable release. | Medium | Medium | Technical planning phase should stage implementation into vertical milestones (Auth/Links → Recording/Submission/Evaluation → Assignments/Mushaf Pages → Push/Integration/Hardening) while keeping all MVP requirements within the frozen BRD scope. |

---

## 24. Decision Register

All **12 material business decisions (`DEC-001` through `DEC-012`)** are formally documented with options, trade-offs, cascading impacts, and verbatim owner approval evidence in **`DECISION_REGISTER.md` (DR-001)**. Zero material business decisions remain unresolved.

---

## 25. Requirements Traceability Matrix

Complete bidirectional traceability from Business Objectives & Constraints (`OBJ`/`BC`) → Approved Decisions (`DEC`) → Business Requirements (`BR`) → Functional & Non-Functional Requirements (`FR`/`NFR`) → Business Rules (`RULE`) → Acceptance Criteria (`AC`) is maintained in **`REQUIREMENTS_TRACEABILITY_MATRIX.md` (RTM-001)**.

---

## 26. Open Questions

### 26.1 Blocking Business Decisions
- **None (0 blocking items).** All 12 material business decisions (`DEC-001`–`DEC-012`) were resolved and approved during Gate A.

### 26.2 Non-Blocking Inputs Deferred to Technical Planning Phase
These are purely technical implementation choices (not business-policy blockers) to be resolved during the subsequent Master Implementation Planning phase:
1. **OQ-001 (Technical):** Exact Drift `v11` schema strategy for storing multi-surah `SessionMemorizations` segments while maintaining v1–v10 JSON backup restore compatibility (`DEC-005` A2 + `DEC-009` A1).
2. **OQ-002 (Technical):** Exact choice of `pg_cron` + `pg_net` vs. GitHub Actions scheduled cron (or both in primary/fallback) for daily audio retention purge, day 7/14/45 reminders, and weekly logical DB backup.
3. **OQ-003 (Technical):** Final runtime audio bitrate (`48 kbps` vs. `32 kbps` fallback) and sample rate (`22.05 / 24 / 44.1 kHz`) locked after executing the mandatory physical-device Tajweed listening test (`AC-015`).
4. **OQ-004 (Technical):** Local audio cache eviction cap (e.g., 100–200 MB LRU) and exact audio upload chunk/resumable mechanism (Supabase Storage standard vs. TUS resumable upload for >6 MB files).
5. **OQ-005 (Technical):** Resolving the 8 pre-existing golden pixel-diff failures in `test/widgets/shared_widgets_golden_test.dart` on Windows CI/local environment before adding new widget goldens.

---

## 27. Approval and Change-Control Process

### 27.1 Approval Log

| Gate | Scope | Status | Date | Approval Evidence |
| :--- | :--- | :---: | :---: | :--- |
| **Gate A** | Discovery, Current-State Assessment, Feasibility Assessment & Decision Packages 1–3 (`DEC-001`–`DEC-012`) | `APPROVED` | `2026-12-09` | Owner explicitly approved `DEC-001`–`DEC-012` and stated: *"I hereby approve Gate A (Discovery and Requirements Elicitation). Please record Gate A approval and proceed to draft the complete Gate B BRD package."* |
| **Gate B** | BRD v1.0, Cost & Capacity Analysis, RTM, Validation Review & Planning Handoff Freeze | `APPROVED & FROZEN` | `2026-12-09` | Owner explicitly stated: *"approve Gate B and authorize freezing BRD"* — frozen as `v1.0.0-approved`. |

### 27.2 Post-Freeze Change Control
Once Gate B is explicitly approved by the project owner, this BRD is frozen as **`v1.0.0-approved`**. Any subsequent change that alters:
- Mandatory business constraints (`BC-001`–`BC-005`), especially zero-budget operation (`BC-001`),
- Approved decisions (`DEC-001`–`DEC-012`),
- MVP scope boundaries (adding/removing `Must` requirements), or
- Security, privacy, retention, or authorization invariants (`NFR-001`–`NFR-013`, `RULE-001`–`RULE-024`)

MUST trigger a formal Change Request (incrementing BRD version to `v1.1.0` / `v2.0.0`), update `DECISION_REGISTER.md` and `REQUIREMENTS_TRACEABILITY_MATRIX.md`, and obtain explicit written owner approval before implementation.
