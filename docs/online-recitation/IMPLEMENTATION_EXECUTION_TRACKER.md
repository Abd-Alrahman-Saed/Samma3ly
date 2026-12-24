# Samma3ly — Online Recitation Platform
# Implementation Execution Tracker

- **Document ID:** IET-001
- **Plan Version:** `1.0.0-approved` (`FROZEN`)
- **Approved BRD Version:** `1.0.0-approved` (`FROZEN`)
- **Approved Architecture Version:** Gate C Frozen + `v1.0.1` Review Errata (`2026-12-09`)
- **Current Stage:** Phase 7 — `T-032` `IN_PROGRESS` (Hosted Prod + Signed Release APK + Real-Device Google Sign-In Verified)
- **Next Eligible Task:** Close `T-032` (confirm restore drill & operator promotion) → `T-033` Hosted Two-Device E2E Acceptance Suite (`E2E-01`–`E2E-14`)

> **Cross-Session Rule:** Every coding agent MUST update this tracker when starting a task (`IN_PROGRESS`), encountering a blocker (`BLOCKED` with reason & unblock condition), or completing a task (`DONE` with objective verification evidence & commit SHA). Never mark a blocked or unverified task `DONE`.

---

## 1. Approval Gates Status

| Gate | Scope | Status | Date | Verbatim Owner Evidence |
| :--- | :--- | :---: | :---: | :--- |
| **Gate A** | Discovery, Current State, Feasibility & `DEC-001`–`DEC-012` | `APPROVED` | `2026-12-09` | *"I hereby approve Gate A (Discovery and Requirements Elicitation)..."* |
| **Gate B** | BRD `v1.0.0-approved` Freeze | `APPROVED & FROZEN` | `2026-12-09` | *"approve Gate B and authorize freezing BRD"* |
| **Gate C** | Target Architecture, Tech Spec, DB, Security, Migration & ADRs | `APPROVED & FROZEN` | `2026-12-09` | *"approve Gate C"* |
| **Gate D** | Master Implementation Plan (`MIP-001` v1.0.0-approved), Tasks, Tests, Ops & Handoff | `APPROVED & FROZEN` | `2026-12-09` | *"approve Gate D"* |
| **Gate E** | Final Implementation Acceptance (Hosted Prod + `E2E-01`–`E2E-14` + Signed APK) | `NOT_STARTED` | — | *Future implementation assignment* |

---

## 2. Manual Owner Actions Tracker (`MAN-001`–`MAN-013`)

| Action ID | Summary | Classification | Earliest Needed | Status | Completed Date & Evidence |
| :--- | :--- | :--- | :---: | :---: | :--- |
| `MAN-001` | Local Docker Desktop, Supabase CLI & Deno | `OWNER_REQUIRED` / `AGENT_EXECUTABLE` | Phase 1 (`T-006`) | `COMPLETED` | 2026-12-13 Docker 29.9.3, Supabase CLI 2.122.1 (TOML), Deno 2.9.9 |
| `MAN-002` | ≥2 Physical Android Devices available | `OWNER_REQUIRED` | Phase 4 (`T-019`) | `PENDING` | — |
| `MAN-003` | Real-Device Tajweed Listening Sign-Off (`AC-015`, 32 vs 48 kbps) | `OWNER_REQUIRED` | Phase 4 (`T-019`) | `PENDING` | — |
| `MAN-004` | Supabase Org & Free-Plan Project (`$0`, no card) | `OWNER_REQUIRED` | Phase 7 (`T-032`) | `COMPLETED` | 2026-12-14 Linked hosted Supabase project (`supabase/.temp/project-ref` verified). |
| `MAN-005` | Google Cloud Console OAuth Consent + Web/Android Clients | `OWNER_REQUIRED`, `EXTERNAL_APPROVAL_REQUIRED` | Phase 3/7 (`T-032`) | `COMPLETED` | 2026-12-15 Verified via real-device signed Release APK Google Sign-In PASS. |
| `MAN-006` | Enable Google Provider in Supabase Auth | `OWNER_REQUIRED`, `CREDENTIAL_REQUIRED` | Phase 3/7 (`T-032`) | `COMPLETED` | 2026-12-15 `auth.external.google.enabled=true` confirmed; real-device Google Sign-In PASS. |
| `MAN-007` | Firebase Spark Project (`$0`) + Android App (`google-services.json`) | `OWNER_REQUIRED` | Phase 6 (`T-030`) | `COMPLETED` | 2026-12-15 Untracked `android/app/google-services.json` present (gitignored) and compiled into Release APK. |
| `MAN-008` | Firebase Admin Service Account → Supabase Secret | `OWNER_REQUIRED`, `CREDENTIAL_REQUIRED` | Phase 7 (`T-032`) | `COMPLETED` | 2026-12-15 `FIREBASE_SERVICE_ACCOUNT_JSON` verified present in hosted Supabase secrets. |
| `MAN-009` | `CRON_SHARED_SECRET`, `INTERNAL_DISPATCH_SECRET` & Vault `project_url` | `OWNER_REQUIRED`, `CREDENTIAL_REQUIRED` | Phase 7 (`T-032`) | `COMPLETED` | 2026-12-15 `CRON_SHARED_SECRET` & `INTERNAL_DISPATCH_SECRET` verified in hosted Supabase secrets; Ops Maintenance workflow PASS. |
| `MAN-010` | GitHub Actions Encrypted Secrets (Ops + Weekly Backup) | `OWNER_REQUIRED`, `CREDENTIAL_REQUIRED` | Phase 7 (`T-032`) | `COMPLETED` | 2026-12-14 All 5 GH secrets set; `Ops Maintenance` workflow PASS on `schedule` (`49377649791`) & `workflow_dispatch` (`49372280193`). |
| `MAN-011` | Approve Final Arabic Privacy, Guardian & Retention Copy | `OWNER_REQUIRED` | Phase 3/4 (`T-015`) | `PENDING` | — |
| `MAN-012` | Verify Untracked `android/key.properties` & Release Keystore | `OWNER_REQUIRED`, `CREDENTIAL_REQUIRED` | Phase 7 (`T-034`) | `COMPLETED` | 2026-12-15 Untracked `android/key.properties` & `samma3ly-release.jks` verified (gitignored); signed Release APK built & audited (`0 violations`). |
| `MAN-013` | Two-Device Hosted UAT (`E2E-01`–`E2E-14`) & GitHub Release Publish | `OWNER_REQUIRED` | Phase 7 (Gate E) | `PENDING` | — |

---

## 3. Master Task Execution Board (`T-001`–`T-034`)

Allowed Statuses: `PENDING`, `IN_PROGRESS`, `BLOCKED`, `IN_REVIEW`, `DONE`.

| Task ID | Phase | Task Title | Dependencies | Manual Prereqs | Status | Commit SHA | Verification Evidence |
| :--- | :---: | :--- | :--- | :--- | :---: | :---: | :--- |
| `T-001` | 0 | Reconcile Pre-Existing Golden Test Baseline & CI Hygiene | — | — | DONE | a21c8a7 | Windows Flutter 3.44.6, exact comparison, 197/197, clean analysis. Hosted CI pending. |
| `T-002` | 0 | Prerequisite `BackupService` 5-Table & Transactional Hardening | `T-001` | — | DONE | 204717c, 8ee841d | 6/6 in-memory backup cases, 203/203 full suite, clean analysis. |
| `T-003` | 0 | Core Online Config, Extended `AppError`, SVG Icons & Dependencies | `T-001` | — | DONE | 8213063, b6724d6 | Scoped generation, 26/26 focused, 206/206 full, clean analysis. Debug APK passed. |
| `T-004` | 0 | Canonical 604-Page & 240-Quarter Madinah Hafs Datasets | `T-001` | — | DONE | fdb82e5, d5207a9 | Tanzil and AlQuran Cloud agreed on 604 pages and 240 quarters. 6/6 reference tests. SQL output verified against both digests. |
| **`CP-0`** | **0** | **Phase 0 Integration & Independent Review Checkpoint** | `T-001`–`T-004` | — | DONE | 91c2bbe | Local integration passed (208/208). Owner waived independent review for CP-0 only on 2026-12-12. Hosted CI unverified. |
| `T-005` | 1 | Local Drift `v11` Migration & `SchemaVerifier` (`v1..v11`) | `T-002`,`T-003`,`T-004` | — | DONE | 2649e56, 233aada, 14eea04, 7e979c4 | Drift v11, migrations 25/25, owner isolation and references 3/3, session regressions 39/39, full suite 231/231, clean analysis, debug APK PASS. |
| `T-006` | 1 | Supabase CLI Setup & Core SQL Migrations `0001`–`0004` | `T-004` | `MAN-001` | DONE | 2b217c4 | Local start and reset PASS. 18 tables, 114 surahs, 604 pages and 240 quarters matched, profile and bucket checks passed. |
| `T-007` | 1 | Cloud RLS Policies, Storage Policies & Anti-Escalation (`0005`) | `T-006` | — | DONE | c22463b, cf4e2bc | 18/18 forced RLS, anon 0 privileges, notifications only, signed-only Storage writes. |
| `T-008` | 1 | Cloud Atomic `SECURITY DEFINER` RPCs (`0006` — 11 RPCs) | `T-007` | — | DONE | 7ea0cca, cf4e2bc, e0ffc10 | 11 authenticated RPCs and 4 service-only helpers verified with fixed search paths. Behavioral coverage in T-009 and T-010. |
| `T-009` | 1 | Automated `pgTAP` RLS, Storage & RPC Security Denial Suite | `T-008` | — | DONE | cf4e2bc, e0ffc10 | Local pgTAP 216/216 and two concurrent database tests PASS. |
| `T-010` | 1 | Edge Fns: `initiate-upload`, `finalize-submission`, `get-audio-url` | `T-008` | `MAN-001` | DONE | bf6cedb, e0ffc10 | Local Deno 2/2 and 9 steps PASS. Direct PUT, signed TUS, replay denial, storage deletion, recovery, quotas, TTL and participant access. See Amendment 001. |
| **`CP-1`** | **1** | **Phase 1 Schema & Security Review Checkpoint (`AC-027`)** | `T-005`–`T-010` | — | DONE | e0ffc10 | INDEPENDENT AI REVIEW PASS. Migration 25/25, Flutter 233/233, pgTAP 216/216, concurrency 2/2, Deno 2/2 with 9 steps. |
| `T-011` | 2 | Edge Fn `lifecycle-action` (Withdraw, Terminate, Account Delete) | `T-010` | — | DONE | d52734e | Local pgTAP (`lifecycle_security_test.sql` 7/7) & Deno `lifecycle_action_test.ts` (7/7 steps: withdraw, interrupt-resume, concurrency, terminate, student/teacher account delete + physical blob deletion) PASS. |
| `T-012` | 2 | Edge Fn `dispatch-push` (FCM HTTP v1 Metadata-Only) | `T-010` | — | DONE | 03cb9d5 | Local pgTAP (`dispatch_security_test.sql` 5/5) & Deno `dispatch_push_test.ts` (2/2: 12 event types, RS256 JWT, zero PII/URLs, conditional dead-token pruning, outage degradation) PASS. |
| `T-013` | 2 | Edge Fn `retention-sweep`, `0007_pg_cron` & GH Actions Ops | `T-011`,`T-012` | — | DONE | ba8bc50, a9de845 | Local reset `0001`–`0010` PASS, pgTAP (`retention_security_test.sql` 10/10, total 238/238) PASS, Deno `retention_sweep_test.ts` (5/5 steps: auth, 14d/60d expiry, day 7/14/45 reminders + batching, orphans, 75% warning, partial failure retry) PASS, `ops-maintenance.yml` aligned with `DOG-001`/`MAN-010`. |
| **`CP-2`** | **2** | **Phase 2 Backend Lifecycle & Ops Review Checkpoint** | `T-011`–`T-013` | — | DONE | a9de845 | INDEPENDENT AI REVIEW round 2 PASS (0 BLOCKER, 0 MAJOR). Reset `0001`–`0010` + parity PASS, pgTAP 238/238 PASS, Deno fmt/lint/check + 4 test suites PASS, `flutter analyze --no-pub` 0 issues. Hosted services/CI not verified. |
| `T-014` | 3 | Pure-Dart Online Domain Entities, Repo Contracts & `QuranPortionResolver` | `T-005` | — | DONE | c2cef8e | 10 Freezed entities, 10 repo/gateway interfaces, `QuranPortionResolver` (4 modes + quarter intersections) & `AudioRetentionFormatter`. 9/9 unit tests PASS incl. `NFR-023` zero external SDK imports. |
| `T-015` | 3 | Fail-Safe Bootstrap, Google Sign-In v7, Guardian Consent & Delete UI | `T-011`,`T-014` | `MAN-011` | DONE | 95fd74c, 51949fa | Fail-safe `SupabaseClientFactory`, `GoogleOAuthAdapter` v7, `SupabaseCloudAuthRepo`, `OnlineOnboardingScreen` (`DEC-012` minor/guardian consent), `CloudAccountSettingsSection` (`AC-029` local DB preservation). Automated tests PASS. Final Arabic copy sign-off (`MAN-011`) & real-device OAuth pending owner. |
| `T-016` | 3 | Dual-Role Mode Switcher, Isolated `StudentShell` & `AppRouter` | `T-015` | — | DONE | 95fd74c, 51949fa | 4-tab RTL `StudentShell` (>=44px targets), `ModeSwitcherBar`, `AppModeNotifier` role-epoch invalidation, guarded `/student/*` & `/online/teacher/*` routes. `student_shell_test` & `app_shell_test` PASS. |
| `T-017` | 3 | Invite Code, Approval, 1-to-1 Local Linking & Soft Termination | `T-008`,`T-011`,`T-016` | — | DONE | 1d5232c, 51949fa | `SupabaseRelationshipRepo`, `RelationshipApprovalService` (strict 1-to-1 linking, returning student lock, post-RPC insert, zero PII upload), `TeacherOnlineStudentsScreen` & `StudentConnectionCard`. Automated tests PASS. |
| `T-018` | 3 | Shared 4-Mode Quran Portion Picker & Teacher-Assigned Tasks | `T-014`,`T-017` | — | DONE | 1d5232c, 51949fa | `QuranPortionPicker` (all 4 modes + Page 604 multi-surah preview), `SupabaseAssignmentRepo`, `TeacherAssignmentsScreen` & `StudentAssignmentsScreen` one-tap launch. Automated tests PASS. |
| **`CP-3`** | **3** | **Phase 3 Auth, Dual-Role & Assignments Review Checkpoint** | `T-014`–`T-018` | — | DONE | 51949fa | INDEPENDENT AI REVIEW round 2 PASS (0 BLOCKER, 0 MAJOR, 0 MINOR). `flutter analyze --no-pub` 0 issues, full suite 253/253 PASS. `MAN-011` copy sign-off & real-device Google OAuth pending owner. |
| `T-019` | 4 | Android Permissions, `record` Gateway & Physical Tajweed Gate (`AC-015`) | `T-003`,`T-014` | `MAN-002`,`MAN-003` | DONE | 6dbf737, 14064fa | Android permissions, `StatFs` MethodChannel, `DeviceStorageChecker`, `RecordAudioRecorderGateway` (interruption stream + 15m auto-stop finalize + <2s/>10MB validation). 5/5 unit tests PASS. Physical `AC-015` listening gate (`MAN-002`/`MAN-003`) NOT VERIFIED — pending physical devices. |
| `T-020` | 4 | `just_audio` Gateway, 150 MB LRU Cache & "Save Copy to Device" | `T-005`,`T-010`,`T-014` | — | DONE | 6dbf737 | `JustAudioPlayerGateway`, `LruAudioCacheRepositoryImpl` (150 MB LRU, active-file protection, owner isolation, 0-egress hit) & `saveAudioCopyToDevice`. 3/3 unit tests PASS. |
| `T-021` | 4 | Student Offline Recording Drafts, Preview & Recorder Screen | `T-005`,`T-018`,`T-019`,`T-020` | `MAN-011` | DONE | 5deaf45, 14064fa | `LocalRecitationDraftRepo`, `StudentRecorderScreen` (privacy gate, lifecycle observer, auto-stop preview, stable draft ID, settings deep-link). Automated tests PASS. `MAN-011` copy sign-off pending owner. |
| `T-022` | 4 | `ResumableAudioUploader` (Direct + TUS) & Upload Orchestrator | `T-010`,`T-020`,`T-021` | — | DONE | 5deaf45, 14064fa | `ResumableAudioUploader` (Direct PUT `x-upsert: false` + 6 MiB TUS + `HEAD` resume per Amendment 001), `SupabaseSubmissionRepo`, `SubmissionUploadOrchestrator` (`object_present`, `INTENT_CONFLICT` quarantine cleanup, cache promotion). 9/9 unit tests PASS. |
| `T-023` | 4 | Student Summary, Paginated History, Withdrawal & Linked Retake | `T-011`,`T-022` | — | DONE | 5deaf45, 14064fa | `SubmissionSummaryScreen` & `StudentSubmissionsScreen` (offline drafts + Arabic banner, 20/page pagination, draft delete, withdraw 409 handling, retake strictly gated on `يُعاد`). Widget tests PASS. |
| **`CP-4`** | **4** | **Phase 4 Audio (`AC-015`) & Submission Review Checkpoint** | `T-019`–`T-023` | — | DONE | 14064fa | INDEPENDENT AI REVIEW round 2 PASS (0 BLOCKER, 0 MAJOR). `flutter analyze --no-pub` 0 issues, full Flutter suite 272/272 PASS. Physical `AC-015` Tajweed gate (`MAN-002`/`MAN-003`) remains pending physical Android devices. |
| `T-024` | 5 | Asynchronous Paginated Teacher Recitation Inbox & Filters | `T-017`,`T-022` | — | DONE | 406c1a5 | `TeacherInboxScreen` (status/type filters, 20/page pagination, expiry countdown, automatic `startSubmissionReview` on open). Offline Dashboard untouched. |
| `T-025` | 5 | Teacher Audio Review, Timestamp Notes, Drafts & Publish/Edit UI | `T-008`,`T-020`,`T-024` | — | DONE | 406c1a5, 914f4c6 | `SupabaseEvaluationRepo` & `TeacherEvaluationScreen` (cached playback `0.75×`–`1.5×`, ±5s, clamped timestamp notes, 1-decimal 4-criteria scores + `GradeUtils`, mandatory outcome, draft/publish/edit with `VERSION_CONFLICT`, quarter confirmation sheet). |
| `T-026` | 5 | Student Published Evaluation Review, Tap-to-Seek & Post-Expiry View | `T-020`,`T-023`,`T-025` | — | DONE | 406c1a5, 914f4c6 | `StudentEvaluationDetailScreen` (draft hidden, `"تم التعديل"`, tap-to-seek disabled cleanly on expired audio, permanent text view, Save copy privacy dialog, retake CTA on `يُعاد`). Widget tests PASS. |
| `T-027` | 5 | `OnlineSessionSyncService`, `ProgressService` `يُعاد` Guard & Shortcut | `T-005`,`T-014`,`T-025` | — | DONE | 406c1a5, 914f4c6 | `OnlineSessionSyncService` (idempotent 1-to-1 upsert, multi-surah memorization & revision, zero silent `JuzQuarterProgress` mutation, explicit confirmation sheet) + `ProgressService` `يُعاد` exclusion guard (`RULE-017`). 4/4 sync tests PASS. |
| `T-028` | 5 | Reports/Dashboard Online Badges & `v11` `BackupService` Boundary | `T-002`,`T-005`,`T-027` | — | DONE | 406c1a5, 914f4c6 | `Session.source`/`onlineSubmissionId` wired to `SessionCard` `أونلاين` pill in Dashboard/Sessions/Reports; `BackupService` round-trips v11 link metadata & excludes drafts/cache/tokens. All golden & backup tests PASS. |
| **`CP-5`** | **5** | **Phase 5 Evaluation & Local Integration Review Checkpoint** | `T-024`–`T-028` | — | DONE | 914f4c6 | INDEPENDENT AI REVIEW round 2 PASS (0 BLOCKER, 0 MAJOR). `flutter analyze --no-pub` 0 issues, full Flutter suite 278/278 PASS. |
| `T-029` | 6 | Persistent In-App Notification Feed, Unread Badges & Realtime | `T-007`,`T-016`,`T-024`,`T-026` | — | DONE | cfaf5df, f833124 | `SupabaseNotificationRepo`, foreground-only `SupabaseRealtimeManager` (pause/resume + sign-out teardown + silent degradation), `NotificationDeepLink` (all 12 event types), `NotificationsScreen` (20/page, mark read / mark-all-read with rollback), `UnreadNotificationBadge`, and Realtime provider invalidation (`teacherInboxRefreshTickProvider`, `studentSubmissionsRefreshTickProvider`, assignments & relationships). Unit & widget tests PASS. |
| `T-030` | 6 | Firebase Android FCM Integration, Token Lifecycle & Deep-Links | `T-012`,`T-015`,`T-029` | `MAN-007` | DONE | cfaf5df, f833124 | Conditional Android Gradle Google Services (`google-services.json` guard), `NotificationService` channel `samma3ly_online_push` (IDs `900000000+`), `FcmPushAdapter` (token register/refresh/revoke via `onBeforeSignOut`, foreground display, cold-start hydration-safe deep-link routing, silent degradation). Debug APK builds cleanly without `google-services.json`. Live FCM delivery pending `MAN-007`. |
| `T-031` | 6 | Operator Health View, Outage UX & Static Secret/APK Audit | `T-008`,`T-013`,`T-029` | — | DONE | cfaf5df, f833124 | `OperatorHealthScreen` (4-layer `isOperator` gate, decimal MB/% of 1 GB, circuit breaker state, pending count, `lastSweepAt`, zero PII), `OnlineStatusBanner` (StudentShell, TeacherInbox, Notifications, OperatorHealth), and `tool/security_static_audit.ps1` (repo + binary APK DEX/`libapp.so`/`kernel_blob.bin` scan: PASS, 0 violations). |
| **`CP-6`** | **6** | **Phase 6 Notifications & Security Audit Checkpoint** | `T-029`–`T-031` | — | DONE | f833124 | INDEPENDENT AI REVIEW round 2 PASS (0 BLOCKER, 0 MAJOR, 0 MINOR). `flutter analyze --no-pub` 0 issues, full Flutter suite 290/290 PASS, `flutter build apk --debug --no-pub` PASS (without `google-services.json`), `security_static_audit.ps1` PASS (0 violations on repo + debug APK). |
| `T-032` | 7 | Hosted Supabase Prod Provisioning, Secrets, Cron & Backup Drill | `T-009`,`T-013`,`T-030`,`T-031` | `MAN-004`–`MAN-010` | `IN_PROGRESS` | `e5d27b4`, `8eb635e` | Hosted Supabase linked; all 6 Edge Functions ACTIVE (v3); `FIREBASE_SERVICE_ACCOUNT_JSON`, `CRON_SHARED_SECRET`, `INTERNAL_DISPATCH_SECRET` & all 5 GH Actions secrets configured; `Ops Maintenance` workflow PASS on `schedule` & `workflow_dispatch`; real-device signed Release APK Google Sign-In PASS. Remaining before `DONE`: confirm backup restore drill & operator promotion (`is_operator = true`). |
| `T-033` | 7 | Hosted Two-Device E2E Acceptance Suite (`E2E-01`–`E2E-14`) | `T-032` | `MAN-002`,`MAN-013` | `PENDING` | — | Ready to execute once `T-032` closes + Release APK rebuilt with canonical Arabic surah names fix; requires two physical Android devices (`MAN-002`/`MAN-003` `AC-015` + `E2E-01`–`E2E-14`). |
| `T-034` | 7 | Signed Release APK Build, Secret Audit & Gate E Handover | `T-033` | `MAN-012`,`MAN-013` | `PENDING` | — | `MAN-012` keystore & initial signed Release APK (`73.94 MB`) + `security_static_audit.ps1` (`0 violations`) PASS. Final Release APK + Gate E handover (`MAN-013`) pending `T-033` & `MAN-011`. |

---

## 4. Gate E Mandatory End-to-End Evidence Checklist (`E2E-01`–`E2E-14`)

*(Populated only during `T-033` against real hosted backend & two physical Android devices — NEVER mocked.)*

| E2E ID | Scenario | Device(s) | Status | Date | Objective Evidence Link / Notes |
| :--- | :--- | :--- | :---: | :---: | :--- |
| `E2E-01` | Student Submission | Device B | `NOT_RUN` | — | — |
| `E2E-02` | Teacher Asynchronous Reception | Device A | `NOT_RUN` | — | — |
| `E2E-03` | Teacher Evaluation & Cached Playback | Device A | `NOT_RUN` | — | — |
| `E2E-04` | Evaluation Publication & Local Sync | Device A & B | `NOT_RUN` | — | — |
| `E2E-05` | Timestamp Navigation (±0.5s) | Device B | `NOT_RUN` | — | — |
| `E2E-06` | Interrupted Upload & Idempotent Recovery | Device B & A | `NOT_RUN` | — | — |
| `E2E-07` | Unauthorized Student Access (Negative) | Hosted API | `NOT_RUN` | — | — |
| `E2E-08` | Teacher Isolation & Self-Link Ban (Negative) | Hosted API + Device A | `NOT_RUN` | — | — |
| `E2E-09` | Offline Regression (Airplane Mode) | Device A | `NOT_RUN` | — | — |
| `E2E-10` | In-Place Upgrade (`1.0.0+2` → `2.0.0+3`) | Device A | `NOT_RUN` | — | — |
| `E2E-11` | Quota Exhaustion & 90% Circuit Breaker (`$0`) | Hosted + Device B | `NOT_RUN` | — | — |
| `E2E-12` | Retention Enforcement & Post-Expiry Text | Hosted Cron + A & B | `NOT_RUN` | — | — |
| `E2E-13` | Notification Failure Resilience | Device A & B (Push Off) | `NOT_RUN` | — | — |
| `E2E-14` | Full Cross-Device Lifecycle (Assign/Retake/End/Delete) | Device A & B | `NOT_RUN` | — | — |

---

## 5. Append-Only Session Execution Log

| Date | Agent / Actor | Branch | Task(s) Touched | Outcome | Notes & Next Eligible Task |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `2026-12-09` | Principal Architect Agent | `docs-online-recitation-brd` | Prompt 02 (Entry Gate, Gate C Frozen, Independent Review 18/18 Resolved, Gate D Frozen) | `READY_FOR_IMPLEMENTATION` | Owner approved Gate C (*"approve Gate C"*) and Gate D (*"approve Gate D"*). Planning assignment complete. Next eligible implementation task: `T-001`. |
| 2026-12-12 | Codex | feat/online-recitation-phase-0 | T-001 through T-004 | IN_REVIEW | Exact local Windows baselines. Legacy backups recover omitted group IDs with placeholder names. No schema change. Review CP-0 before Phase 1. Hosted CI pending. |
| 2026-12-12 | Codex | feat/online-recitation-phase-0 | CP-0 | DONE | Owner directed local finalization of 91c2bbe without independent review. T-005 is eligible. No merge or publication. |
| 2026-12-13 | Codex | feat/online-recitation-phase-1 | T-005 | IN_REVIEW | Local Windows verification at 14eea04. Owner confirmed ADR-004, nullable onlineSubmissionId and non-null source defaulting to local. Schema generation, direct v1–v10 upgrades to v11, rollback, isolation, ordered backup and offline tests passed. Debug APK built with existing record_android Kotlin warning. Hosted CI, iOS and real-device upgrade unverified. Human review pending. |
| 2026-12-13 | Codex | feat/online-recitation-phase-1 | T-005 | DONE | Owner approved Gate C at 7e979c4 and local finalization. No publication. T-006 requires MAN-001. Docker daemon reachable, Supabase CLI and Deno not found on PATH. |
| 2026-12-13 | Codex | feat/online-recitation-phase-1 | T-006 | IN_PROGRESS | MAN-001 version checks PASS at c875b45. Local Docker only. |
| 2026-12-13 | Codex | feat/online-recitation-phase-1 | T-006 | DONE | 2b217c4 Local start and reset PASS. 18 tables, 114 surahs, 604 pages and 240 quarters matched, profile and bucket checks passed. |
| 2026-12-13 | Codex | feat/online-recitation-phase-1 | T-007 | IN_PROGRESS | — Apply and verify forced RLS and Storage policies. |
| 2026-12-13 | Codex | feat/online-recitation-phase-1 | CP-1 | IN_PROGRESS | 87c2167 Multi-segment editor regression covered. INDEPENDENT AI REVIEW passed on correction. Scoped generation, analysis, migration 25/25, Flutter 233/233 and debug APK PASS. |
| 2026-12-13 | Codex | feat/online-recitation-phase-1 | T-007 | DONE | c22463b Reset PASS, 18/18 forced RLS, anon 0 privileges, notifications only, 3 Storage policies. Denial suite follows in T-009. |
| 2026-12-13 | Codex | feat/online-recitation-phase-1 | T-008 | IN_PROGRESS | — Implement and verify atomic RPCs and notification dispatch. |
| 2026-12-13 | Codex | feat/online-recitation-phase-1 | T-008 | DONE | 7ea0cca Local reset PASS, 11 authenticated RPCs and 3 service-only helpers verified with fixed search paths. Behavioral coverage in T-009 and T-010. |
| 2026-12-13 | Codex | feat/online-recitation-phase-1 | T-009 | IN_PROGRESS | — Verify role and lifecycle denials with pgTAP. |
| 2026-12-13 | Codex | feat/online-recitation-phase-1 | T-010 | IN_PROGRESS | — Exercise upload and playback alongside T-009. |
| 2026-12-13 | Codex | feat/online-recitation-phase-1 | T-009 | IN_REVIEW | cf4e2bc, e0ffc10 Local pgTAP 216/216 and two concurrent database tests PASS after reset. |
| 2026-12-13 | Codex | feat/online-recitation-phase-1 | T-010 | IN_REVIEW | bf6cedb, e0ffc10 Local Deno 2/2 and 9 steps PASS including signed TUS, idempotency, recovery, quotas and access. |
| 2026-12-13 | Codex | feat/online-recitation-phase-1 | T-009 | DONE | cf4e2bc, e0ffc10 Local pgTAP 216/216 and two concurrent database tests PASS. |
| 2026-12-13 | Codex | feat/online-recitation-phase-1 | T-010 | DONE | bf6cedb, e0ffc10 Local Deno 2/2 and 9 steps PASS. Direct PUT, signed TUS, replay denial, storage deletion, recovery, quotas, TTL and participant access. See Amendment 001. |
| 2026-12-13 | Codex | feat/online-recitation-phase-1 | CP-1 | DONE | OWNER-DELEGATED AUTONOMOUS DECISION. INDEPENDENT AI REVIEW passed on e0ffc10. Local reset 0001–0006 and row parity PASS, 18 forced RLS tables, 11 user RPCs and 4 service-only helpers. Flutter analysis clean, 25/25 migrations, 233/233 tests, Android debug APK PASS. pgTAP 216/216, concurrency 2/2, Deno 2/2 with 9 steps including 7 MiB signed TUS and HEAD resume. [Amendment 001](AMENDMENT_001_UPLOAD.md) applies to FR-030 and T-022. Hosted CI, hosted services, iOS and physical devices not verified. |
| 2026-12-13 | Codex | feat/online-recitation-phase-2 | T-011 | IN_PROGRESS | — Lifecycle and physical deletion. |
| 2026-12-13 | Codex | feat/online-recitation-phase-2 | T-012 | IN_PROGRESS | — Metadata-only dispatch alongside T-011. |
| 2026-12-13 | Antigravity | feat/online-recitation-phase-2 | T-011, T-012, T-013, CP-2 | DONE | OWNER-DELEGATED AUTONOMOUS DECISION. Committed T-011 (`d52734e`), T-012 (`03cb9d5`), T-013 (`ba8bc50`) and CP-2 review remediation (`a9de845`). INDEPENDENT AI REVIEW round 2 PASS (0 BLOCKER, 0 MAJOR; 1 non-blocking MINOR-1 tracked for upload retry). Local reset `0001`–`0010` + parity PASS, pgTAP 238/238 PASS, Deno fmt/lint/check + all 4 Edge Function suites PASS, `flutter analyze --no-pub` clean. Hosted CI/services/devices not verified. Next eligible task: `T-014` (Phase 3). |
| 2026-12-13 | Antigravity | feat/online-recitation-phase-3 | T-014, T-015, T-016, T-017, T-018, CP-3 | DONE | OWNER-DELEGATED AUTONOMOUS DECISION. Committed T-014 (`c2cef8e`), T-015/T-016 (`95fd74c`), T-017/T-018 (`1d5232c`), and CP-3 review remediation (`51949fa`). INDEPENDENT AI REVIEW round 2 PASS (0 BLOCKER, 0 MAJOR, 0 MINOR). `flutter analyze --no-pub` clean, full Flutter test suite 253/253 PASS. `MAN-011` copy approval & physical-device OAuth pending owner. Next eligible task: `T-019` (Phase 4). |
| 2026-12-13 | Antigravity | feat/online-recitation-phase-4 | T-019, T-020, T-021, T-022, T-023, CP-4 | DONE | OWNER-DELEGATED AUTONOMOUS DECISION. Committed T-019/T-020 (`6dbf737`), T-021..T-023 (`5deaf45`), and CP-4 remediation (`14064fa`). INDEPENDENT AI REVIEW round 2 PASS (0 BLOCKER, 0 MAJOR). `flutter analyze --no-pub` clean, full Flutter suite 272/272 PASS. Physical `AC-015` Tajweed gate (`MAN-002`/`MAN-003`) & `MAN-011` copy sign-off pending owner. Next eligible task: `T-024` (Phase 5). |
| 2026-12-13 | Antigravity | feat/online-recitation-phase-5 | T-024, T-025, T-026, T-027, T-028, CP-5 | DONE | OWNER-DELEGATED AUTONOMOUS DECISION. Committed Phase 5 (`406c1a5`) and CP-5 remediation (`914f4c6`). INDEPENDENT AI REVIEW round 2 PASS (0 BLOCKER, 0 MAJOR). `flutter analyze --no-pub` clean, full Flutter suite 278/278 PASS. Next eligible task: `T-029` (Phase 6). |
| 2026-12-14 | Antigravity | feat/online-recitation-phase-6 | T-029, T-030, T-031, CP-6 | DONE | OWNER-DELEGATED AUTONOMOUS DECISION. Committed Phase 6 (`cfaf5df`) and CP-6 remediation (`f833124`). INDEPENDENT AI REVIEW round 2 PASS (0 BLOCKER, 0 MAJOR, 0 MINOR). `flutter analyze --no-pub` 0 issues, full Flutter suite 290/290 PASS, `flutter build apk --debug --no-pub` PASS (without `google-services.json`), `tool/security_static_audit.ps1` PASS (0 violations on repo + binary APK). Phase 7 (`T-032`–`T-034`) marked `BLOCKED` on external owner prerequisites `MAN-002`–`MAN-013`. |
| 2026-12-15 | Antigravity | fix/ops-maintenance-apikey | T-032, UI Surah Labels Fix | IN_PROGRESS | Prepared untracked `.env.prod` from verified Supabase config; built signed Release APK (`com.samma3ly.app`, `73.94 MB`); `security_static_audit.ps1` PASS (0 violations) & `flutter analyze --no-pub` PASS (0 issues). Owner verified real-device Google Sign-In PASS (`MAN-004`–`MAN-010` & `MAN-012` verified `COMPLETED`; all 6 Edge Functions ACTIVE v3; GH `Ops Maintenance` workflow PASS). Fixed `QuranUtils` / `QuranPortionResolver` / `QuranPortionPicker` canonical Arabic surah names (`سورة التكاثر`, `سورة الناس`, etc.) instead of `سورة <id>`. Remaining: confirm `T-032` restore drill & operator promotion, `MAN-002`/`MAN-003` (`AC-015`), `MAN-011`, `T-033` (`E2E-01`–`E2E-14`), and `T-034` Gate E handover. |
