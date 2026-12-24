# Samma3ly — Online Recitation Platform
# Task Dependency Graph & Execution Sequencing

- **Document ID:** TDG-001
- **Status:** `APPROVED & FROZEN` (Gate D Approved `2026-12-09` — Owner verbatim: *"approve Gate D"*)
- **Date:** 2026-12-09
- **Plan Reference:** `MASTER_IMPLEMENTATION_PLAN.md` (`MIP-001`, `T-001`–`T-034`)
- **Manual Actions Reference:** `MANUAL_SETUP_GUIDE.md` (`MSG-001`, `MAN-001`–`MAN-013`)

---

## 1. Visual Task Dependency Graph

```mermaid
flowchart TD
    %% Phase 0
    T001["T-001\nGolden Baseline\n(0.5d)"]
    T002["T-002\nBackupService\n5-Table & TX (1d)"]
    T003["T-003\nDeps, Config,\nAppError, SVGs (1d)"]
    T004["T-004\n604p & 240q\nHafs Seeds (1.5d)"]

    T001 --> T002
    T001 --> T003
    T001 --> T004

    %% Phase 1
    MAN1(["MAN-001\nDocker+SupaCLI+Deno"])
    T005["T-005\nDrift v11 Migration\n& SchemaVerifier (2d)"]
    T006["T-006\nCloud SQL 0001-0004\n18 Tables (1d)"]
    T007["T-007\nCloud RLS & Storage\nPolicies 0005 (1d)"]
    T008["T-008\n11 Postgres RPCs\n0006 (1.5d)"]
    T009["T-009\npgTAP RLS Security\nSuite AC-027 (1d)"]
    T010["T-010\nEdge Fns: Upload\n& Audio URL (1.5d)"]

    T002 --> T005
    T003 --> T005
    T004 --> T005
    T004 --> T006
    MAN1 -.-> T006
    T006 --> T007 --> T008
    T008 --> T009
    T008 --> T010

    %% Phase 2
    T011["T-011\nEdge Fn:\nlifecycle-action (1d)"]
    T012["T-012\nEdge Fn:\ndispatch-push (1d)"]
    T013["T-013\nretention-sweep +\npg_cron + GHA (1.5d)"]

    T010 --> T011
    T010 --> T012
    T011 --> T013
    T012 --> T013

    %% Phase 3
    MAN11(["MAN-011\nArabic Privacy Copy"])
    T014["T-014\nOnline Domain &\nPortionResolver (1.5d)"]
    T015["T-015\nBootstrap, Google v7,\nConsent & Delete (1.5d)"]
    T016["T-016\nStudentShell, Router\n& Mode Switcher (1d)"]
    T017["T-017\nInvite, Approve,\n1:1 Link, End (1.5d)"]
    T018["T-018\n4-Mode Picker &\nAssignments (1.5d)"]

    T005 --> T014
    T011 --> T015
    T014 --> T015
    MAN11 -.-> T015
    T015 --> T016
    T008 --> T017
    T011 --> T017
    T016 --> T017
    T014 --> T018
    T017 --> T018

    %% Phase 4
    MAN23(["MAN-002/003\n2 Devices + AC-015"])
    T019["T-019\nrecord Gateway +\nAC-015 Gate (1.5d)"]
    T020["T-020\njust_audio + 150MB\nLRU Cache (1.5d)"]
    T021["T-021\nStudent Recorder\n& Offline Drafts (1.5d)"]
    T022["T-022\nDirect/TUS Upload\nOrchestrator (1.5d)"]
    T023["T-023\nSummary, History,\nWithdraw, Retake (1.5d)"]

    T003 --> T019
    T014 --> T019
    MAN23 -.-> T019
    T005 --> T020
    T010 --> T020
    T014 --> T020
    T005 --> T021
    T018 --> T021
    T019 --> T021
    T020 --> T021
    T010 --> T022
    T020 --> T022
    T021 --> T022
    T011 --> T023
    T022 --> T023

    %% Phase 5
    T024["T-024\nTeacher Inbox\n& Filters (1d)"]
    T025["T-025\nTeacher Eval, Notes,\nPublish & Edit (2d)"]
    T026["T-026\nStudent Eval View &\nSeek Timestamps (1d)"]
    T027["T-027\nLocal Session Sync &\nProgress Guard (1.5d)"]
    T028["T-028\nReports Badges &\nv11 Backup (1d)"]

    T017 --> T024
    T022 --> T024
    T008 --> T025
    T020 --> T025
    T024 --> T025
    T020 --> T026
    T023 --> T026
    T025 --> T026
    T005 --> T027
    T014 --> T027
    T025 --> T027
    T002 --> T028
    T005 --> T028
    T027 --> T028

    %% Phase 6
    MAN7(["MAN-007\nFirebase Spark"])
    T029["T-029\nIn-App Feed &\nRealtime (1d)"]
    T030["T-030\nFCM Push Adapter\n& Deep Links (1d)"]
    T031["T-031\nOperator Health &\nSecret Audit (1d)"]

    T007 --> T029
    T016 --> T029
    T024 --> T029
    T026 --> T029
    T012 --> T030
    T015 --> T030
    T029 --> T030
    MAN7 -.-> T030
    T008 --> T031
    T013 --> T031
    T029 --> T031

    %% Phase 7
    MAN410(["MAN-004..010\nHosted Supa/OAuth/FCM/GH"])
    MAN1213(["MAN-012/013\nKeystore + UAT + Release"])
    T032["T-032\nHosted Prod Deploy\n& Backup Drill (1d)"]
    T033["T-033\nTwo-Device E2E\nE2E-01..14 (1.5d)"]
    T034["T-034\nSigned Release APK\n& Gate E Brief (0.5d)"]

    T009 --> T032
    T013 --> T032
    T030 --> T032
    T031 --> T032
    MAN410 -.-> T032
    T032 --> T033
    MAN1213 -.-> T033
    T033 --> T034
    MAN1213 -.-> T034
```

---

## 2. Critical Path Analysis

The longest sequential chain governing total calendar time (if executed sequentially by a single agent):

> **`T-001` (0.5d) → `T-004` (1.5d) → `T-006` (1d) → `T-007` (1d) → `T-008` (1.5d) → `T-010` (1.5d) → `T-011` (1d) → `T-015` (1.5d) → `T-016` (1d) → `T-017` (1.5d) → `T-018` (1.5d) → `T-021` (1.5d) → `T-022` (1.5d) → `T-024` (1d) → `T-025` (2d) → `T-026` (1d) → `T-029` (1d) → `T-030` (1d) → `T-032` (1d) → `T-033` (1.5d) → `T-034` (0.5d)**
>
> **Critical Path Length:** **25.5 engineering days** (vs. 38.0–42.5 total engineering days across all 34 tasks).

**Highest-Risk Critical Path Bottlenecks:**
1. **`T-004` (`AC-009`):** Canonical 604-page & 240-quarter dataset accuracy blocks BOTH Drift `v11` (`T-005`) and Cloud SQL (`T-006`).
2. **`T-019` (`AC-015` / `MAN-002` + `MAN-003`):** Physical-device Arabic Tajweed bitrate sign-off (`32 vs 48 kbps`) blocks locking `T-021` recorder defaults. Executing `T-019` early in parallel with Phase 3 removes it from the critical path!
3. **`MAN-004`–`MAN-010`:** Owner cloud account/credential setup blocks `T-032`. Starting `MAN-004`–`MAN-007` during Phase 3/4 prevents waiting at Phase 7.

---

## 3. Parallelizable Workstreams

When running multiple coding-agent sessions or worktrees in parallel, safe non-overlapping tracks are:

| Parallel Window | Stream A (Flutter Local / UI) | Stream B (Supabase Backend) | Stream C (Audio / Infra) |
| :--- | :--- | :--- | :--- |
| **After `T-001`** | `T-002` (`BackupService`) | `T-004` (604p/240q seeds) | `T-003` (Deps, Config, `AppError`, SVGs) |
| **After `T-004`** | `T-005` (Drift `v11` + `SchemaVerifier`) → `T-014` (Online Domain) | `T-006` → `T-007` → `T-008` → `T-009` (RLS tests) & `T-010` (Upload Edge Fns) | `T-019` (Android `record` gateway + `AC-015` early!) |
| **After `T-010`** | `T-020` (`just_audio` + 150 MB LRU cache) | `T-011` (`lifecycle-action`) & `T-012` (`dispatch-push`) → `T-013` (`retention-sweep` + GHA) | Owner executes `MAN-004`–`MAN-007` ahead of Phase 7 |
| **After `T-022`** | `T-023` (Student Summary/History/Retake) | `T-024` (Teacher Inbox) → `T-025` (Teacher Eval) | — |
| **After `T-025`** | `T-026` (Student Eval Review) → `T-029` (Notifications) | `T-027` (`OnlineSessionSyncService`) → `T-028` (Reports + `v11` Backup) | `T-031` (Operator Health + Static Audit) |

---

## 4. Integration Checkpoints & Release Blockers

| Checkpoint | After Tasks | Mandatory Verification Gate Before Proceeding |
| :---: | :--- | :--- |
| **`CP-0`** | `T-001`–`T-004` | `flutter test` 100% green (197+ PASS, 0 golden fails); `BackupService` 17-table TX PASS; `mushaf_reference_seed_test.dart` 6,236/6,236 ayahs PASS; `drift 2.34.0` pin intact. |
| **`CP-1`** | `T-005`–`T-010` | `SchemaVerifier` v1–v11 PASS; `supabase test db` (`rls_security_test.sql`) 100% PASS (`AC-027`); `upload_pipeline_test.ts` PASS (incl. `ftyp`, quotas, 90% breaker). |
| **`CP-2`** | `T-011`–`T-013` | All 6 Edge Functions pass Deno test suites locally; `retention-sweep` & `lifecycle-action` prove physical Storage object deletion; `0007_pg_cron_schedules.sql` resets cleanly. |
| **`CP-3`** | `T-014`–`T-018` | Zero cloud SDK imports in `lib/domain/` (`NFR-023`); Offline Teacher Mode boots with 0 network/config; Dual-role switcher isolated; 1-to-1 linking & 4-mode assignments pass. |
| **`CP-4`** | `T-019`–`T-023` | **Mandatory Real-Device Tajweed Listening Gate (`AC-015`) signed off by owner**; offline drafts survive restart; TUS resume & idempotent retry pass. |
| **`CP-5`** | `T-024`–`T-028` | Evaluation publish/edit idempotently upserts 1 local `Session`; `يُعاد` causes 0 `ProgressService` advancement (`AC-025`); `v11` JSON backup round-trips cleanly (`AC-026`). |
| **`CP-6`** | `T-029`–`T-031` | 3-layer notifications degrade safely without FCM; `flutter build apk --debug` passes without `google-services.json`; `tool/security_static_audit.ps1` reports 0 secrets (`AC-028`). |
| **`Gate E`** | `T-032`–`T-034` | **Release Blockers:** Hosted `$0.00` billing verified; weekly encrypted `pg_dump` drill verified; **14/14 real two-device `E2E-01`–`E2E-14` PASS**; signed APK SHA-1 matches `1.0.0+2`; 0 secrets in release APK; owner explicit approval. |

---

## 5. External Dependency Checkpoints & Blocked-Task Revalidation Procedure

### 5.1 Tasks Hard-Blocked by External/Manual Prerequisites
- `T-006`..`T-013`: Blocked until `MAN-001` (Docker Desktop + Supabase CLI + Deno installed).
- `T-019` final sign-off: Blocked until `MAN-002` (2 physical Android devices) & `MAN-003` (owner Tajweed listening sign-off).
- `T-015` / `T-021` final copy lock: Blocked until `MAN-011` (owner approves Arabic privacy/guardian consent copy).
- `T-032`: Blocked until `MAN-004`–`MAN-010` (Supabase Free, Google OAuth, Firebase Spark, Supabase & GitHub Secrets) are ALL completed.
- `T-033` & `T-034`: Blocked until `T-032` PASS + `MAN-012` (untracked release keystore verified) + `MAN-013` (two-device UAT & release publish).

### 5.2 Revalidation Procedure for Previously Blocked Tasks
Whenever a `BLOCKED` task's prerequisite is resolved:
1. Verify the exact unblock evidence (e.g., run `docker info`, check `MAN-*` status = `COMPLETED` in `IMPLEMENTATION_EXECUTION_TRACKER.md`, confirm no upstream dependency changed since block).
2. Rebase/sync task branch if upstream commits landed while blocked, and re-run `flutter analyze` + `flutter test` before starting edits.
3. Transition task status from `BLOCKED` → `IN_PROGRESS` (logging the unblock date & evidence in the tracker's append-only Session Log).
4. **Never** mark a blocked task `DONE` or skip a security/integration gate (`CP-1` RLS tests, `CP-4` `AC-015` listening gate, `Gate E` real-device E2E).
