# Samma3ly — Online Recitation BRD Planning Handoff

- **Document ID:** HND-001
- **Approved BRD Version:** `1.0.0-approved` (`FROZEN`)
- **Gate A Status:** `APPROVED` (`2026-12-09`)
- **Gate B Status:** `APPROVED & FROZEN` (`2026-12-09`)
- **Date:** 2026-12-09
- **Purpose:** Self-contained briefing enabling a coding/architect agent in a **fresh session** to execute the Technical Architecture & Master Implementation Planning phase without relying on prior conversation history.

---

## 1. Approval Status & Evidence

- **Gate A (Discovery, Current State, Feasibility & Decisions `DEC-001`–`DEC-012`):** `APPROVED` (`2026-12-09`) — Owner explicitly approved all 12 decisions in Packages 1–3 and stated: *"I hereby approve Gate A (Discovery and Requirements Elicitation). Please record Gate A approval and proceed to draft the complete Gate B BRD package."*
- **Gate B (BRD Approval & Freeze — `v1.0.0-approved`):** `APPROVED & FROZEN` (`2026-12-09`) — Owner explicitly stated: *"approve Gate B and authorize freezing BRD"*. **This BRD package is authorized for Technical Architecture & Master Implementation Planning (Prompt 02).** Any change to frozen constraints (`BC-001`–`BC-005`), decisions (`DEC-001`–`DEC-012`), MVP `Must` scope, or security/privacy/retention invariants requires formal change control (`BUSINESS_REQUIREMENTS_DOCUMENT.md` §27.2).

---

## 2. Repository Baseline

- **Repository:** `https://github.com/Abd-Alrahman-Saed/Samma3ly`
- **Code Baseline:** `main` @ `7cc6c68` (`إصلاح فشل إنشاء/استعادة النسخة الاحتياطية`); BRD documentation lives on local branch `docs-online-recitation-brd` (unpushed).
- **Pre-existing Working Tree Note:** 7 unstaged desktop generated plugin registrant files (`linux/`, `macos/`, `windows/`) existed prior to BRD work and must not be modified or staged unless explicitly authorized.
- **Verified Toolchain:** Flutter `3.44.6`, Dart `3.12.2`, `flutter_riverpod ^2.5.1`, `go_router ^14.2.0`, `drift 2.34.0` (**exact pin** matching `drift_dev 2.34.0`), `freezed ^3.2.5`, Android `applicationId = "com.samma3ly.app"`.
- **Database Baseline:** `AppDatabase` (`schemaVersion = 10`, 17 tables, `PRAGMA foreign_keys = ON`, local auto-increment integer PKs, strict append-only migration discipline with `SchemaVerifier` tests in `test/migration_test.dart`).
- **Build & Test Baseline (`2026-12-09`):**
  - `flutter analyze`: **PASS** (0 errors, 0 warnings, 2 pre-existing `info` notices in `lib/features/settings/screens/settings_screen.dart:102,115`).
  - `flutter test`: **189/197 PASS** (all 189 functional/DAO/migration/service/widget tests pass; 8 golden pixel-diff failures in `test/widgets/shared_widgets_golden_test.dart`).
- **CI Requirement (`.github/workflows/ci.yml`):** Codegen MUST use scoped `dart run build_runner build --delete-conflicting-outputs --build-filter=...` commands covering all generated directories in a single invocation.

---

## 3. Authoritative Document Paths

All online-recitation requirements artifacts live under `docs/online-recitation/`:

1. `docs/online-recitation/BUSINESS_REQUIREMENTS_DOCUMENT.md` — Master 27-section BRD (`BR-001`–`BR-014`, `FR-001`–`FR-064`, `NFR-001`–`NFR-028`, `RULE-001`–`RULE-024`, `AC-001`–`AC-033`, `RISK-001`–`RISK-012`).
2. `docs/online-recitation/DECISION_REGISTER.md` — Verbatim owner approvals & cascading impacts for `DEC-001`–`DEC-012` + Gate A approval record.
3. `docs/online-recitation/REQUIREMENTS_TRACEABILITY_MATRIX.md` — Full bidirectional traceability (`OBJ`/`BC`/`DEC` ↔ `BR` ↔ `FR`/`NFR`/`RULE` ↔ `AC`).
4. `docs/online-recitation/COST_AND_CAPACITY_ANALYSIS.md` — Verified formulas, 15/50/100/200/500-student projections (Model A `32 kbps/30d` & Model B `48 kbps/14d post-eval`), bottlenecks, and `$0/mo` operating strategy.
5. `docs/online-recitation/FEASIBILITY_ASSESSMENT.md` — Provider free-tier verification (`2026-12-09`) with official URLs and backend alternatives comparison.
6. `docs/online-recitation/CURRENT_STATE_ASSESSMENT.md` — Evidence-based repository architecture, schema, domain logic, and technical debt audit.
7. `docs/online-recitation/BRD_HANDOFF.md` — This document.

**Pre-Existing Governing Repository Docs (Still Binding):**
- `docs/DESIGN_SPEC.md` — Sole authoritative visual design specification (Arabic `ar_SA` RTL, light mode only, `Cairo` + `Reem Kufi`, custom SVG stroke icons, `#FAF8F3` / `#1B5E4A` / `#FFFFFF` / `#EEE8DA`).
- `docs/IMPLEMENTATION_PLAN.md` — Historical Drift migration discipline and scoped `build_runner` guidance.

---

## 4. Approved Mandatory Constraints (`BC-001`–`BC-005`)

- **BC-001 (Zero-Budget):** `$0/month` recurring cost; **NO** credit card activation, **NO** paid domain, **NO** paid VPS, **NO** billable overages (disqualifies Cloudflare R2, Firebase Storage/Functions Blaze, and paid SMTP domains for MVP).
- **BC-002 (Preserve Existing Functionality):** Zero loss or regression of existing offline teacher features or local SQLite data.
- **BC-003 (Single Application):** One Flutter codebase & single Android APK (`com.samma3ly.app`).
- **BC-004 (Offline Compatibility):** Offline teacher app remains 100% functional without internet; students can record/preview/save drafts offline.
- **BC-005 (Android-First Release):** Initial MVP targets Android via signed APK on GitHub Releases.

---

## 5. Approved Business Decisions Summary (`DEC-001`–`DEC-012`)

| ID | Approved Decision |
| :--- | :--- |
| **DEC-001** | **Google Sign-In (OAuth) only** for MVP cloud auth (zero SMTP/domain cost; Google-managed recovery). |
| **DEC-002** | **Dual-role cloud account** (single account can hold both Teacher & Student capabilities with explicit in-app mode switcher; strict anti-self-link guard `teacher_id <> student_id`), while preserving **Offline Teacher Mode** with zero forced cloud sign-up. |
| **DEC-003** | **Revocable Invite Code + Mandatory Teacher Approval**; strictly **1 active teacher per student** in MVP (multi-teacher deferred post-MVP, modeled cleanly on a relationship table with partial unique index). |
| **DEC-004** | **Explicit 1-to-1 local student linking** (link approved online student to an existing unlinked local `Student` or create new); **soft relationship termination** (`ended`: cancels open assignments & purges pending audio immediately; keeps published text evaluations read-only). |
| **DEC-005** | **Canonical 604-page & 240-quarter Madinah 15-line Hafs lookup tables** alongside Surah/Ayah & Full Surah (auto-resolving into ordered `1..N` multi-surah segments) **+** **Teacher-Assigned Recitation Tasks** in MVP alongside ad-hoc student submissions. |
| **DEC-006** | **AAC-LC mono `.m4a` targeting `48 kbps`** (gated by mandatory real-device `32 vs 48 kbps` Tajweed listening test `AC-015`); server-enforced configurable limits of **max 15 min / max 10 MB**. |
| **DEC-007** | Student may delete local drafts, cancel in-flight uploads, and **withdraw `submitted` recitations only while unreviewed** (blocked once `in_review`/`evaluated`); **one-tap retake** after `يُعاد` linked via `parent_submission_id`, `attempt_number`, and inherited `assignment_id`. |
| **DEC-008** | Reuse existing **4-criteria (`0.0–10.0`)** scale (optional) + mandatory **`اجتاز`/`يُعاد`** + optional general notes + **0..N timestamped audio notes** (optional Ayah/category) + draft save/resume; **post-publication teacher edits allowed** (`edit_version`, `edited_at`, `"تم التعديل"` badge, student notification; full snapshot diffs deferred). |
| **DEC-009** | **Idempotent auto-upsert of linked local `Session`** (`online_submission_id`) on evaluation publish/edit; **no progress on `يُعاد`**; on New Memorization `اجتاز`, update `ProgressService` via linked session and show **quick teacher confirmation shortcut** for `MemorizedRanges`/`JuzQuarterProgress` (never silent auto-mark); local JSON `BackupService` covers offline data + link metadata only (flagging existing 5-table/transactional gap as **prerequisite hardening**). |
| **DEC-010** | **Hybrid server-side retention:** purge evaluated cloud audio **14 days post-publication** (text stays forever), protect unevaluated audio up to **60 days** (reminders day 7/14, warning day 45), purge orphans after 24h; **bounded local playback cache** + explicit **"Save copy to device"** with privacy notice; **server quotas** (4/day, 125/mo, 5 pending, 10 MB/file) + **75% warning & 90% upload circuit breaker**. |
| **DEC-011** | **3-layer zero-budget notifications in MVP:** persistent in-app feed + Supabase Realtime + **FCM background push (Firebase Spark `$0`)** via Supabase Edge Functions (metadata-only payloads; graceful degradation if push fails). |
| **DEC-012** | **Age/guardian consent acknowledgement** + explicit **parent-operated Student Mode** via parent's Google account + Arabic recording/retention notice + strict cloud data minimization (no local phone/address/parent-phone PII in cloud); self-service **"حذف حسابي السحابي"** deleting cloud audio/links/profile/auth while strictly preserving on-device local offline SQLite teacher data. |

---

## 6. Deferred & Out-of-Scope Boundaries

- **Deferred Post-MVP:** Multi-teacher per student (`DEC-003`), Email/Password or Apple OAuth, full snapshot evaluation version history (`DEC-008`), iOS/Web/Desktop online release (`BC-005`), Cloudflare R2 / Supabase Pro scaling upgrade (requires explicit owner billing approval), recurring/group-broadcast assignments.
- **Out of Scope:** Live audio/video calls, AI Tajweed/ASR correction, payments/subscriptions, public teacher marketplace, separate parent app, admin web portal, separate student/teacher Flutter codebases.

---

## 7. Candidate Architecture Recommendations & Feasibility Highlights

> Inputs for technical planning (not yet locked technical specifications).

- **Primary Candidate Stack:** Flutter + Riverpod + Drift/SQLite + **Supabase Free** (PostgreSQL + RLS + Supabase Auth w/ Google OAuth + Private Supabase Storage w/ ≤15m signed URLs + Realtime + Edge Functions + `pg_cron`) + **Firebase Cloud Messaging (Spark `$0`)** + **GitHub Releases** (APK distribution) + optional **GitHub Actions** (weekly logical DB backup & retention fallback trigger).
- **Candidate Flutter Packages:** `supabase_flutter`, `google_sign_in`, `record` (`AudioEncoder.aacLc`, `.m4a`, `numChannels: 1`), `just_audio`, `firebase_core`, `firebase_messaging`.
- **Capacity Ceiling (Verified `2026-12-09`):**
  - Pilot (15 students @ 48 kbps, 14d post-eval retention): **144 MB** storage (14.4% of 1 GB; **6.9× headroom**) and **368–570 MB/mo** egress (7.4–11.4% of 5 GB).
  - First ceiling: Storage hits **75% warning** at **~78 students** and **90% upload circuit breaker** at **~93 students** (or **~140 students** if `32 kbps` passes `AC-015`).
  - Beyond ~90–140 active students: Supabase Pro (`$25/mo`, with explicit owner approval) scales cleanly to 500+ students.

---

## 8. Required Inputs & Technical Design Decisions for Next Phase (Prompt 02)

The technical planning agent MUST design and specify the following in the Master Implementation Plan:

1. **Prerequisite Hardening:** Fix `BackupService`'s existing 5-table omission (`Groups`, `GroupMembers`, `GroupScheduleSlots`, `ScheduleExceptions`, `JuzQuarterProgress`) and wrap `restore()` in a SQLite transaction (`FR-055`, `AC-026`).
2. **Cloud Database Schema & RLS Design:** PostgreSQL schema for `profiles` (dual capabilities + guardian consent), `invite_codes`, `teacher_student_links` (partial unique index on `student_id WHERE status='active'`, `CHECK (teacher_id <> student_id)`), `recitation_assignments`, `recitation_submissions` (`client_submission_id` unique, `parent_submission_id`, `attempt_number`, canonical multi-surah segments), `recitation_evaluations` (`edit_version`, `edited_at`), `evaluation_timestamp_notes`, `notifications`, `device_tokens`, `quota_config` / storage usage tracking — plus full RLS policies & automated denial test suite (`AC-027`).
3. **Local Drift Migration (`v11+`):** Strategy for local-to-cloud student/session link columns, local offline recitation drafts table, verified 604-page & 240-quarter Madinah Mushaf tables (`AC-009`), and **multi-surah `SessionMemorizations`** handling (`OQ-001`) while maintaining `SchemaVerifier` migration tests and v1–v10 backup compatibility.
4. **Audio Pipeline & Listening Gate (`AC-015`):** Recording lifecycle/interruption handling (`record`), bounded LRU playback cache (`just_audio`), upload verification/resumability (`OQ-004`), and executing the physical-device 32 vs. 48 kbps Tajweed listening test (`OQ-003`).
5. **Serverless Jobs & Ops (`OQ-002`):** Edge Functions for upload validation/signed URLs, FCM HTTP v1 push dispatch, self-service account deletion, and scheduled daily retention/orphan/reminder purge (`pg_cron` with `cron.job_run_details` pruning + GitHub Actions fallback & weekly logical DB backup).
6. **Navigation & Dual-Role UX:** Extending `AppRouter` and `AppShell` cleanly for Offline Teacher, Online Teacher Mode, Online Student Mode, and Dual-Role Switcher strictly following `docs/DESIGN_SPEC.md`.
7. **Golden Test Baseline (`OQ-005`):** Reconcile the 8 pre-existing golden pixel-diff failures in `test/widgets/shared_widgets_golden_test.dart` before adding new golden tests.

---

## 9. Known Implementation Risks (Top Watchlist)

Full register (`RISK-001`–`RISK-012`) is in `BUSINESS_REQUIREMENTS_DOCUMENT.md` §23. Highest-priority risks for technical planning:
- **`RISK-001` / `RISK-002` / `RISK-003`:** Supabase Free 1 GB storage cap, 7-day inactivity pause, and absence of native daily backups.
- **`RISK-004`:** Android hardware AAC encoder quality/compatibility variance across budget devices (mitigated by `AC-015`).
- **`RISK-005`:** Dual-role account RLS/state isolation bugs (`DEC-002`).
- **`RISK-006` / `RISK-007`:** Accuracy of 604-page/240-quarter Hafs datasets and multi-surah integration with `SessionMemorizations.session_id UNIQUE`.
- **`RISK-012`:** Expanded MVP scope (604-page/240-quarter tables + Teacher Assignments + Dual-Role + FCM) — requires disciplined vertical milestone staging during technical planning.
