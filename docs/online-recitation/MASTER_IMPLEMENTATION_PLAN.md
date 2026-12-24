# Samma3ly — Online Recitation Platform
# Master Implementation Plan

- **Document ID:** MIP-001
- **Version:** `1.0.0-approved`
- **Status:** `APPROVED & FROZEN` (Gate D Approved `2026-12-09` — Owner verbatim: *"approve Gate D"*)
- **Date:** 2026-12-09
- **Authoritative BRD Baseline:** `BUSINESS_REQUIREMENTS_DOCUMENT.md` (`v1.0.0-approved`, `FROZEN`)
- **Approved Architecture Baseline:** `TARGET_ARCHITECTURE.md` (`TA-001`), `TECHNICAL_SPECIFICATION.md` (`TS-001`), `DATABASE_DESIGN.md` (`DD-001`), `SECURITY_AND_THREAT_MODEL.md` (`STM-001`), `DATA_MIGRATION_STRATEGY.md` (`DMS-001`), `ARCHITECTURE_DECISION_RECORDS.md` (`ADR-001`–`ADR-012`) — Gate C Frozen `2026-12-09`
- **Total Scope:** 8 Phases (`Phase 0`–`Phase 7`), **34 Atomic Executable Tasks (`T-001`–`T-034`)**, estimated **38.0–42.5 engineering days** (1 solo engineer / focused coding-agent sessions; Critical Path: **25.5 days**).

---

## 1. Multi-Agent Execution Governance (Cross-Session Protocol)

This plan is engineered for execution across multiple independent coding-agent sessions without loss of context, requirements, decisions, or verification evidence.

### 1.1 Authoritative Document Hierarchy
1. Owner explicit instructions in the current session.
2. Frozen BRD (`docs/online-recitation/BUSINESS_REQUIREMENTS_DOCUMENT.md`, `DECISION_REGISTER.md`).
3. Frozen Gate C Architecture (`TARGET_ARCHITECTURE.md`, `TECHNICAL_SPECIFICATION.md`, `DATABASE_DESIGN.md`, `SECURITY_AND_THREAT_MODEL.md`, `DATA_MIGRATION_STRATEGY.md`, `ARCHITECTURE_DECISION_RECORDS.md`).
4. Approved Gate D Plan (`MASTER_IMPLEMENTATION_PLAN.md`, `TASK_DEPENDENCY_GRAPH.md`, `TEST_STRATEGY.md`, `MANUAL_SETUP_GUIDE.md`, `DEPLOYMENT_AND_OPERATIONS_GUIDE.md`).
5. Visual Design Authority (`docs/DESIGN_SPEC.md`) & CI Pipeline (`.github/workflows/ci.yml`).
6. Live Execution State (`IMPLEMENTATION_EXECUTION_TRACKER.md`).

### 1.2 Mandatory Session Startup Procedure
Before editing any file, every implementation agent MUST:
1. Read `IMPLEMENTATION_HANDOFF.md` and `IMPLEMENTATION_EXECUTION_TRACKER.md` to confirm Gate D is `APPROVED` and identify the next eligible task whose dependencies are all `DONE` and whose `MAN-*` prerequisites are `COMPLETED`.
2. Check Git state (`git status --short`, `git branch --show-current`, `git log -n 5 --oneline`) — verify zero unexpected drift and never touch the 7 pre-existing desktop registrant files unless explicitly authorized.
3. Discover applicable skills: use `eng-implement-task` for implementation, `eng-code-review-task` for independent review stages, and `eng-groom-task` only if a task must be sub-split within approved scope.
4. Read ONLY the task's exact section in this plan plus the referenced sections of `TECHNICAL_SPECIFICATION.md`, `DATABASE_DESIGN.md`, `SECURITY_AND_THREAT_MODEL.md`, and `docs/DESIGN_SPEC.md`.
5. Update the task row in `IMPLEMENTATION_EXECUTION_TRACKER.md` to `IN_PROGRESS` (recording session start date & branch).

### 1.3 Execution Boundaries, Git Discipline & Change Control
- **Strict Scope:** Touch only the task's `In-scope changes` and `Expected affected files`. Note out-of-scope opportunities in the tracker; never perform speculative refactors.
- **Git Discipline:** Work on task/phase feature branches off `main` (never commit directly to `main`). Stage files explicitly by path (never `git add -A` or `git add .`). Never commit secrets, `.env.local`, `.env.prod`, `android/key.properties`, or `.jks` files. Never push or open a PR without explicit owner authorization.
- **Change Control (Gate B Trigger):** If implementation reveals any conflict with frozen BRD `BC-001`–`BC-005`, `DEC-001`–`DEC-012`, `NFR-001`–`NFR-013`, or Gate C ADRs, mark the task `BLOCKED`, document root cause and options in `IMPLEMENTATION_EXECUTION_TRACKER.md`, and escalate to the owner. Never silently work around a frozen constraint.
- **Evidence-Based Completion:** A task transitions to `DONE` ONLY when every verification command passes with recorded objective output (`PASS`, test counts, commit SHA). Any task with an unmet `MAN-*` dependency MUST remain `BLOCKED` (never falsely marked `DONE`).
- **Session Handoff & Review:** Before ending a session (even mid-task), update `IMPLEMENTATION_EXECUTION_TRACKER.md` with progress, evidence, commit SHA, and next eligible task. At each Phase Checkpoint (`CP-0`..`CP-6` + `Gate E`), run an independent `eng-code-review-task` review pass before advancing.

---

## 2. Phase & Effort Summary

| Phase | Name | Tasks | Effort (Est. Days) | Key Gate / Checkpoint |
| :---: | :--- | :--- | :---: | :--- |
| **Phase 0** | Repository Baseline, Backup Hardening & Quran Datasets | `T-001`–`T-004` | 3.5–4.0 d | `CP-0`: 100% green test suite + `BackupService` hardened + 604p/240q verified |
| **Phase 1** | Local Drift `v11` & Cloud PostgreSQL/RLS/RPC/Upload Foundation | `T-005`–`T-010` | 7.5–8.0 d | `CP-1`: `SchemaVerifier` v1–v11 PASS + `rls_security_test.sql` 100% PASS |
| **Phase 2** | Backend Lifecycle, FCM Push & Retention Automation | `T-011`–`T-013` | 3.0–3.5 d | `CP-2`: All 6 Edge Functions + `pg_cron` + GH Actions Ops verified locally |
| **Phase 3** | Domain Layer, Google OAuth, Dual-Role Shell, Links & Assignments | `T-014`–`T-018` | 6.5–7.0 d | `CP-3`: Offline Teacher untouched + Dual-Role + Links + 4-mode Picker + Assignments |
| **Phase 4** | Audio Recording (`AC-015`), LRU Cache, Drafts & Atomic Submission | `T-019`–`T-023` | 6.5–7.5 d | `CP-4`: **Mandatory Physical-Device Tajweed Gate (`AC-015`)** + Reliable Upload |
| **Phase 5** | Teacher Inbox, Evaluation, Student Review & Local App Integration | `T-024`–`T-028` | 6.0–6.5 d | `CP-5`: Full Eval + Local Session Idempotency + `يُعاد` Progress Guard + `v11` Backup |
| **Phase 6** | 3-Layer Notifications, FCM, Operator Health & Security Audit | `T-029`–`T-031` | 2.5–3.0 d | `CP-6`: Realtime + FCM Push + Graceful Degradation + Zero Secrets Audit |
| **Phase 7** | Hosted Deployment, Cross-Device E2E (`E2E-01`–`E2E-14`) & APK Release | `T-032`–`T-034` | 2.5–3.0 d | **Gate E:** Hosted Prod + Two-Device UAT PASS + Signed APK Ready |
| — | **TOTAL** | **34 Tasks** | **38.0–42.5 d** | **100% MVP BRD Coverage (`$0.00/mo`)** |

---

## 3. Executable Task Specifications — Phase 0 through Phase 3

---

### Task `T-001` — Reconcile Pre-Existing Golden Test Baseline & CI Hygiene
- **Objective:** Restore a 100% green automated `flutter test` baseline by resolving the 8 pre-existing font pixel-diff failures in `shared_widgets_golden_test.dart` without deleting or weakening golden tests.
- **Referenced Requirement IDs:** `NFR-025`, `NFR-026`, `BC-002`
- **Referenced Decision IDs:** `OQ-005`
- **Referenced Architecture Decisions:** `ADR-012`
- **Dependencies:** None (Entry Task)
- **Prerequisites:** Gate D approved; Flutter `3.44.6` / Dart `3.12.2` available.
- **Entry Criteria:** Branch created from `main` (`7cc6c68`) or approved integration branch.
- **Current-State Context:** `flutter test` reports 189 PASS / 8 FAIL (~0.18% Cairo font anti-aliasing pixel diff in `test/widgets/shared_widgets_golden_test.dart`, leaving PNG diff artifacts in `test/widgets/failures/`).
- **In-Scope Changes:** Add a clean, documented `LocalFileComparator` tolerance helper (`<= 0.5%` pixel diff strictly for font anti-aliasing variance across Windows Skia builds) OR regenerate golden PNGs on the authoritative Windows CI toolchain; remove untracked `test/widgets/failures/` artifacts; verify scoped `build_runner` + `flutter analyze` + `flutter test` = 100% green.
- **Out-of-Scope Changes:** Modifying production UI widgets or deleting/skipping any golden test.
- **Expected Affected Files & Components:** `test/widgets/shared_widgets_golden_test.dart`, `test/widgets/goldens/*.png` (if regenerated), optional `test/helpers/tolerant_golden_comparator.dart`.
- **Detailed Implementation Instructions:** Inspect the 8 diff images in `test/widgets/failures/` to confirm diffs are solely sub-pixel font anti-aliasing (~0.18%) and not layout defects. Implement a reusable `TolerantGoldenFileComparator(threshold: 0.005)` (0.5%) in `test/helpers/` and register it in `shared_widgets_golden_test.dart` `setUpAll`, or regenerate baselines if visual changes are genuine. Delete `test/widgets/failures/`.
- **Applicable Business Rules:** `BC-002`
- **Security Requirements:** None.
- **Migration Requirements:** None.
- **Integration Requirements:** Must pass identically in `.github/workflows/ci.yml` (`windows-latest`).
- **Expected Error Behavior:** Real visual regressions (>0.5% pixel diff) still fail tests deterministically.
- **Test Scenarios:** `TS-001` (Full baseline test suite passes 197/197).
- **Acceptance Criteria:** `flutter test` exits `0` with 197/197 tests passing; `flutter analyze` exits `0`.
- **Verification Commands:** `flutter analyze`; `flutter test`
- **Expected Deliverables:** Clean green test commit; zero `test/widgets/failures/` leftovers.
- **Estimated Engineering Effort:** 0.5 day
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Command outputs showing `197 passed, 0 failed` and commit SHA.
- **Definition of Done:** All existing unit, DAO, migration, service, widget, and golden tests pass with exit code `0`.

---

### Task `T-002` — Prerequisite `BackupService` 5-Table & Transactional Hardening
- **Objective:** Remediate the existing 5-table omission and non-transactional `restore()` defect in `BackupService` before online link metadata is added in `v11`.
- **Referenced Requirement IDs:** `FR-055`, `FR-054`, `BC-002`, `NFR-025`
- **Referenced Decision IDs:** `DEC-009` (Option C1)
- **Referenced Architecture Decisions:** `ADR-011`
- **Dependencies:** `T-001`
- **Prerequisites:** Green baseline tests.
- **Entry Criteria:** `T-001` marked `DONE`.
- **Current-State Context:** `lib/domain/services/backup_service.dart` omits `Groups`, `GroupMembers`, `GroupScheduleSlots`, `ScheduleExceptions`, and `JuzQuarterProgress`, and runs 12 deletes + inserts outside a SQLite transaction.
- **In-Scope Changes:** Inject `GroupDao` & `JuzQuarterProgressDao` into `BackupService` (and wire in `lib/providers.dart`); export & restore all 17 existing tables; add `backupFormatVersion: 2` while defaulting missing arrays to `const []` for pre-v10 backups; wrap entire `restore()` in `_db.transaction(...)` with exact reverse-FK delete order (`DATA_MIGRATION_STRATEGY.md §3.1`); add comprehensive unit/integration tests.
- **Out-of-Scope Changes:** Drift `v11` columns (deferred to `T-005` / `T-028`); cloud backup.
- **Expected Affected Files & Components:** `lib/domain/services/backup_service.dart`, `lib/providers.dart`, `test/domain/services/backup_service_test.dart` (new).
- **Detailed Implementation Instructions:** Follow `DATA_MIGRATION_STRATEGY.md §3.1` verbatim. Preserve static `Surahs` (never `DELETE FROM surahs`, which would violate `MushafPages`/`JuzQuarters` FKs on `v11` — upsert missing surahs with `insertOnConflictUpdate` only). Ensure `Groups` restores before `Sessions` (`Sessions.groupId` FK) and `GroupMembers`/`GroupScheduleSlots`/`ScheduleExceptions`.
- **Applicable Business Rules:** `RULE-018`, `BC-002`
- **Security Requirements:** Ensure no sensitive system/env fields leak into backup JSON.
- **Migration Requirements:** Must round-trip pre-v4, v4–v9, v10, and format-v2 JSON backups losslessly.
- **Integration Requirements:** Existing `SettingsScreen` backup/restore buttons work unchanged.
- **Expected Error Behavior:** Corrupted/truncated JSON throws typed error and SQLite transaction rolls back atomically, leaving pre-existing DB untouched.
- **Test Scenarios:** `TS-002` (17-table round-trip, legacy pre-v4/pre-v10 JSON restore, mid-restore error rollback test).
- **Acceptance Criteria:** `AC-026` (all 17 tables exported/restored atomically; rollback verified; pre-v10 compatibility verified).
- **Verification Commands:** `flutter analyze`; `flutter test test/domain/services/backup_service_test.dart`; `flutter test`
- **Expected Deliverables:** Hardened `BackupService` + new `backup_service_test.dart`.
- **Estimated Engineering Effort:** 1.0 day
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Passing test output covering all 5 test cases + commit SHA.
- **Definition of Done:** All 17 tables round-trip inside a transaction, legacy backups restore cleanly, and rollback-on-error passes.

---

### Task `T-003` — Core Online Config, Extended `AppError`, SVG Icons & Dependency Wiring
- **Objective:** Establish compile-time env config (`OnlineConfig`), extend `AppError` with localized Arabic online/quota/audio error variants, add custom stroke SVG icons (`docs/DESIGN_SPEC.md`), and add approved Flutter dependencies while preserving the exact `drift: 2.34.0` pin.
- **Referenced Requirement IDs:** `NFR-007`, `NFR-023`, `NFR-024`, `NFR-026`, `NFR-027`, `BC-001`, `BC-003`
- **Referenced Decision IDs:** `DEC-001`, `DEC-006`, `DEC-011`
- **Referenced Architecture Decisions:** `ADR-002`, `ADR-003`, `ADR-006`
- **Dependencies:** `T-001`
- **Prerequisites:** Flutter `3.44.6`, exact `drift: 2.34.0` pin intact.
- **Entry Criteria:** `T-001` marked `DONE`.
- **Current-State Context:** `pubspec.yaml` has no Supabase, Google Sign-In, audio, or Firebase packages; `AppError` has only `database`, `validation`, `unknown`; `.env.example` does not exist.
- **In-Scope Changes:** Add `supabase_flutter ^2.10.0`, `google_sign_in ^7.0.0`, `record ^6.2.0` (or latest compatible `6.x`/`7.x`), `just_audio ^0.9.46`, `audio_session ^0.1.25`, `firebase_core ^3.10.0`, `firebase_messaging ^15.2.0`, `permission_handler ^11.4.0`, `connectivity_plus ^6.1.0`, `http ^1.2.0` to `pubspec.yaml` (preserving `drift: 2.34.0` & `drift_dev: 2.34.0`); raise `minSdk = max(flutter.minSdkVersion, 23)` in `android/app/build.gradle.kts`; create `.env.example` & add `.env.local`/`.env.prod` to `.gitignore`; create `lib/core/config/online_config.dart`; extend `lib/core/errors/app_error.dart` + Arabic mapper; add stroke SVG icons in `lib/core/icons/app_icons.dart`.
- **Out-of-Scope Changes:** Initializing Supabase/Firebase runtime connections (`T-015`/`T-030`); modifying AndroidManifest permissions (`T-019`).
- **Expected Affected Files & Components:** `pubspec.yaml`, `pubspec.lock`, `.gitignore`, `.env.example`, `android/app/build.gradle.kts`, `lib/core/config/online_config.dart`, `lib/core/errors/app_error.dart`, `lib/core/errors/app_error.freezed.dart`, `lib/core/utils/error_utils.dart`, `lib/core/icons/app_icons.dart`, `test/core/config/online_config_test.dart`, `test/widgets/app_icons_test.dart`.
- **Detailed Implementation Instructions:** Verify `flutter pub get` resolves with zero conflicts against `drift 2.34.0` and `freezed 3.2.5`. Run scoped `build_runner` including all 4 `--build-filter` paths from `.github/workflows/ci.yml`. Verify `flutter build apk --debug` still succeeds without `google-services.json`. Ensure every new `AppError` variant (`network`, `auth`, `forbidden`, `quotaExceeded`, `storageCircuitBreaker`, `audio`, `audioExpired`, `conflict`) maps to clear, non-technical Arabic copy (`NFR-027`).
- **Applicable Business Rules:** `RULE-024`, `NFR-007`
- **Security Requirements:** `.env.example` contains placeholder strings only; `.gitignore` ignores `.env*` except `.env.example`, `supabase/.env*`, and `android/app/google-services.json` (or documents secure local handling).
- **Migration Requirements:** None.
- **Integration Requirements:** Scoped `build_runner` and `flutter build apk --debug` remain 100% green.
- **Expected Error Behavior:** Missing `--dart-define` values yield `OnlineConfig.isConfigured == false` (never throws at startup).
- **Test Scenarios:** `TS-003` (Config parsing, error-to-Arabic mapping, SVG icon rendering, debug APK compile).
- **Acceptance Criteria:** `flutter pub get`, scoped `build_runner`, `flutter analyze`, `flutter test`, and `flutter build apk --debug` all PASS; `drift 2.34.0` pin unchanged.
- **Verification Commands:** `flutter pub get`; scoped `build_runner`; `flutter analyze`; `flutter test`; `flutter build apk --debug`
- **Expected Deliverables:** Updated `pubspec.yaml`, `OnlineConfig`, extended `AppError`, new stroke SVG icons, `.env.example`.
- **Estimated Engineering Effort:** 1.0 day
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Passing outputs for pub get, build_runner, analyze, test, and debug APK build + commit SHA.
- **Definition of Done:** All dependencies resolve alongside `drift 2.34.0`, CI commands pass, and zero secrets are committed.

---

### Task `T-004` — Source, Cross-Verify & Bundle Canonical 604-Page & 240-Quarter Madinah Hafs Datasets
- **Objective:** Produce programmatically cross-verified, gapless, overlap-free Madinah 15-line Hafs lookup tables for all **604 Mushaf pages** and **240 Juz quarters**, usable identically by both Drift `v11` and Supabase SQL migration `0002`.
- **Referenced Requirement IDs:** `FR-017`, `FR-018`, `NFR-005`, `NFR-025`
- **Referenced Decision IDs:** `DEC-005` (Option A2)
- **Referenced Architecture Decisions:** `ADR-005`
- **Dependencies:** `T-001`
- **Prerequisites:** Authoritative open Quran metadata sources (`api.quran.com` / Tanzil / `api.alquran.cloud`, `ASM-004`).
- **Entry Criteria:** `T-001` marked `DONE`.
- **Current-State Context:** `app_database.dart` seeds `Surahs` (114) and `_juzRangeData` (135) with `test/data/local/database/juz_range_seed_test.dart`; no page or quarter datasets exist.
- **In-Scope Changes:** Create Dart canonical seed constants (`lib/data/local/database/seeds/mushaf_page_seed.dart` and `juz_quarter_seed.dart`) and matching SQL seed file (`supabase/migrations/0002_quran_reference_tables.sql` seed data or generator script in `tool/verify_quran_datasets.dart`), plus exhaustive automated verification test `test/data/local/database/mushaf_reference_seed_test.dart`.
- **Out-of-Scope Changes:** Modifying Drift `schemaVersion` (`T-005`) or UI pickers (`T-018`).
- **Expected Affected Files & Components:** `lib/data/local/database/seeds/mushaf_page_seed.dart`, `lib/data/local/database/seeds/juz_quarter_seed.dart`, `test/data/local/database/mushaf_reference_seed_test.dart`.
- **Detailed Implementation Instructions:** Cross-verify page boundaries (`1..604`) and rub' al-hizb boundaries (`1..240`) against two independent authoritative open Hafs Madinah metadata sources. Write automated assertions verifying: (a) total ayahs covered across all 604 pages == 6,236 and across all 240 quarters == 6,236; (b) zero gaps, zero overlaps, strictly contiguous `(1,1) → (114,6)`; (c) every segment's `1 <= fromAyah <= toAyah <= QuranUtils.getAyahCount(surahId)`; (d) spot-check known multi-surah pages (e.g., Page 604 = Surahs 112–114; Page 1 = Al-Fatihah 1:1–7; Page 2 = Al-Baqarah 2:1–5) and Juz boundaries matching existing `_juzRangeData` (e.g., Quarter 1 of Juz N starts at exact start of Juz N).
- **Applicable Business Rules:** `RULE-008`
- **Security Requirements:** Static read-only reference data only.
- **Migration Requirements:** Data structures match `DATABASE_DESIGN.md §2.2 & §3.2`.
- **Integration Requirements:** Consistent with `Surahs` and `JuzSurahRanges`.
- **Expected Error Behavior:** Any discrepancy between datasets fails `mushaf_reference_seed_test.dart`.
- **Test Scenarios:** `TS-004` (6,236-ayah contiguity, bounds, Juz alignment, multi-surah page spot checks).
- **Acceptance Criteria:** `AC-009` (100% contiguity & dual-source verification PASS).
- **Verification Commands:** `flutter test test/data/local/database/mushaf_reference_seed_test.dart`; `flutter analyze`
- **Expected Deliverables:** Verified Dart seed files + passing verification test suite.
- **Estimated Engineering Effort:** 1.0–1.5 days
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Test output confirming 604 pages, 240 quarters, 6,236/6,236 ayahs verified + source citations + commit SHA.
- **Definition of Done:** `mushaf_reference_seed_test.dart` passes 100% with zero gaps/overlaps and matches `_juzRangeData` Juz starts.

---

### Task `T-005` — Local Drift `v11` Migration (Cloud Bridges, Multi-Surah `SessionMemorizations`, 4 New Tables & `SchemaVerifier`)
- **Objective:** Implement the append-only Drift `v10 → v11` schema migration, new DAOs, and full `SchemaVerifier` upgrade tests (`v1..v11`) without breaking any existing offline functionality.
- **Referenced Requirement IDs:** `FR-013`, `FR-017`, `FR-026`, `FR-040`, `FR-050`, `FR-054`, `BC-002`, `NFR-014`, `NFR-024`
- **Referenced Decision IDs:** `DEC-004`, `DEC-005`, `DEC-009`, `OQ-001`
- **Referenced Architecture Decisions:** `ADR-004`, `ADR-005`
- **Dependencies:** `T-002`, `T-003`, `T-004`
- **Prerequisites:** `drift: 2.34.0` & `drift_dev: 2.34.0` pinned; `T-004` seeds verified.
- **Entry Criteria:** `T-002`, `T-003`, `T-004` all `DONE`.
- **Current-State Context:** `AppDatabase` is at `schemaVersion = 10` (17 tables); `SessionMemorizations.sessionId` has `.unique()`.
- **In-Scope Changes:** Add `cloudUserId` to `Users`, `cloudStudentId`/`cloudLinkId` to `Students` (nullable, no Drift `.unique()`), `onlineSubmissionId`/`source` to `Sessions` (nullable, no Drift `.unique()`), drop `.unique()` & add `sortOrder` on `SessionMemorizations`; add 4 new tables (`MushafPages`, `JuzQuarters`, `OnlineRecitationDrafts`, `AudioCacheEntries`) + 3 new DAOs (`QuranReferenceDao`, `RecitationDraftDao`, `AudioCacheDao`); bump `schemaVersion => 11`; append `sessions.onlineSubmissionId, sessions.source` to `v4`'s `TableMigration(sessions, newColumns: [...])` (`DMS-001 §2.1`) and implement `v11` `onUpgrade` + `onCreate` partial unique indexes (`uq_students_cloud_student_id`, `uq_sessions_online_submission_id`); add `SessionDao.getMemorizationsBySession` (`get()` ordered by `sortOrder`) and update all 6 `getMemorizationBySession` `.getSingleOrNull()` callers (`session_dao.dart`, `session_repository_impl.dart`, `dashboard_service.dart`, `backup_service.dart`, `session_create_screen.dart`); switch `StudentDao.updateEntry` and `SessionDao.updateEntry` callers (`progress_service.dart`, `student_repository_impl.dart`, `student_create_screen.dart`) to partial `.write(companion)` or preserve `cloud*`/`onlineSubmissionId`/`source` so updates never wipe cloud links with `NULL`; migrate `Session` entity & `session_repository_impl.dart:79,144` to `memorizations:` + backward-compatible `memorization` getter; run `drift_dev schema dump` & `schema generate`; extend `test/migration_test.dart`.
- **Out-of-Scope Changes:** Rewriting historical migration semantics (`v1..v10`, beyond appending the 2 new columns to `v4`'s `TableMigration(sessions, newColumns: [...])`); `BackupService` `v11` column serialization (`T-028`).
- **Expected Affected Files & Components:** `lib/data/local/database/app_database.dart`, `tables/{users,students,sessions,session_memorizations,mushaf_pages,juz_quarters,online_recitation_drafts,audio_cache_entries}_table.dart`, `daos/{session,student,quran_reference,recitation_draft,audio_cache}_dao.dart`, `lib/domain/entities/{user,student,session}.dart`, `lib/data/repositories/{session,student}_repository_impl.dart`, `lib/domain/services/{dashboard,backup,progress}_service.dart`, `lib/features/{students/screens/student_create_screen.dart,sessions/screens/session_create_screen.dart}`, `drift_schemas/drift_schema_v11.json`, `test/generated_migrations/schema_v11.dart`, `test/migration_test.dart`.
- **Detailed Implementation Instructions:** Follow `DATABASE_DESIGN.md §3` and `DATA_MIGRATION_STRATEGY.md §2` strictly. Remember SQLite forbids `ALTER TABLE ADD COLUMN ... UNIQUE`, so add plain nullable columns and enforce uniqueness via partial unique indexes. Verify `v1→v11`, `v3→v11`, `v4→v11`, `v9→v11`, and `v10→v11` in `test/migration_test.dart`.
- **Applicable Business Rules:** `RULE-006`, `RULE-016`, `BC-002`
- **Security Requirements:** `OnlineRecitationDrafts` & `AudioCacheEntries` store `ownerCloudUserId` for shared-device isolation (`THREAT-012`).
- **Migration Requirements:** `SchemaVerifier` validates all upgrade paths with `PRAGMA foreign_keys = 1` and zero data loss.
- **Integration Requirements:** All existing 197 tests continue passing unchanged.
- **Expected Error Behavior:** Duplicate non-null `Students.cloudStudentId` or `Sessions.onlineSubmissionId` raises SQLite UNIQUE constraint error; multiple `NULL` rows allowed.
- **Test Scenarios:** `TS-005` (`v10→v11`, `v3→v11`, `v1→v11`, multi-surah `SessionMemorizations` insert/read, partial unique index negative test).
- **Acceptance Criteria:** `AC-002`, `AC-007`, `AC-009` (local schema part), `NFR-024`.
- **Verification Commands:** `dart run drift_dev schema dump lib/data/local/database/app_database.dart drift_schemas/`; `dart run drift_dev schema generate drift_schemas/ test/generated_migrations/`; scoped `build_runner`; `flutter analyze`; `flutter test test/migration_test.dart`; `flutter test`
- **Expected Deliverables:** Drift `v11` DB, 3 new DAOs, `drift_schema_v11.json`, passing migration tests.
- **Estimated Engineering Effort:** 1.5–2.0 days
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** `SchemaVerifier` pass logs across all versions + full `flutter test` PASS + commit SHA.
- **Definition of Done:** `schemaVersion == 11`, all migration paths pass `SchemaVerifier`, multi-surah memorizations work, and all existing tests pass.

---

### Task `T-006` — Supabase CLI Initialization & Core Cloud SQL Migrations (`0001`–`0004`)
- **Objective:** Initialize local Supabase project structure (`supabase/`) and author declarative SQL migrations `0001`–`0004` defining all 18 cloud tables, constraints, partial unique indexes, Quran reference seeds, and private Storage bucket `recitations`.
- **Referenced Requirement IDs:** `FR-002`–`FR-064` (data layer), `NFR-003`, `NFR-004`, `NFR-009`
- **Referenced Decision IDs:** `DEC-001`–`DEC-012`
- **Referenced Architecture Decisions:** `ADR-001`, `ADR-004`, `ADR-007`
- **Dependencies:** `T-004`
- **Prerequisites:** `MAN-001` (Docker Desktop + Supabase CLI installed and running).
- **Entry Criteria:** `MAN-001` verified (`docker info` & `supabase --version` exit `0`); `T-004` `DONE`.
- **Current-State Context:** No `supabase/` directory exists in repository.
- **In-Scope Changes:** Create `supabase/config.toml` and migrations `0001_core_profiles_and_links.sql`, `0002_quran_reference_tables.sql` (seeded identically to `T-004`), `0003_assignments_submissions_evals.sql`, `0004_notifications_tokens_quotas.sql` (plus `recitations` private bucket insert and `on_auth_user_created` profile trigger).
- **Out-of-Scope Changes:** RLS policies (`T-007`), RPCs (`T-008`), `pg_cron` (`T-013`), cloud provisioning (`T-032`).
- **Expected Affected Files & Components:** `supabase/config.toml`, `supabase/migrations/0001_core_profiles_and_links.sql`, `0002_quran_reference_tables.sql`, `0003_assignments_submissions_evals.sql`, `0004_notifications_tokens_quotas.sql`.
- **Detailed Implementation Instructions:** Implement exact DDL from `DATABASE_DESIGN.md §2` (including `recitation_submissions.link_id ON DELETE CASCADE`, page/quarter `CHECK`s on `recitation_submissions`, and `chk_eval_scores_all_or_none` on `recitation_evaluations`). In `on_auth_user_created`, safely compute `display_name = left(coalesce(nullif(trim(raw_user_meta_data->>'full_name'), ''), nullif(trim(raw_user_meta_data->>'name'), ''), 'مستخدم سمعلي'), 80)` (`F-005`). Verify `profiles` contains zero student phone/address/parent-phone PII (`NFR-009`). Verify `CHECK (teacher_id <> student_id)` exists on all 5 domain tables. Verify `uq_student_single_active_link` and `uq_student_single_pending_link` partial unique indexes exist. Verify `recitations` bucket has `public = false`, `file_size_limit = 10485760`.
- **Applicable Business Rules:** `RULE-003`, `RULE-005`, `RULE-008`, `RULE-009`, `RULE-020`, `RULE-022`
- **Security Requirements:** Zero PII fields in `profiles`; `recitations` private bucket with MIME/size cap.
- **Migration Requirements:** `supabase db reset` runs cleanly from empty Postgres with zero warnings/errors.
- **Integration Requirements:** Seeded `surahs`/`mushaf_pages`/`juz_quarters` match `T-004` row-for-row.
- **Expected Error Behavior:** Constraint violations (`teacher_id = student_id`, 2nd active link, >10 MB size) rejected by Postgres engine.
- **Test Scenarios:** `TS-006` (Local `supabase db reset` + SQL sanity checks verifying 18 tables, 604 pages, 240 quarters, constraints).
- **Acceptance Criteria:** `supabase db reset` exits `0`; all 18 tables, indexes, bucket, and 604p/240q seed verified.
- **Verification Commands:** `supabase start`; `supabase db reset`; SQL row-count check on `surahs` (114), `mushaf_pages` (604 distinct pages), `juz_quarters` (240 distinct quarters).
- **Expected Deliverables:** Declarative SQL migrations `0001`–`0004` & `supabase/config.toml`.
- **Estimated Engineering Effort:** 1.0 day
- **Rollback Strategy:** `git revert <sha>` + `supabase db reset`
- **Required Manual Owner Actions:** `MAN-001` (if Docker/Supabase CLI not yet installed)
- **Completion Evidence:** `supabase db reset` output + table/seed counts + commit SHA.
- **Definition of Done:** Clean local Postgres bootstrap with all 18 tables, constraints, bucket, and verified seeds.

---

### Task `T-007` — Cloud PostgreSQL RLS Policies, Storage Policies & Anti-Escalation Triggers (`0005`)
- **Objective:** Implement 100% deny-by-default Row-Level Security across all 18 tables, private `storage.objects` policies, and anti-escalation/immutability triggers.
- **Referenced Requirement IDs:** `NFR-001`, `NFR-002`, `NFR-003`, `NFR-004`, `NFR-009`
- **Referenced Decision IDs:** `DEC-002`, `DEC-003`, `DEC-004`, `DEC-008`, `DEC-012`
- **Referenced Architecture Decisions:** `ADR-008`
- **Dependencies:** `T-006`
- **Prerequisites:** Local Supabase running (`T-006`).
- **Entry Criteria:** `T-006` `DONE`.
- **Current-State Context:** Tables exist locally without RLS enabled yet.
- **In-Scope Changes:** Author `supabase/migrations/0005_rls_policies.sql`: `REVOKE ALL` from `anon`/`public` on user tables; `ENABLE ROW LEVEL SECURITY` + `FORCE ROW LEVEL SECURITY` on all 18 tables; implement every `SELECT`/`INSERT`/`UPDATE`/`DELETE` policy from `SECURITY_AND_THREAT_MODEL.md §2`; add `trg_profiles_guard` (blocks non-service mutation of `is_operator`, `id`, `created_at`, or revoking minor consent); add `trg_notifications_guard` (allows recipient to update `read_at` only); configure `storage.objects` policies on `recitations` (`STM-001 §2.1`: deny direct `DELETE`, restrict client `SELECT`/`INSERT`/`UPDATE` strictly to active matching `upload_intents` with `status = 'uploading' AND expires_at > now()` so >6 MB TUS resumable uploads work and revoke immediately upon finalize).
- **Out-of-Scope Changes:** RPCs (`T-008`); test suite (`T-009`).
- **Expected Affected Files & Components:** `supabase/migrations/0005_rls_policies.sql`.
- **Detailed Implementation Instructions:** Translate `SECURITY_AND_THREAT_MODEL.md §2 & §2.1–2.2` line-by-line into idempotent SQL policies. Enable Supabase Realtime publication ONLY on `public.notifications` (minimizes Realtime fan-out & respects RLS).
- **Applicable Business Rules:** `RULE-003`, `RULE-014`
- **Security Requirements:** Zero `anon` access to user data; students cannot read `draft` evaluations or write to evaluation tables; direct Storage read/delete denied.
- **Migration Requirements:** `supabase db reset` succeeds cleanly.
- **Integration Requirements:** Realtime publication enabled on `notifications`.
- **Expected Error Behavior:** Unauthorized queries return 0 rows; unauthorized writes raise PostgreSQL `42501` (`insufficient_privilege`).
- **Test Scenarios:** `TS-007` (18/18 RLS check + `anon` 0-privilege check) + exhaustive denial tests in `T-009` (`TS-009`).
- **Acceptance Criteria:** Every table in `public` has `relrowsecurity = true` and `relforcerowsecurity = true`; `supabase db reset` passes.
- **Verification Commands:** `supabase db reset`; SQL check `SELECT tablename, rowsecurity FROM pg_tables WHERE schemaname = 'public'`
- **Expected Deliverables:** `supabase/migrations/0005_rls_policies.sql`.
- **Estimated Engineering Effort:** 1.0 day
- **Rollback Strategy:** `git revert <sha>` + `supabase db reset`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** `supabase db reset` output + query confirming 18/18 tables RLS-enabled + commit SHA.
- **Definition of Done:** 100% RLS coverage + Storage policies + anti-escalation triggers applied cleanly locally.

---

### Task `T-008` — Cloud PostgreSQL Atomic `SECURITY DEFINER` RPCs (`0006`)
- **Objective:** Implement all 11 atomic PostgreSQL RPC functions handling invite codes, connection lifecycle, assignments, review locking, evaluation publication/editing, and operator health.
- **Referenced Requirement IDs:** `FR-009`–`FR-012`, `FR-020`, `FR-039`, `FR-045`, `FR-046`, `FR-064`, `NFR-003`, `NFR-005`, `NFR-006`, `NFR-015`
- **Referenced Decision IDs:** `DEC-002`, `DEC-003`, `DEC-005`, `DEC-007`, `DEC-008`
- **Referenced Architecture Decisions:** `ADR-008`
- **Dependencies:** `T-007`
- **Prerequisites:** `0001`–`0005` applied locally.
- **Entry Criteria:** `T-007` `DONE`.
- **Current-State Context:** Schema and RLS exist; atomic multi-table mutations are not yet implemented.
- **In-Scope Changes:** Author `supabase/migrations/0006_rpc_functions.sql` implementing all 11 RPCs defined in `TECHNICAL_SPECIFICATION.md §7.1`: `rpc_generate_invite_code`, `rpc_lookup_invite_code`, `rpc_redeem_invite_code`, `rpc_respond_connection_request`, `rpc_cancel_connection_request`, `rpc_upsert_assignment`, `rpc_cancel_assignment`, `rpc_start_submission_review`, `rpc_publish_evaluation`, `rpc_edit_published_evaluation`, `rpc_get_operator_health` — plus `service_role`-only internal helpers `internal_finalize_submission(...)` and `internal_recompute_storage_bytes()` (sums `storage.objects` size into `ops_heartbeat.cached_storage_bytes`), plus the authoritative `AFTER INSERT ON public.notifications` trigger (`trg_notifications_dispatch_push`) invoking `dispatch-push` asynchronously via `pg_net` with `X-Internal-Secret` read from Supabase Vault (`internal_dispatch_secret` + `project_url`, no-oping cleanly if Vault secrets absent locally).
- **Out-of-Scope Changes:** Storage-deleting operations (`lifecycle-action` in `T-011`) and FCM HTTP implementation (`T-012`).
- **Expected Affected Files & Components:** `supabase/migrations/0006_rpc_functions.sql`.
- **Detailed Implementation Instructions:** Every `SECURITY DEFINER` RPC MUST declare `SET search_path = public, pg_temp`, check `auth.uid() IS NOT NULL`, validate explicit role/ownership, enforce `10 failed attempts/hr` rate limiting on `rpc_lookup_invite_code`/`rpc_redeem_invite_code`, enforce all-or-none 4-criteria scores (all `NULL` or all `0.0..10.0`) and compute `final_score` using exact Samma3ly formula (`ROUND(((m+t+f+a)/4.0)::numeric, 1)`), enforce optimistic locking (`expected_version`) on `rpc_edit_published_evaluation`, emit `notifications.type = 'evaluation_published'` on `اجتاز` vs `'retake_requested'` on `يُعاد` (and `'evaluation_edited'` on post-pub edits) with deterministic `dedupe_key`, and return structured error codes (`SELF_LINK_FORBIDDEN`, `RATE_LIMITED`, `ACTIVE_LINK_EXISTS`, `INVALID_PORTION`, `VERSION_CONFLICT`, etc.). Grant `EXECUTE` strictly to `authenticated` (and strictly `service_role` for `internal_finalize_submission` and `internal_recompute_storage_bytes`).
- **Applicable Business Rules:** `RULE-003`–`RULE-005`, `RULE-008`, `RULE-011`, `RULE-013`–`RULE-015`
- **Security Requirements:** `SET search_path = public, pg_temp` on every `SECURITY DEFINER` function; zero SQL injection; `rpc_get_operator_health` enforces `is_operator = true`.
- **Migration Requirements:** `supabase db reset` clean.
- **Integration Requirements:** Exact parameter names and return shapes matching `TECHNICAL_SPECIFICATION.md §7.1`.
- **Expected Error Behavior:** Custom `SQLSTATE` / machine-readable error codes mapped cleanly by Flutter repos.
- **Test Scenarios:** Verified via `T-009` (`TS-008`, `TS-009`).
- **Acceptance Criteria:** `supabase db reset` exits `0`; all 11 RPCs + internal finalize helper callable with expected contracts.
- **Verification Commands:** `supabase db reset`
- **Expected Deliverables:** `supabase/migrations/0006_rpc_functions.sql`.
- **Estimated Engineering Effort:** 1.5 days
- **Rollback Strategy:** `git revert <sha>` + `supabase db reset`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Clean `supabase db reset` + RPC signature list + commit SHA.
- **Definition of Done:** All 11 RPCs + internal helper deployed cleanly locally with deterministic error codes.

---

### Task `T-009` — Automated PostgreSQL RLS, Storage & RPC Security Denial Test Suite
- **Objective:** Build and execute the mandatory automated server-side security & state-machine test suite proving zero cross-user/cross-teacher leakage, anti-self-link enforcement, rate limiting, and evaluation isolation.
- **Referenced Requirement IDs:** `NFR-001`–`NFR-006`, `NFR-025`
- **Referenced Decision IDs:** `DEC-002`, `DEC-003`, `DEC-004`, `DEC-007`, `DEC-008`
- **Referenced Architecture Decisions:** `ADR-008`, `ADR-012`
- **Dependencies:** `T-008`
- **Prerequisites:** `0001`–`0006` applied locally.
- **Entry Criteria:** `T-008` `DONE`.
- **Current-State Context:** No backend SQL tests exist yet.
- **In-Scope Changes:** Author `supabase/tests/rls_security_test.sql` (using `pgTAP` supported natively by `supabase test db`) testing ALL positive and negative scenarios: (1) Student A vs. Student B isolation (`THREAT-001`); (2) Teacher A vs. Teacher B + former teacher isolation (`THREAT-002`); (3) Dual-role User X self-link / self-assign / self-submit / self-evaluate denial (`THREAT-003`); (4) Student reading `draft` evaluation or notes = 0 rows & Student writing evaluation = denied (`THREAT-004`); (5) Single active/pending link enforcement (`AC-006`); (6) Invite code revocation + 11th failed attempt rate-limit `RATE_LIMITED` (`THREAT-006`); (7) Non-operator `UPDATE profiles SET is_operator = true` denied (`THREAT-009`); (8) Direct `anon` access denied on all user tables; (9) `rpc_publish_evaluation` & `rpc_edit_published_evaluation` version increment, assignment status reconciliation (`اجتاز` ↔ `يُعاد`), and optimistic lock conflict.
- **Out-of-Scope Changes:** Edge Function Deno tests (`T-010`–`T-013`).
- **Expected Affected Files & Components:** `supabase/tests/rls_security_test.sql`.
- **Detailed Implementation Instructions:** Seed 4 synthetic test users in `auth.users` (`teacher_a`, `teacher_b`, `student_a`, `student_b`, plus dual-role check on `teacher_a`), switch `SET LOCAL ROLE authenticated` + `SET LOCAL request.jwt.claims`, and assert every denial path explicitly via `pgTAP` (`throws_ok`, `is_empty`, `is`).
- **Applicable Business Rules:** `RULE-003`–`RULE-005`, `RULE-011`, `RULE-013`–`RULE-015`
- **Security Requirements:** Covers `THREAT-001`–`THREAT-006`, `THREAT-009`.
- **Migration Requirements:** None.
- **Integration Requirements:** Can be added to CI when Docker/Supabase CLI is available.
- **Expected Error Behavior:** Every unauthorized action fails with expected error or 0 visible rows.
- **Test Scenarios:** `TS-008`, `TS-009` (all `AC-027` database/RLS denial assertions).
- **Acceptance Criteria:** `AC-004`, `AC-005`, `AC-006`, `AC-027` — 100% of `pgTAP` assertions pass.
- **Verification Commands:** `supabase test db`
- **Expected Deliverables:** Passing `supabase/tests/rls_security_test.sql`.
- **Estimated Engineering Effort:** 1.0 day
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Full `supabase test db` TAP output showing 100% PASS + commit SHA.
- **Definition of Done:** Every negative authorization and state-transition test passes with zero skipped checks.

---

### Task `T-010` — Edge Functions: `initiate-upload`, `finalize-submission` & `get-audio-url`
- **Objective:** Implement the trusted two-phase atomic upload pipeline (quota checks, 90% storage circuit breaker, `ftyp` M4A magic-byte verification, idempotency) and authorized 10-minute signed audio URL minter.
- **Referenced Requirement IDs:** `FR-031`, `FR-032`, `FR-040`, `FR-062`, `FR-063`, `NFR-004`, `NFR-005`, `NFR-015`, `NFR-016`
- **Referenced Decision IDs:** `DEC-006`, `DEC-007`, `DEC-010`
- **Referenced Architecture Decisions:** `ADR-007`, `ADR-008`
- **Dependencies:** `T-008`
- **Prerequisites:** `MAN-001` (Deno + local Supabase).
- **Entry Criteria:** `T-008` `DONE`.
- **Current-State Context:** No Edge Functions exist yet.
- **In-Scope Changes:** Create shared utilities under `supabase/functions/_shared/` (`auth.ts`, `supabase_admin.ts`, `m4a_validator.ts`, `errors.ts`) and 3 Edge Functions: `initiate-upload/index.ts`, `finalize-submission/index.ts`, `get-audio-url/index.ts`, plus Deno unit/integration tests (`supabase/functions/_tests/upload_pipeline_test.ts`).
- **Out-of-Scope Changes:** `lifecycle-action` (`T-011`), `dispatch-push` (`T-012`), `retention-sweep` (`T-013`).
- **Expected Affected Files & Components:** `supabase/functions/_shared/*.ts`, `supabase/functions/initiate-upload/index.ts`, `supabase/functions/finalize-submission/index.ts`, `supabase/functions/get-audio-url/index.ts`, `supabase/functions/_tests/upload_pipeline_test.ts`.
- **Detailed Implementation Instructions:** Follow `TECHNICAL_SPECIFICATION.md §5 & §7.2` verbatim. `m4a_validator.ts` inspects Range `bytes=0-31` verifying bytes `[4..7] == 'ftyp'` and compatible brand (`M4A `, `isom`, `mp42`, `mp41`, `iso2`, `M4B `). On invalid audio, `finalize-submission` immediately removes the Storage object and returns `422 INVALID_AUDIO_FORMAT`. `get-audio-url` mints a **600-second (10 min)** signed URL only for `student_id = auth.uid()` OR (`teacher_id = auth.uid()` **AND** `teacher_student_links.status = 'active'` — strictly denying ended/former teachers per `FR-015`/`RULE-007`/`AC-008`) while `audio_status = 'available'`. `initiate-upload` returns `503 STORAGE_CIRCUIT_BREAKER` when `cached_storage_bytes >= 90%` of `storage_limit_bytes` and `429` on 4th daily / 26th monthly / 6th pending submission. Include a >6 MB multi-chunk Signed Resumable TUS upload test.
- **Applicable Business Rules:** `RULE-007`, `RULE-009`, `RULE-010`, `RULE-020`
- **Security Requirements:** Covers `THREAT-001`, `THREAT-002`, `THREAT-007`, `THREAT-008`.
- **Migration Requirements:** None.
- **Integration Requirements:** `finalize-submission` invokes `internal_finalize_submission` RPC (which inserts into `notifications`, triggering `dispatch-push` via DB trigger — zero direct HTTP call to `dispatch-push`).
- **Expected Error Behavior:** Structured JSON `{code, message_ar}` for every 401/403/404/410/422/429/503 condition.
- **Test Scenarios:** `TS-010` (Valid `.m4a` full 2-phase upload, >6 MB multi-chunk TUS resume, duplicate `client_submission_id` idempotency, fake `.exe` renamed `.m4a` rejected & deleted, >10 MB rejected, 4th daily / 6th pending rejected, 90% circuit breaker `503`, unauthorized & ended-link former teacher `get-audio-url` → `403`, expired audio `410`).
- **Acceptance Criteria:** `AC-008` (ended teacher signed-URL denial), `AC-014`, `AC-016`, `AC-028` (signed URL TTL <=15m), `AC-032`.
- **Verification Commands:** `deno test --allow-net --allow-env supabase/functions/_tests/upload_pipeline_test.ts`
- **Expected Deliverables:** 3 tested Edge Functions + `_shared/` library.
- **Estimated Engineering Effort:** 1.5 days
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** `MAN-001` (Docker Desktop, Supabase CLI & Deno locally)
- **Completion Evidence:** Passing Deno test output across all positive & negative cases + commit SHA.
- **Definition of Done:** All 3 Edge Functions pass contract & negative security tests against local Supabase.

---

### Task `T-011` — Edge Function `lifecycle-action` (Withdraw, Terminate Link & Self-Service Cloud Account Deletion)
- **Objective:** Implement server-side atomic DB + physical Storage object deletion for student withdrawal, relationship termination, and self-service `"حذف حسابي السحابي"`.
- **Referenced Requirement IDs:** `FR-007`, `FR-015`, `FR-033`, `NFR-013`, `NFR-016`
- **Referenced Decision IDs:** `DEC-004` (B1), `DEC-007` (A1), `DEC-012` (B1)
- **Referenced Architecture Decisions:** `ADR-008`
- **Dependencies:** `T-010`
- **Prerequisites:** `_shared/` utilities & local Supabase running.
- **Entry Criteria:** `T-010` `DONE`.
- **Current-State Context:** No privileged Storage-deleting lifecycle handler exists.
- **In-Scope Changes:** Create `supabase/functions/lifecycle-action/index.ts` supporting `withdraw_submission`, `terminate_link`, and `delete_cloud_account` + Deno test suite `supabase/functions/_tests/lifecycle_action_test.ts`.
- **Out-of-Scope Changes:** Flutter UI confirmation dialogs (`T-015`, `T-017`, `T-023`).
- **Expected Affected Files & Components:** `supabase/functions/lifecycle-action/index.ts`, `supabase/functions/_tests/lifecycle_action_test.ts`.
- **Detailed Implementation Instructions:**
  - `withdraw_submission`: Lock submission; reject `409 ALREADY_IN_REVIEW` if `status != 'submitted'` or `student_id != auth.uid()`; remove Storage blob; set `status = 'withdrawn'`, `audio_status = 'deleted'`; decrement `ops_heartbeat.cached_storage_bytes`; if linked `assignment_id` has no newer active attempt and link is `'active'`, revert assignment to `'needs_repeat'` if `parent_submission_id IS NOT NULL` else `'assigned'` (`F-013`).
  - `terminate_link`: Verify caller is `teacher_id` or `student_id` on `active` link; set `status = 'ended'`, `ended_by = auth.uid()`, `ended_at = now()`; cancel all open assignments; collect all `submitted`/`in_review` submissions under that link, physically delete their Storage blobs, set `status = 'cancelled'`, `audio_status = 'deleted'`; keep `evaluated` textual records intact & read-only; insert counterparty `notifications` row.
  - `delete_cloud_account`: Require `confirmation === 'DELETE_CLOUD_ACCOUNT'`; end active links (notifying counterparties) & cancel open assignments; collect and physically delete ALL Storage blobs referenced by `recitation_submissions` AND `upload_intents` where `student_id = uid OR teacher_id = uid` (preventing orphan leaks on teacher delete — `F-001`!); delete `device_tokens`; call `supabaseAdmin.auth.admin.deleteUser(uid)` (`ON DELETE CASCADE` now clean with `recitation_submissions.link_id ON DELETE CASCADE`). Recompute `ops_heartbeat.cached_storage_bytes` via `internal_recompute_storage_bytes()`. Test deleting BOTH a student with submissions AND a teacher with student submissions!
- **Applicable Business Rules:** `RULE-007`, `RULE-011`, `RULE-023`
- **Security Requirements:** Covers `THREAT-005` & `NFR-013` verifiable physical object deletion.
- **Migration Requirements:** None.
- **Integration Requirements:** Updates `ops_heartbeat.cached_storage_bytes` accurately.
- **Expected Error Behavior:** `409 ALREADY_IN_REVIEW` on late withdraw; `403` on non-participant terminate.
- **Test Scenarios:** `TS-011` (Withdraw `submitted` OK + blob gone; withdraw `in_review`/`evaluated` → `409`; terminate link purges pending blobs + keeps evaluated text; delete account removes all blobs + auth user).
- **Acceptance Criteria:** `AC-008`, `AC-017`, `AC-029`.
- **Verification Commands:** `deno test --allow-net --allow-env supabase/functions/_tests/lifecycle_action_test.ts`
- **Expected Deliverables:** Tested `lifecycle-action` Edge Function.
- **Estimated Engineering Effort:** 1.0 day
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Passing Deno test output proving physical Storage object deletion + commit SHA.
- **Definition of Done:** All 3 lifecycle actions pass positive & negative tests with verified physical blob deletion.

---

### Task `T-012` — Edge Function `dispatch-push` (FCM HTTP v1 Metadata-Only Sender)
- **Objective:** Implement the server-side FCM HTTP v1 notification dispatcher using Web Crypto RS256 service-account JWT minting with metadata-only payloads and dead-token pruning.
- **Referenced Requirement IDs:** `FR-058`, `FR-059`, `NFR-007`, `NFR-012`, `NFR-018`
- **Referenced Decision IDs:** `DEC-011` (Option A)
- **Referenced Architecture Decisions:** `ADR-009`
- **Dependencies:** `T-010`
- **Prerequisites:** `_shared/` utilities.
- **Entry Criteria:** `T-010` `DONE`.
- **Current-State Context:** No server-side push dispatcher exists.
- **In-Scope Changes:** Create `supabase/functions/dispatch-push/index.ts`, `supabase/functions/_shared/fcm_client.ts` (RS256 JWT → Google OAuth2 access token → FCM HTTP v1 API), and `supabase/functions/_tests/dispatch_push_test.ts` (with mocked HTTP transport asserting metadata-only payloads & `UNREGISTERED` token pruning).
- **Out-of-Scope Changes:** Firebase Console setup (`MAN-007`/`MAN-008`) and Flutter FCM client (`T-030`).
- **Expected Affected Files & Components:** `supabase/functions/_shared/fcm_client.ts`, `supabase/functions/dispatch-push/index.ts`, `supabase/functions/_tests/dispatch_push_test.ts`.
- **Detailed Implementation Instructions:** Verify constant-time `X-Internal-Secret` header against `INTERNAL_DISPATCH_SECRET` (`401` on mismatch). Map each of the 12 `notifications.type` values to static generic Arabic title/body strings (`TECHNICAL_SPECIFICATION.md §9.1`) + opaque `{type, entity_type, entity_id}` data payload — **strip/forbid any PII, student names, URLs, scores, or note text (`NFR-012`)**. If `FIREBASE_SERVICE_ACCOUNT_JSON` is unset (local dev) or FCM returns 5xx/timeout, log warning and return `{status: 'degraded', sent: 0}` with HTTP `200` so callers never fail (`FR-059`). Delete any token returning `UNREGISTERED` or `INVALID_ARGUMENT` from `device_tokens`.
- **Applicable Business Rules:** `RULE-021`
- **Security Requirements:** Covers `THREAT-010`, `THREAT-011`.
- **Migration Requirements:** None.
- **Integration Requirements:** Invoked exclusively by the authoritative `AFTER INSERT ON public.notifications` trigger (`T-008`, `F-006`) — guaranteeing all 12 event types push cleanly with zero double-dispatch.
- **Expected Error Behavior:** Graceful degradation on missing secret or FCM outage; zero workflow breakage.
- **Test Scenarios:** `TS-012` (Payload privacy assertion — 0 PII/URLs; `UNREGISTERED` token pruned; simulated FCM 500 degrades gracefully).
- **Acceptance Criteria:** `AC-030` (server side), `NFR-012`, `NFR-018`.
- **Verification Commands:** `deno test --allow-env supabase/functions/_tests/dispatch_push_test.ts`
- **Expected Deliverables:** Tested `dispatch-push` Edge Function & `fcm_client.ts`.
- **Estimated Engineering Effort:** 1.0 day
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None locally (`MAN-008` needed later in `T-032`).
- **Completion Evidence:** Passing Deno test output asserting metadata-only payloads & graceful degradation + commit SHA.
- **Definition of Done:** `dispatch-push` passes all unit/mock tests with zero PII leakage and non-fatal error handling.

---

### Task `T-013` — Edge Function `retention-sweep`, `pg_cron` Migration (`0007`) & GitHub Actions Ops Workflow
- **Objective:** Implement automated server-side hybrid retention (14d evaluated, 60d unevaluated + day 7/14/45 reminders, 24h orphans), 75% storage warning, `pg_cron` scheduling + log pruning, and GitHub Actions daily keep-alive + weekly encrypted `pg_dump`.
- **Referenced Requirement IDs:** `FR-060`, `FR-063`, `FR-064`, `NFR-013`, `NFR-016`, `BC-001`
- **Referenced Decision IDs:** `DEC-010` (A1, C1), `OQ-002`
- **Referenced Architecture Decisions:** `ADR-010`
- **Dependencies:** `T-011`, `T-012`
- **Prerequisites:** Local Supabase running.
- **Entry Criteria:** `T-011` and `T-012` `DONE`.
- **Current-State Context:** No retention automation, `pg_cron` migration, or ops GitHub workflow exists.
- **In-Scope Changes:** Author `supabase/functions/retention-sweep/index.ts`, `supabase/migrations/0007_pg_cron_schedules.sql` (daily `03:00 UTC` `pg_net` call + weekly `cron.job_run_details` >7d pruner + pruning `upload_intents` >7d and `invite_redeem_attempts` >7d), `.github/workflows/ops-maintenance.yml` (daily `03:30 UTC` keep-alive/fallback + weekly Sun `04:00 UTC` `pg_dump` encrypted via `openssl enc -aes-256-cbc -pbkdf2 -iter 600000 -salt` — matching `DOG-001` & `ADR-010`), and `supabase/functions/_tests/retention_sweep_test.ts`.
- **Out-of-Scope Changes:** Populating production GitHub Secrets (`MAN-010`, `T-032`).
- **Expected Affected Files & Components:** `supabase/functions/retention-sweep/index.ts`, `supabase/migrations/0007_pg_cron_schedules.sql`, `.github/workflows/ops-maintenance.yml`, `supabase/functions/_tests/retention_sweep_test.ts`.
- **Detailed Implementation Instructions:** Enforce constant-time `X-Cron-Secret` check (`THREAT-014`). Process in bounded batches (e.g., 50 blobs/run) to stay safely inside Edge Function 2s CPU / 150s wall-clock limits. On 60-day unevaluated expiry, also revert any linked `recitation_assignments` (if active link & no newer attempt) to `'needs_repeat'` if `parent_submission_id IS NOT NULL` else `'assigned'` (`F-013`). Recompute `ops_heartbeat.cached_storage_bytes` via `service_role` RPC `internal_recompute_storage_bytes()` (`F-011`); if `>= 75%`, insert daily-deduped `storage_quota_warning` notification for `is_operator = true` profiles (which fires `dispatch-push` via the `notifications` trigger — no direct HTTP call!). Preserve 100% of textual evaluations/scores/notes when setting `audio_status = 'expired'`.
- **Applicable Business Rules:** `RULE-019`, `RULE-020`
- **Security Requirements:** Covers `THREAT-014`; encrypted DB backup never prints secrets in workflow logs.
- **Migration Requirements:** `0007_pg_cron_schedules.sql` guarded cleanly so local `supabase db reset` works even if Vault secret isn't populated yet.
- **Integration Requirements:** Invokes `dispatch-push` for day 7/14/45 reminders & 75% operator alert.
- **Expected Error Behavior:** Missing/invalid `X-Cron-Secret` → `401`; single-object deletion error logs and retries next run without aborting batch.
- **Test Scenarios:** `TS-013` (15-day-old evaluated audio purged + text preserved; 61-day unevaluated purged; day 7/14/45 reminders idempotent; 25h orphan purged; 75% warning triggered; bad secret → `401`).
- **Acceptance Criteria:** `AC-031`, `AC-032` (warning threshold), `RISK-002`, `RISK-003`.
- **Verification Commands:** `supabase db reset`; `deno test --allow-net --allow-env supabase/functions/_tests/retention_sweep_test.ts`
- **Expected Deliverables:** `retention-sweep` Edge Function, `0007` migration, `.github/workflows/ops-maintenance.yml`, passing tests.
- **Estimated Engineering Effort:** 1.0–1.5 days
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None locally (`MAN-009`/`MAN-010` in `T-032`).
- **Completion Evidence:** Passing Deno test output + clean `supabase db reset` + valid YAML workflow + commit SHA.
- **Definition of Done:** All retention, reminder, orphan-purge, 75% warning, and auth tests pass locally.

---

### Task `T-014` — Online Domain Entities (Freezed), Repository Contracts & `QuranPortionResolver`
- **Objective:** Define the pure-Dart online domain layer (`lib/domain/entities/online/`, `lib/domain/repositories/online/`, `QuranPortionResolver`, `AudioRetentionFormatter`) with zero cloud/audio SDK imports.
- **Referenced Requirement IDs:** `FR-018`, `FR-019`, `NFR-023`, `NFR-025`
- **Referenced Decision IDs:** `DEC-005`, `DEC-006`, `DEC-007`, `DEC-008`, `DEC-010`
- **Referenced Architecture Decisions:** `ADR-002`, `ADR-005`
- **Dependencies:** `T-005`
- **Prerequisites:** Drift `v11` `QuranReferenceDao` available (`T-005`).
- **Entry Criteria:** `T-005` `DONE`.
- **Current-State Context:** `lib/domain/` contains only offline entities/repos/services.
- **In-Scope Changes:** Create all 10 Freezed entities listed in `TARGET_ARCHITECTURE.md §5` (`OnlineProfile`, `TeacherStudentLink`, `QuranPortion`/`QuranSegment`, `RecitationAssignment`, `RecitationDraft`, `RecitationSubmission`, `RecitationEvaluation`, `TimestampNote`, `OnlineNotification`, `QuotaStatus`); create all 10 abstract repository/gateway interfaces in `lib/domain/repositories/online/`; implement `QuranPortionResolver` (resolves all 4 modes `surah_ayah`, `full_surah`, `page_range`, `juz_quarter` into canonical ordered `1..N` segments + Arabic summary label, and maps segments → intersecting `JuzQuarters` for `FR-053`) and `AudioRetentionFormatter`; add unit tests.
- **Out-of-Scope Changes:** Supabase or audio concrete implementations (`T-015`–`T-022`).
- **Expected Affected Files & Components:** `lib/domain/entities/online/*.dart`, `lib/domain/repositories/online/*.dart`, `lib/domain/services/online/quran_portion_resolver.dart`, `lib/domain/services/online/audio_retention_formatter.dart`, `test/domain/services/online/quran_portion_resolver_test.dart`.
- **Detailed Implementation Instructions:** Enforce `NFR-023` strictly: run a check verifying zero imports of `supabase_flutter`, `google_sign_in`, `firebase_*`, `record`, or `just_audio` anywhere in `lib/domain/`. Run scoped `build_runner` (update `--build-filter` if needed — note `lib/domain/entities/**.freezed.dart` already covers `online/`!).
- **Applicable Business Rules:** `RULE-008`, `RULE-013`, `RULE-019`
- **Security Requirements:** Boundary isolation (`NFR-023`).
- **Migration Requirements:** None.
- **Integration Requirements:** Reuses `QuranUtils` and `GradeUtils` / `RecitationOutcome`.
- **Expected Error Behavior:** Out-of-bounds ayah/page/quarter inputs throw `AppError.validation` with Arabic message.
- **Test Scenarios:** `TS-014` (All 4 selection modes, multi-surah Page 604 → 3 segments, reverse range rejection, quarter-intersection mapper, Arabic countdown strings).
- **Acceptance Criteria:** `AC-009` (resolver logic), `NFR-023`.
- **Verification Commands:** Scoped `build_runner`; `flutter analyze`; `flutter test test/domain/services/online/quran_portion_resolver_test.dart`
- **Expected Deliverables:** Complete pure-Dart online domain contracts & verified `QuranPortionResolver`.
- **Estimated Engineering Effort:** 1.0–1.5 days
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Passing unit tests + `flutter analyze` + import-isolation verification + commit SHA.
- **Definition of Done:** Pure domain layer compiles, passes unit tests, and has zero external SDK imports.

---

### Task `T-015` — Fail-Safe Bootstrap, Google Sign-In v7 Adapter, Guardian Consent & Cloud Account Deletion UI
- **Objective:** Implement fail-safe Supabase initialization in `bootstrap.dart`, native Google Sign-In v7 (`CloudAuthRepository`), first-time online onboarding with minor/guardian consent (`DEC-012`), offline teacher linking, sign-out, and self-service `"حذف حسابي السحابي"`.
- **Referenced Requirement IDs:** `FR-001`, `FR-002`, `FR-003`, `FR-005`, `FR-006`, `FR-007`, `FR-008`, `NFR-007`–`NFR-011`, `NFR-026`–`NFR-028`
- **Referenced Decision IDs:** `DEC-001`, `DEC-002`, `DEC-012`
- **Referenced Architecture Decisions:** `ADR-002`, `ADR-003`
- **Dependencies:** `T-011`, `T-014`
- **Prerequisites:** `T-011` (`delete_cloud_account`) & `T-014` (`CloudAuthRepository`).
- **Entry Criteria:** `T-011`, `T-014` `DONE`.
- **Current-State Context:** `bootstrap.dart` only initializes `NotificationService`; `SetupScreen` only supports offline teacher name entry.
- **In-Scope Changes:** Update `lib/bootstrap.dart` (fail-safe `Supabase.initialize` only when `OnlineConfig.isConfigured`); create `lib/online_providers.dart`; implement `GoogleOAuthAdapter` (`google_sign_in` v7 Credential Manager) & `SupabaseCloudAuthRepo`; update `SetupScreen` to offer Offline Teacher OR Google Sign-In cleanly; create `/online/onboarding` (role choice + Arabic display name + minor/guardian consent checkbox + parent-operated Student Mode guidance), Settings cloud section (link existing offline teacher, activate 2nd role, sign out, `"حذف حسابي السحابي"` destructive confirmation); add unit/widget tests.
- **Out-of-Scope Changes:** `StudentShell` navigation (`T-016`); FCM token registration (`T-030`, expose hook interface here).
- **Expected Affected Files & Components:** `lib/bootstrap.dart`, `lib/online_providers.dart`, `lib/data/remote/supabase_client_factory.dart`, `lib/data/remote/google_oauth_adapter.dart`, `lib/data/remote/supabase_cloud_auth_repo.dart`, `lib/features/auth/screens/setup_screen.dart`, `lib/features/online/auth/**`, `lib/features/settings/screens/settings_screen.dart`, `test/features/online/auth/**`.
- **Detailed Implementation Instructions:** Verify Offline Teacher Mode launches identically when `OnlineConfig.isConfigured == false` OR when offline (`AC-002`). On `"حذف حسابي السحابي"`, call `lifecycle-action` (`delete_cloud_account`), then wipe ONLY `OnlineRecitationDrafts`, `AudioCacheEntries`, and `Users.cloudUserId`/`Students.cloudStudentId`/`cloudLinkId` — assert local `Students`/`Sessions`/`Groups` rows remain 100% untouched (`AC-029`). Strictly follow `docs/DESIGN_SPEC.md`.
- **Applicable Business Rules:** `RULE-001`, `RULE-002`, `RULE-022`, `RULE-023`
- **Security Requirements:** Covers `THREAT-010`, `THREAT-012`.
- **Migration Requirements:** None.
- **Integration Requirements:** Preserves existing `authStateProvider` & `isLoggedInProvider` for offline teacher tests.
- **Expected Error Behavior:** Cancelled Google picker, offline login attempt, or misconfigured build shows localized Arabic banner without crashing.
- **Test Scenarios:** `TS-015` (Offline boot without config; mock Google Sign-In → onboarding → guardian consent validation; sign-out preserves local DB; account deletion preserves local teacher DB).
- **Acceptance Criteria:** `AC-002`, `AC-003`, `AC-029`, `AC-033`.
- **Verification Commands:** `flutter analyze`; `flutter test test/features/online/auth/ test/app_smoke_test.dart`
- **Expected Deliverables:** Cloud auth repo, onboarding & account deletion screens, passing tests.
- **Estimated Engineering Effort:** 1.5 days
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** `MAN-011` (approve Arabic privacy/consent copy; `MAN-004`–`MAN-006` needed only for physical-device OAuth check).
- **Completion Evidence:** Passing widget/unit tests + offline boot verification + commit SHA.
- **Definition of Done:** Offline mode 100% unaffected, Google Sign-In v7 & guardian consent wired, account deletion preserves local SQLite.

---

### Task `T-016` — Dual-Role Mode Switcher, Isolated `StudentShell` & Extended `AppRouter`
- **Objective:** Implement the isolated 4-tab `StudentShell` (`/student/*`), persistent `appModeProvider`, Dual-Role Mode Switcher UI, and role-safe `go_router` redirects while preserving existing teacher routes intact.
- **Referenced Requirement IDs:** `FR-003`, `FR-004`, `BC-002`, `BC-003`, `NFR-026`, `NFR-028`
- **Referenced Decision IDs:** `DEC-002` (Option B)
- **Referenced Architecture Decisions:** `ADR-002`
- **Dependencies:** `T-015`
- **Prerequisites:** `CloudAuthRepository` & `OnlineProfile` providers (`T-015`).
- **Entry Criteria:** `T-015` `DONE`.
- **Current-State Context:** `AppRouter` (`lib/core/router/app_router.dart`) has only teacher routes inside `AppShell`.
- **In-Scope Changes:** Create `lib/core/widgets/student_shell.dart` (4 Arabic RTL tabs per `DESIGN_SPEC.md`: `الرئيسية`, `المهام`, `تسميعاتي`, `حسابي`), `lib/core/widgets/mode_switcher_bar.dart` (distinct brand green `#1B5E4A` for Teacher vs. warm gold `#96731A`/`#FBF3DD` for Student), `appModeProvider` persisted in `SharedPreferences`; extend `lib/core/router/app_router.dart` with `/student/*` and `/online/*` routes + safe startup redirects (`TARGET_ARCHITECTURE.md §7`); wire switcher entry points in `MoreScreen` & `StudentProfileScreen`; add router & shell tests.
- **Out-of-Scope Changes:** Screen business logic inside Inbox/Assignments/Recording (`T-017`–`T-026` — mount clean placeholder/loading routes if needed until populated).
- **Expected Affected Files & Components:** `lib/core/widgets/student_shell.dart`, `lib/core/widgets/mode_switcher_bar.dart`, `lib/core/router/app_router.dart`, `lib/features/more/screens/more_screen.dart`, `lib/features/online/auth/providers/app_mode_provider.dart`, `test/core/widgets/student_shell_test.dart`, `test/core/router/app_router_mode_test.dart`.
- **Detailed Implementation Instructions:** Verify existing `test/core/widgets/app_shell_test.dart` and all teacher screen tests continue passing without modification. Switching modes MUST invalidate transient role-specific providers so Teacher and Student UI state never leak across modes (`FR-004`). Touch targets `>= 44 px` (`DESIGN_SPEC.md §3`).
- **Applicable Business Rules:** `RULE-002`, `RULE-003`
- **Security Requirements:** Client mode switcher is UX-only; server enforces authorization independently (`ADR-002`).
- **Migration Requirements:** None.
- **Integration Requirements:** Existing deep links and offline teacher startup `/` remain untouched.
- **Expected Error Behavior:** Accessing `/student/*` without `isStudent` redirects cleanly to role activation screen.
- **Test Scenarios:** `TS-016` (Offline startup → `/`; Dual-role toggle `/` ↔ `/student`; state reset on switch; RTL layout & 44px tap targets).
- **Acceptance Criteria:** `AC-004` (UI isolation), `AC-033`.
- **Verification Commands:** `flutter analyze`; `flutter test test/core/widgets/ test/core/router/`
- **Expected Deliverables:** `StudentShell`, `ModeSwitcherBar`, extended `AppRouter`, passing tests.
- **Estimated Engineering Effort:** 1.0 day
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Passing shell/router tests + existing `app_shell_test.dart` PASS + commit SHA.
- **Definition of Done:** Teacher & Student shells are visually distinct, RTL-compliant, state-isolated, and zero teacher routes regressed.

---

### Task `T-017` — Teacher–Student Invite Code, Connection Approval, 1-to-1 Local Linking & Soft Termination
- **Objective:** Implement the full teacher–student relationship workflow: revocable invite code sharing, student code lookup & request, teacher approve/reject with mandatory 1-to-1 local student link/create sheet, reconnection reuse, and soft termination.
- **Referenced Requirement IDs:** `FR-009`–`FR-016`, `NFR-006`, `NFR-026`, `NFR-027`
- **Referenced Decision IDs:** `DEC-003` (A1, B2), `DEC-004` (A1, B1)
- **Referenced Architecture Decisions:** `ADR-004`, `ADR-008`
- **Dependencies:** `T-008`, `T-011`, `T-016`
- **Prerequisites:** `rpc_generate_invite_code`, `rpc_lookup_invite_code`, `rpc_redeem_invite_code`, `rpc_respond_connection_request`, `rpc_cancel_connection_request`, `lifecycle-action: terminate_link`, Drift `v11` `Students.cloudStudentId`.
- **Entry Criteria:** `T-008`, `T-011`, `T-016` `DONE`.
- **Current-State Context:** Local `Students` exist; no cloud relationship UI or repository exists.
- **In-Scope Changes:** Implement `SupabaseRelationshipRepo`; build Teacher screens (`/online/teacher/students`: Invite Code card with copy/share/revoke, Pending Requests tab, Active Connected Students tab, **Local Student Link Sheet** offering existing unlinked local students or pre-filled "Create New Local Student", plus reconnection auto-suggestion if `Students.cloudStudentId` already matches returning student); build Student Connection card on `/student` & `/student/profile` (enter 8-char code, teacher name preview, pending cancel, active teacher view, terminate confirmation); add unit/widget tests.
- **Out-of-Scope Changes:** Assignments (`T-018`) and submissions (`T-022`).
- **Expected Affected Files & Components:** `lib/data/remote/supabase_relationship_repo.dart`, `lib/features/online/relationships/**`, `lib/data/local/database/daos/student_dao.dart` (lookup by `cloudStudentId` & unlinked list), `test/features/online/relationships/**`.
- **Detailed Implementation Instructions:** Enforce explicit local student selection on approval — teacher cannot complete approval without linking to an unlinked local `Student` or creating a new one (`RULE-006`). Never upload local student `phone`/`address`/`parentPhone` to cloud (`NFR-009`). On soft termination, show clear Arabic warning that pending unevaluated audio will be deleted while published text evaluations remain read-only (`RULE-007`).
- **Applicable Business Rules:** `RULE-003`–`RULE-007`, `RULE-022`
- **Security Requirements:** Surfaces server `SELF_LINK_FORBIDDEN`, `RATE_LIMITED`, and `ACTIVE_LINK_EXISTS` in clear Arabic (`NFR-027`).
- **Migration Requirements:** Uses Drift `v11` `Students.cloudStudentId` & `cloudLinkId`.
- **Integration Requirements:** New local students created during approval appear immediately in existing `/students` list.
- **Expected Error Behavior:** Invalid/revoked code, self-code, rate-limit, and duplicate local link produce clear Arabic messages.
- **Test Scenarios:** `TS-017` (Generate/revoke code, redeem, self-link error, approve + link existing vs create new, duplicate local link blocked, reconnect reuses local student, terminate confirmation).
- **Acceptance Criteria:** `AC-005`, `AC-006`, `AC-007`, `AC-008`.
- **Verification Commands:** `flutter analyze`; `flutter test test/features/online/relationships/`
- **Expected Deliverables:** `SupabaseRelationshipRepo`, Teacher & Student relationship screens, passing tests.
- **Estimated Engineering Effort:** 1.5 days
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Passing widget & repository tests + commit SHA.
- **Definition of Done:** Full invite/approve/link/reconnect/terminate lifecycle passes all automated tests with zero PII uploaded.

---

### Task `T-018` — Shared 4-Mode Quran Portion Picker & Teacher-Assigned Recitation Tasks
- **Objective:** Build the reusable 4-mode Quran Portion Picker (Surah/Ayah, Full Surah, Madinah 604-Page Range, 240 Juz/Quarter Range) and the complete Teacher-Assigned Recitation Tasks feature (Teacher create/edit/cancel + Student Assigned Tasks list with one-tap "ابدأ التسميع").
- **Referenced Requirement IDs:** `FR-018`, `FR-019`, `FR-020`, `FR-021`, `FR-022`, `NFR-020`, `NFR-026`
- **Referenced Decision IDs:** `DEC-005` (A2, B2)
- **Referenced Architecture Decisions:** `ADR-005`
- **Dependencies:** `T-014`, `T-017`
- **Prerequisites:** `QuranPortionResolver` (`T-014`), `rpc_upsert_assignment` / `rpc_cancel_assignment` (`T-008`), active relationships (`T-017`).
- **Entry Criteria:** `T-014`, `T-017` `DONE`.
- **Current-State Context:** Existing `SurahDropdown`/`JuzDropdown` cover basic offline forms; no 4-mode picker or assignments module exists.
- **In-Scope Changes:** Build `lib/features/online/portion_picker/quran_portion_picker.dart` (4 clean tabs, live Arabic summary preview of resolved multi-surah segments, Recitation Type toggle `حفظ جديد`/`مراجعة`, optional notes); implement `SupabaseAssignmentRepo` (paginated 20/page); build Teacher Assignment list & create/edit sheet (`/online/teacher/assignments`); build Student **"المهام المطلوبة"** tab (`/student/assignments`) with status badges (`مطلوب`, `تم التسليم`, `يُعاد`, `مكتمل`, `ملغي`), due date, and one-tap **"ابدأ التسميع"** navigating to `/student/record` pre-filled with `assignmentId` & `QuranPortion`; add unit/widget tests.
- **Out-of-Scope Changes:** Audio recording screen implementation (`T-021`).
- **Expected Affected Files & Components:** `lib/features/online/portion_picker/**`, `lib/data/remote/supabase_assignment_repo.dart`, `lib/features/online/assignments/**`, `test/features/online/portion_picker/**`, `test/features/online/assignments/**`.
- **Detailed Implementation Instructions:** Reuse `SurahDropdown`, `JuzDropdown`, `StatusBadge`, and `AppColors` tokens from `docs/DESIGN_SPEC.md`. Validate ranges locally via `QuranPortionResolver` before submitting to `rpc_upsert_assignment`. Only allow teacher editing while `status == 'assigned'`.
- **Applicable Business Rules:** `RULE-008`, `RULE-012`
- **Security Requirements:** Assignments restricted to active linked students only (server-enforced).
- **Migration Requirements:** None.
- **Integration Requirements:** One-tap "ابدأ التسميع" passes typed route extra (`QuranPortion`, `assignmentId`) to recorder route.
- **Expected Error Behavior:** Invalid ranges or cancelled/ended link show localized Arabic messages.
- **Test Scenarios:** `TS-018` (4-mode picker multi-surah resolution, teacher create/edit/cancel, student list pagination & one-tap launch).
- **Acceptance Criteria:** `AC-009`, `AC-010`, `AC-011`, `AC-033`.
- **Verification Commands:** `flutter analyze`; `flutter test test/features/online/portion_picker/ test/features/online/assignments/`
- **Expected Deliverables:** Shared 4-mode picker, `SupabaseAssignmentRepo`, Teacher & Student assignment screens, tests.
- **Estimated Engineering Effort:** 1.5 days
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Passing widget/unit tests across all 4 picker modes and assignment statuses + commit SHA.
- **Definition of Done:** Teachers can assign/edit/cancel tasks using all 4 Quran portion modes and students can launch pre-filled recitations.


---

## 4. Executable Task Specifications — Phase 4 through Phase 7

---

### Task `T-019` — Android Permissions, `record` Audio Gateway, Interruption Handling & Physical-Device Tajweed Gate (`AC-015`)
- **Objective:** Declare required Android permissions, implement `RecordAudioRecorderGateway` (AAC-LC mono `.m4a`, `audio_session` interruption handling, low-storage pre-check, 15-min auto-stop), and execute the mandatory physical-device 32 vs. 48 kbps Tajweed listening gate (`AC-015`).
- **Referenced Requirement IDs:** `FR-023`, `FR-024`, `FR-027`, `FR-028`, `NFR-010`, `NFR-019`, `NFR-022`, `BC-005`
- **Referenced Decision IDs:** `DEC-006` (A1, B2), `OQ-003`
- **Referenced Architecture Decisions:** `ADR-006`
- **Dependencies:** `T-003`, `T-014`
- **Prerequisites:** `MAN-002` (≥2 physical Android devices) & `MAN-003` (owner/teacher Tajweed listening sign-off).
- **Entry Criteria:** `T-003`, `T-014` `DONE`. (Code & unit tests can execute first; final sign-off of `T-019` requires `MAN-002` + `MAN-003`.)
- **Current-State Context:** `AndroidManifest.xml` declares only `POST_NOTIFICATIONS` and `RECEIVE_BOOT_COMPLETED`; no audio recording code exists.
- **In-Scope Changes:** Add `INTERNET`, `ACCESS_NETWORK_STATE`, and `RECORD_AUDIO` to `android/app/src/main/AndroidManifest.xml`; add a zero-dependency ~15-line Kotlin `MethodChannel` (`com.samma3ly.app/storage`, using Android `StatFs(filesDir.path).availableBytes`) in `android/app/src/main/kotlin/com/samma3ly/app/MainActivity.kt` (`F-014`); implement `lib/data/audio/record_audio_recorder_gateway.dart` & `device_storage_checker.dart` (permission flow via `permission_handler`, ≥20 MB disk headroom check, AAC-LC mono `.m4a` configurable bitrate/sample rate, amplitude stream, pause/resume, 14:00 warning + 15:00 hard auto-stop, `audio_session` call-interruption & lifecycle safe pause/finalize, atomic `.tmp.m4a → .m4a` rename); write unit tests with fake gateway; execute `AC-015` physical-device listening test on ≥2 devices and lock default `AUDIO_BITRATE_BPS`.
- **Out-of-Scope Changes:** Recorder UI screen (`T-021`); audio playback (`T-020`).
- **Expected Affected Files & Components:** `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/kotlin/com/samma3ly/app/MainActivity.kt`, `lib/data/audio/record_audio_recorder_gateway.dart`, `lib/data/audio/device_storage_checker.dart`, `test/data/audio/record_audio_recorder_gateway_test.dart`.
- **Detailed Implementation Instructions:** Configure `RecordConfig` per `TECHNICAL_SPECIFICATION.md §4.1` (`autoGain: false`, `echoCancel: false`, `noiseSuppress: false` so Tajweed *ghunnah*/*madd*/*huruf* aren't clipped). On interruption (`AudioInterruptionEvent`) or `AppLifecycleState.paused`/`detached`, cleanly pause or stop & finalize `.m4a` `moov` atom. Conduct the standardized 2-minute Arabic Tajweed passage comparison (`32 kbps/24k`, `32 kbps/44.1k`, `48 kbps/44.1k`) on ≥2 physical Android devices and record exact file sizes & owner verdict (`MAN-003`).
- **Applicable Business Rules:** `RULE-009`
- **Security Requirements:** Runtime `RECORD_AUDIO` requested strictly on user record action, never at startup (`NFR-010`).
- **Migration Requirements:** None.
- **Integration Requirements:** Wired into `online_providers.dart`.
- **Expected Error Behavior:** Denied/permanently-denied mic permission, <20 MB free space, <2s empty tap, or >10 MB file returns typed `AppError.audio` with clear Arabic guidance.
- **Test Scenarios:** `TS-019` (Unit tests for 15m auto-stop, <2s reject, >10MB reject, low-storage block, interruption finalize + Manual/Real-Device `AC-015` listening gate).
- **Acceptance Criteria:** `AC-012`, `AC-013` (interruption/storage), `AC-014` (15m auto-stop), **`AC-015` (Real-Device Tajweed Listening Gate PASS, <= 1.6 MB / 4 min)**.
- **Verification Commands:** `flutter analyze`; `flutter test test/data/audio/`; physical-device listening log recorded in `IMPLEMENTATION_EXECUTION_TRACKER.md`.
- **Expected Deliverables:** Android permissions, `RecordAudioRecorderGateway`, unit tests, signed-off `AC-015` bitrate lock.
- **Estimated Engineering Effort:** 1.5 days
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** `MAN-002`, `MAN-003`
- **Completion Evidence:** Passing unit tests + `AC-015` measurement table (2 devices, file sizes, seek checks, owner bitrate sign-off) + commit SHA.
- **Definition of Done:** Gateway passes automated tests AND real-device `AC-015` Tajweed gate is explicitly signed off.

---

### Task `T-020` — `just_audio` Playback Gateway, 150 MB LRU `AudioCacheRepository` & "Save Copy to Device"
- **Objective:** Implement seekable `.m4a` audio playback (`0.75×`–`1.5×`, ±5s skip, millisecond seeking within ±0.5s), bounded 150 MB LRU local audio cache (`AudioCacheEntries`), 0-egress local-first resolution, and explicit "Save copy to device" with privacy notice.
- **Referenced Requirement IDs:** `FR-025`, `FR-040`, `FR-041`, `FR-048`, `FR-061`, `NFR-019`, `NFR-021`
- **Referenced Decision IDs:** `DEC-010` (B1), `OQ-004`
- **Referenced Architecture Decisions:** `ADR-006`
- **Dependencies:** `T-005`, `T-010`, `T-014`
- **Prerequisites:** Drift `v11` `AudioCacheDao` (`T-005`), Edge Function `get-audio-url` (`T-010`).
- **Entry Criteria:** `T-005`, `T-010`, `T-014` `DONE`.
- **Current-State Context:** No audio playback or cache layer exists.
- **In-Scope Changes:** Implement `lib/data/audio/just_audio_player_gateway.dart` (integrating `audio_session` focus handling, speed `0.75×`/`1.0×`/`1.25×`/`1.5×`, position/buffered/playing streams, `seek(Duration)`), `lib/data/audio/lru_audio_cache_repository_impl.dart` (checks `AudioCacheEntries` scoped by `ownerCloudUserId` first → 0 egress; fetches 10m signed URL from `get-audio-url` only on cache miss; atomic `.part → .m4a` download; enforces **150 MB LRU eviction** never evicting active playback file; supports promoting student's local uploaded file directly into cache), and `saveAudioCopyToDevice` helper via `share_plus` after privacy dialog; add unit tests.
- **Out-of-Scope Changes:** Evaluation/Student player UI screens (`T-025`, `T-026`).
- **Expected Affected Files & Components:** `lib/data/audio/just_audio_player_gateway.dart`, `lib/data/audio/lru_audio_cache_repository_impl.dart`, `lib/data/audio/audio_export_helper.dart`, `test/data/audio/lru_audio_cache_repository_test.dart`.
- **Detailed Implementation Instructions:** Verify LRU eviction deterministically removes oldest `lastAccessedAt` entries when `totalBytes + newBytes > 157,286,400`, skips `currentlyPlayingSubmissionId`, and deletes underlying files on disk. Clearing cache on sign-out removes only that `ownerCloudUserId`'s entries (`THREAT-012`).
- **Applicable Business Rules:** `RULE-019`
- **Security Requirements:** Signed URLs kept in memory only (never logged or written to disk/DB); cache scoped by `ownerCloudUserId`.
- **Migration Requirements:** Uses Drift `v11` `AudioCacheEntries`.
- **Integration Requirements:** Shared by Student Preview, Teacher Review Player, and Student Feedback Player.
- **Expected Error Behavior:** `410 AUDIO_EXPIRED` surfaces `AppError.audioExpired`; offline cache miss shows clear Arabic offline message.
- **Test Scenarios:** `TS-020` (Cache hit = 0 network calls; cache miss downloads & caches; 150 MB LRU evicts oldest untouched entry; active file protected from eviction; cross-account isolation).
- **Acceptance Criteria:** `AC-020`, `AC-021` (seek accuracy <= ±0.5s), `AC-031` (Save copy).
- **Verification Commands:** `flutter analyze`; `flutter test test/data/audio/lru_audio_cache_repository_test.dart`
- **Expected Deliverables:** `JustAudioPlayerGateway`, `LruAudioCacheRepositoryImpl`, export helper, passing tests.
- **Estimated Engineering Effort:** 1.0–1.5 days
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Passing LRU & cache-first tests proving 0 repeat egress + commit SHA.
- **Definition of Done:** Cache-first playback, 150 MB LRU eviction, and safe export work cleanly and pass all tests.

---

### Task `T-021` — Student Offline Recording Drafts, Preview & Recorder Screen
- **Objective:** Build the Student Recorder & Local Drafts experience: first-time Arabic recording/retention privacy notice, portion confirmation (from assignment, retake, or ad-hoc 4-mode picker), live waveform/timer recording, preview/seek/re-record/delete, and offline draft persistence across app restarts.
- **Referenced Requirement IDs:** `FR-022`, `FR-023`–`FR-028`, `NFR-010`, `NFR-014`, `NFR-026`–`NFR-028`, `BC-004`
- **Referenced Decision IDs:** `DEC-005`, `DEC-006`, `DEC-007`, `DEC-012`
- **Referenced Architecture Decisions:** `ADR-006`
- **Dependencies:** `T-005`, `T-018`, `T-019`, `T-020`
- **Prerequisites:** `RecitationDraftDao`, 4-mode picker, recorder & player gateways; `MAN-011` Arabic notice copy approved.
- **Entry Criteria:** `T-005`, `T-018`, `T-019`, `T-020` `DONE`.
- **Current-State Context:** `/student/record` route mounted in `T-016` needs full UI & draft persistence.
- **In-Scope Changes:** Implement `LocalRecitationDraftRepo` (over Drift `OnlineRecitationDrafts`), build `StudentRecorderScreen` (`/student/record`: first-time privacy consent card, mic permission rationale + Settings deep-link, Start/Pause/Resume/Stop controls with ≥44px touch targets & Arabic semantic labels, live duration + amplitude bars + 14:00 warning, pre-submission preview player with seek, Re-record confirmation, Delete draft purging `.m4a` file, Save Draft offline), and Drafts section on Student Home (`/student`); add widget & repo tests.
- **Out-of-Scope Changes:** Cloud audio upload transfer (`T-022`, `T-023`).
- **Expected Affected Files & Components:** `lib/data/repositories/online/local_recitation_draft_repo.dart`, `lib/features/online/recording/**`, `test/features/online/recording/**`.
- **Detailed Implementation Instructions:** Generate a fresh UUIDv4 `clientSubmissionId` per draft upon save (`FR-031`). Ensure drafts survive app restart & Airplane Mode (`FR-026`). Strictly match `docs/DESIGN_SPEC.md` (`#FAF8F3`, `#1B5E4A`, `Cairo`/`Reem Kufi`, custom SVG icons).
- **Applicable Business Rules:** `RULE-009`, `RULE-011`, `RULE-022`
- **Security Requirements:** Drafts filtered by `ownerCloudUserId` (`THREAT-012`); first-recording privacy notice persisted (`NFR-010`).
- **Migration Requirements:** Uses Drift `v11` `OnlineRecitationDrafts`.
- **Integration Requirements:** Accepts optional pre-filled `assignmentId`, `parentSubmissionId`, `attemptNumber`, `QuranPortion` from `T-018` / `T-023`.
- **Expected Error Behavior:** Low storage, mic denied, <2s or >10MB recording displays recoverable Arabic dialog.
- **Test Scenarios:** `TS-021` (First-time privacy gate, mic denied recovery, draft save/reload across DB reopen, re-record overwrites old `.m4a`, delete removes `.m4a`, offline Airplane Mode draft flow).
- **Acceptance Criteria:** `AC-012`, `AC-013`, `AC-014`, `AC-033`.
- **Verification Commands:** `flutter analyze`; `flutter test test/features/online/recording/`
- **Expected Deliverables:** `LocalRecitationDraftRepo`, `StudentRecorderScreen`, drafts list, passing tests.
- **Estimated Engineering Effort:** 1.5 days
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** `MAN-011` (Arabic notice copy sign-off)
- **Completion Evidence:** Passing widget/repo tests verifying draft persistence & file cleanup + commit SHA.
- **Definition of Done:** Students can record, preview, re-record, delete, and persist offline drafts reliably with full RTL/design compliance.

---

### Task `T-022` — `ResumableAudioUploader` (Direct PUT + TUS > 6 MB) & `SubmissionUploadOrchestrator`
- **Objective:** Implement the reliable client-side two-phase upload engine supporting streaming progress, safe mid-flight cancellation, TUS chunked resumability for >6 MB files, retry after network drop, idempotent `client_submission_id` finalization, and local cache promotion.
- **Referenced Requirement IDs:** `FR-030`, `FR-031`, `FR-032`, `FR-062`, `FR-063`, `NFR-015`, `NFR-016`, `NFR-017`
- **Referenced Decision IDs:** `DEC-007`, `DEC-010`, `OQ-004`
- **Referenced Architecture Decisions:** `ADR-007`
- **Dependencies:** `T-010`, `T-020`, `T-021`
- **Prerequisites:** `initiate-upload` & `finalize-submission` Edge Functions (`T-010`), `LocalRecitationDraftRepo` (`T-021`), `AudioCacheRepository` (`T-020`).
- **Entry Criteria:** `T-010`, `T-020`, `T-021` `DONE`.
- **Current-State Context:** Drafts exist locally; no upload transfer or orchestrator exists.
- **In-Scope Changes:** Implement `lib/data/remote/resumable_audio_uploader.dart` (streaming HTTP PUT for `<= 6 MB` + Supabase Signed Resumable TUS `/storage/v1/upload/resumable/sign` 2 MB chunk uploader for `> 6 MB` persisting `tusUploadUrl` in `OnlineRecitationDrafts`), `lib/data/remote/supabase_submission_repo.dart`, and `lib/domain/services/online/submission_upload_orchestrator.dart` (state transitions `draft → uploading → submitted | upload_failed | draft(on cancel)`, promoting submitted local `.m4a` directly into `AudioCacheEntries` for 0-egress self-replay); add exhaustive unit/integration tests with simulated mid-stream disconnect & dropped finalize response.
- **Out-of-Scope Changes:** Student UI screens (`T-023`).
- **Expected Affected Files & Components:** `lib/data/remote/resumable_audio_uploader.dart`, `lib/data/remote/supabase_submission_repo.dart`, `lib/domain/services/online/submission_upload_orchestrator.dart`, `test/domain/services/online/submission_upload_orchestrator_test.dart`.
- **Detailed Implementation Instructions:** Never mark local draft as submitted until `finalize-submission` returns `201` (or `initiate-upload` returns `already_finalized: true`). On cancel, close HTTP client immediately and revert status to `draft` preserving `.m4a`. Map `429 QUOTA_*` and `503 STORAGE_CIRCUIT_BREAKER` into distinct localized `AppError` variants without losing the local draft.
- **Applicable Business Rules:** `RULE-010`, `RULE-020`
- **Security Requirements:** Zero plaintext secrets; sends user JWT + signed upload token over HTTPS only (`NFR-008`).
- **Migration Requirements:** Uses `OnlineRecitationDrafts.tusUploadUrl`.
- **Integration Requirements:** Promotes local `.m4a` to `AudioCacheRepository` on `submitted` confirmation.
- **Expected Error Behavior:** Mid-upload disconnect transitions to `upload_failed` (never `submitted`); retry reuses same `client_submission_id` and `tusUploadUrl`.
- **Test Scenarios:** `TS-022` (≤6 MB direct upload progress; >6 MB TUS chunk resume; cancel reverts to `draft`; disconnect → `upload_failed` → retry succeeds once with 0 duplicates; dropped finalize response recovered via `already_finalized`; 429/503 keep draft intact).
- **Acceptance Criteria:** `AC-016`, `AC-032` (client handling of quotas & 90% circuit breaker).
- **Verification Commands:** `flutter analyze`; `flutter test test/domain/services/online/submission_upload_orchestrator_test.dart`
- **Expected Deliverables:** `ResumableAudioUploader`, `SupabaseSubmissionRepo`, `SubmissionUploadOrchestrator`, passing tests.
- **Estimated Engineering Effort:** 1.5 days
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Passing orchestrator & TUS resume/cancel/idempotency tests + commit SHA.
- **Definition of Done:** Upload progress, cancel, TUS resume, idempotency, and quota/circuit-breaker handling all pass automated tests.

---

### Task `T-023` — Student Pre-Submission Summary, Paginated History, Withdrawal & One-Tap Linked Retake
- **Objective:** Build the Student submission review & history UI: pre-submission confirmation screen, live upload progress/cancel/retry bar, paginated Submission History (`/student/submissions`), unreviewed withdrawal action, and one-tap `"إعادة التسميع"` retake launcher after `يُعاد`.
- **Referenced Requirement IDs:** `FR-029`, `FR-030`, `FR-033`, `FR-034`, `FR-035`, `NFR-020`, `NFR-026`, `NFR-027`
- **Referenced Decision IDs:** `DEC-007` (A1, B1)
- **Referenced Architecture Decisions:** `ADR-007`, `ADR-008`
- **Dependencies:** `T-011`, `T-022`
- **Prerequisites:** `SubmissionUploadOrchestrator` (`T-022`), `lifecycle-action: withdraw_submission` (`T-011`).
- **Entry Criteria:** `T-011`, `T-022` `DONE`.
- **Current-State Context:** Student shell tab `/student/submissions` mounted in `T-016`.
- **In-Scope Changes:** Build `SubmissionSummaryScreen` (teacher name, portion, recitation type, duration/size, notes, Submit + progress/cancel/retry), `StudentSubmissionsScreen` (paginated 20/page combining local drafts/`upload_failed` + cloud submissions with Arabic status chips, attempt badges `المحاولة ٢`, outcome badges `اجتاز`/`يُعاد`, Withdraw button shown ONLY when `status == 'submitted'` with confirmation, and prominent one-tap **"إعادة التسميع"** button on `يُعاد` submissions launching `/student/record` with pre-filled `QuranPortion`, `parentSubmissionId`, `attemptNumber + 1`, and inherited `assignmentId`); add widget tests.
- **Out-of-Scope Changes:** Student published evaluation & timestamp playback screen (`T-026`).
- **Expected Affected Files & Components:** `lib/features/online/submissions/**`, `test/features/online/submissions/**`.
- **Detailed Implementation Instructions:** Handle server `409 ALREADY_IN_REVIEW` gracefully if teacher opened the submission between screen load and Withdraw tap (refresh list and show Arabic notice *"بدأ المعلم تقييم هذا التسميع ولا يمكن سحبه"*). Ensure double-tap on Submit button is debounced and shares the draft's `clientSubmissionId`.
- **Applicable Business Rules:** `RULE-010`, `RULE-011`, `RULE-012`
- **Security Requirements:** Relies on server `lifecycle-action` for withdrawal lock (`THREAT-005`).
- **Migration Requirements:** None.
- **Integration Requirements:** Retakes inherit `assignmentId` (`DEC-005` + `DEC-007`).
- **Expected Error Behavior:** Network outage, quota exceeded, circuit breaker, or `409` displays actionable Arabic error banner.
- **Test Scenarios:** `TS-023` (Summary → upload progress → cancel/retry; paginated history 20/page; withdraw `submitted` succeeds; withdraw race `409` handled; one-tap retake pre-fills portion, `parentSubmissionId`, `attemptNumber = 2`, `assignmentId`).
- **Acceptance Criteria:** `AC-016`, `AC-017`, `AC-018`, `AC-033`.
- **Verification Commands:** `flutter analyze`; `flutter test test/features/online/submissions/`
- **Expected Deliverables:** Summary, History, Withdraw & Retake UI + passing widget tests.
- **Estimated Engineering Effort:** 1.0–1.5 days
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Passing widget tests across all submission statuses, withdraw race, and retake linkage + commit SHA.
- **Definition of Done:** Full student submission/history/withdraw/retake UX works cleanly with RTL & pagination compliance.

---

### Task `T-024` — Asynchronous Paginated Teacher Recitation Inbox & Filters
- **Objective:** Build the Teacher Online Recitation Inbox (`/online/teacher/inbox`) with Dashboard entry card, status/student/recitation-type filters, cursor/offset pagination (20/page), expiry countdowns, and automatic `in_review` transition on open.
- **Referenced Requirement IDs:** `FR-036`, `FR-037`, `FR-038`, `FR-039`, `NFR-020`, `NFR-026`
- **Referenced Decision IDs:** `DEC-004`, `DEC-005`, `DEC-008`, `DEC-010`
- **Referenced Architecture Decisions:** `ADR-002`, `ADR-008`
- **Dependencies:** `T-017`, `T-022`
- **Prerequisites:** `SupabaseSubmissionRepo` (`T-022`), `rpc_start_submission_review` (`T-008`), local student linking (`T-017`).
- **Entry Criteria:** `T-017`, `T-022` `DONE`.
- **Current-State Context:** Existing `DashboardScreen` is 100% offline.
- **In-Scope Changes:** Add `TeacherInboxScreen` (`/online/teacher/inbox`) with filter tabs (`بانتظار التقييم`, `مسودة تقييم`, `تم التقييم`), student dropdown filter, recitation-type filter (`الكل`/`حفظ جديد`/`مراجعة`), pull-to-refresh, 20/page pagination; render Inbox Cards showing student online name (+ linked local name if different), Quran portion, recitation type, assignment badge, attempt number, submitted timestamp, duration, Arabic expiry countdown (`AudioRetentionFormatter`), and status badge; add opt-in **"صندوق التسميع الأونلاين"** card on `DashboardScreen` (hidden completely in Offline Teacher Mode!); add widget tests.
- **Out-of-Scope Changes:** Audio player & evaluation form inside submission detail (`T-025`).
- **Expected Affected Files & Components:** `lib/features/online/teacher_inbox/**`, `lib/features/dashboard/screens/dashboard_screen.dart` (conditional online card only), `test/features/online/teacher_inbox/**`.
- **Detailed Implementation Instructions:** Verify existing `test/features/dashboard/dashboard_screen_test.dart` remains 100% passing (offline mode renders zero online cards). Tapping an unreviewed submission triggers `rpc_start_submission_review` cleanly before opening evaluation workspace.
- **Applicable Business Rules:** `RULE-011`, `RULE-014`, `RULE-019`
- **Security Requirements:** Queries strictly RLS-scoped to `teacher_id = auth.uid()`.
- **Migration Requirements:** None.
- **Integration Requirements:** Resolves local student display name via `Students.cloudStudentId`.
- **Expected Error Behavior:** Offline or Supabase pause shows clear Arabic retry state without affecting offline Dashboard.
- **Test Scenarios:** `TS-024` (Offline dashboard hides online card; online inbox displays all required metadata; status/student/type filters & pagination work).
- **Acceptance Criteria:** `AC-019`, `AC-002` (offline dashboard unchanged), `AC-033`.
- **Verification Commands:** `flutter analyze`; `flutter test test/features/online/teacher_inbox/ test/features/dashboard/dashboard_screen_test.dart`
- **Expected Deliverables:** `TeacherInboxScreen`, conditional Dashboard card, passing tests.
- **Estimated Engineering Effort:** 1.0 day
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Passing inbox + existing dashboard tests + commit SHA.
- **Definition of Done:** Teacher inbox paginates, filters, shows all metadata/expiry countdowns, and leaves Offline Dashboard untouched.

---

### Task `T-025` — Teacher Audio Review, Timestamped Notes Editor, 4-Criteria/Outcome Drafts & Publish/Edit UI
- **Objective:** Build the Teacher Evaluation Workspace (`/online/teacher/submissions/:id`): cached audio playback (`0.75×`–`1.5×`, ±5s skip), one-tap timestamped note capture (optional Ayah & category), optional 4-criteria (`0.0–10.0`) scores using `ScoreField`/`GradeUtils`, mandatory `اجتاز`/`يُعاد`, draft save/resume, idempotent Publish, and transparent Post-Publication Edit (`"تم التعديل"`).
- **Referenced Requirement IDs:** `FR-039`–`FR-046`, `NFR-014`, `NFR-019`, `NFR-021`, `NFR-026`, `NFR-028`
- **Referenced Decision IDs:** `DEC-008` (A1, B1), `DEC-010` (B1)
- **Referenced Architecture Decisions:** `ADR-006`, `ADR-008`
- **Dependencies:** `T-008`, `T-020`, `T-024`
- **Prerequisites:** `rpc_publish_evaluation`, `rpc_edit_published_evaluation`, `JustAudioPlayerGateway`, `LruAudioCacheRepository`, `TeacherInboxScreen`.
- **Entry Criteria:** `T-008`, `T-020`, `T-024` `DONE`.
- **Current-State Context:** Existing `ScoreField`, `GradeUtils`, and `RecitationOutcome` exist for offline sessions.
- **In-Scope Changes:** Implement `SupabaseEvaluationRepo` (draft CRUD via PostgREST+RLS, publish/edit via RPCs, local draft autosave mirror so offline/app-kill never loses work); build `TeacherEvaluationScreen` with cached audio player + speed/skip controls + "Save copy to device" menu item, **"إضافة ملاحظة عند اللحظة الحالية"** button capturing `timestampMs` with note text + optional Ayah picker (bounded to submission's canonical segments) + optional category chip (`تجويد`, `حفظ`, `طلاقة`, `تشكيل`, `عام`), tap-to-seek on note chips, optional 4-criteria `ScoreField`s with live `GradeUtils` band, mandatory `اجتاز`/`يُعاد` selector, general notes, **Save Draft**, **Publish** confirmation summary, and **Edit Published Evaluation** mode (`expected_version` optimistic lock); wire hook calling `OnlineSessionSyncService` (`T-027`); add widget & repo tests.
- **Out-of-Scope Changes:** `OnlineSessionSyncService` implementation (`T-027`).
- **Expected Affected Files & Components:** `lib/data/remote/supabase_evaluation_repo.dart`, `lib/features/online/evaluation/**`, `test/features/online/evaluation/**`.
- **Detailed Implementation Instructions:** Reuse existing `lib/core/widgets/score_field.dart`, `lib/core/utils/grade_utils.dart`, and `lib/core/enums/recitation_outcome.dart` directly so 4-criteria calculation (`finalScore`) is 100% identical to offline Samma3ly (`RULE-013`, `AC-022`). Verify publishing with empty numeric scores + mandatory `اجتاز`/`يُعاد` succeeds cleanly. Verify expired audio still permits reading published text evaluation (`FR-049`).
- **Applicable Business Rules:** `RULE-013`, `RULE-014`, `RULE-015`
- **Security Requirements:** Drafts strictly teacher-only via RLS; edits send `expected_version`.
- **Migration Requirements:** None.
- **Integration Requirements:** Emits published/edited `RecitationEvaluation` to `OnlineSessionSyncService` (`T-027`).
- **Expected Error Behavior:** Missing `اجتاز`/`يُعاد` blocks publish with Arabic hint; `VERSION_CONFLICT` refreshes latest evaluation cleanly; offline save keeps local evaluation draft intact for retry.
- **Test Scenarios:** `TS-025` (Add/edit/delete ≥3 timestamp notes + seek; save draft & reload; publish with outcome-only; publish with 4 scores verifying `GradeUtils` parity; edit published evaluation incrementing `edit_version`).
- **Acceptance Criteria:** `AC-020`, `AC-021`, `AC-022`, `AC-023`, `AC-033`.
- **Verification Commands:** `flutter analyze`; `flutter test test/features/online/evaluation/`
- **Expected Deliverables:** `SupabaseEvaluationRepo`, `TeacherEvaluationScreen`, passing tests.
- **Estimated Engineering Effort:** 1.5–2.0 days
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Passing evaluation/timestamp/edit tests + `GradeUtils` parity assertions + commit SHA.
- **Definition of Done:** Teacher can listen (cached), annotate timestamps, save/resume drafts, publish, and edit published evaluations cleanly.

---

### Task `T-026` — Student Published Evaluation Review, Tap-to-Seek Timestamps & Post-Expiry Text View
- **Objective:** Build the Student Submission & Evaluation Detail screen (`/student/submissions/:id`) displaying published outcome/scores/general notes/`"تم التعديل"` badge, tap-to-seek timestamped audio navigation (±0.5s), explicit "Save copy to device", one-tap `"إعادة التسميع"` on `يُعاد`, and permanent post-expiry text view.
- **Referenced Requirement IDs:** `FR-047`, `FR-048`, `FR-049`, `FR-061`, `FR-035`, `NFR-019`, `NFR-021`, `NFR-026`
- **Referenced Decision IDs:** `DEC-007`, `DEC-008`, `DEC-010`
- **Referenced Architecture Decisions:** `ADR-006`
- **Dependencies:** `T-020`, `T-023`, `T-025`
- **Prerequisites:** `JustAudioPlayerGateway`, `LruAudioCacheRepository`, `SupabaseEvaluationRepo`.
- **Entry Criteria:** `T-020`, `T-023`, `T-025` `DONE`.
- **Current-State Context:** Student submissions list (`T-023`) navigates to `/student/submissions/:id`.
- **In-Scope Changes:** Build `StudentEvaluationDetailScreen`: renders outcome badge (`اجتاز`/`يُعاد`), `"تم التعديل"` badge + `editedAt` when `editVersion > 1`, optional 4-criteria scores & `GradeUtils` band, general feedback note, chronological list of timestamped notes (formatted `MM:SS`, optional Ayah & category pill), cached audio player (uses local draft/cache copy first = 0 cloud egress; tapping any note calls `seek(Duration(milliseconds: note.timestampMs))` and plays!), audio expiry countdown + "حفظ نسخة على الجهاز" button with privacy dialog, post-expiry banner (`"انتهت صلاحية التسجيل الصوتي — التقييم النصي محفوظ"`) keeping all text & timestamp labels visible permanently, and `"إعادة التسميع"` CTA when `يُعاد`; add widget tests.
- **Out-of-Scope Changes:** Teacher evaluation authoring (`T-025`).
- **Expected Affected Files & Components:** `lib/features/online/submissions/screens/student_evaluation_detail_screen.dart`, `test/features/online/submissions/student_evaluation_detail_screen_test.dart`.
- **Detailed Implementation Instructions:** While submission is `submitted`/`in_review` (unpublished), show clean awaiting-evaluation state (never attempt to show draft evaluation). Verify tapping a timestamp note while audio is expired disables seeking cleanly with clear Arabic tooltip rather than throwing.
- **Applicable Business Rules:** `RULE-012`, `RULE-014`, `RULE-015`, `RULE-019`
- **Security Requirements:** Read-only for student; never displays unpublished drafts.
- **Migration Requirements:** None.
- **Integration Requirements:** Connects directly to `/student/record` for one-tap retake (`FR-035`).
- **Expected Error Behavior:** Offline uncached audio displays offline notice while still showing cached textual evaluation.
- **Test Scenarios:** `TS-026` (Tap timestamp note → asserts player seek called at exact `timestampMs`; `"تم التعديل"` badge shown on `editVersion > 1`; expired audio shows Arabic banner + full textual notes intact; Save copy triggers privacy dialog; `يُعاد` launches retake).
- **Acceptance Criteria:** `AC-021`, `AC-023`, `AC-031`, `AC-033`.
- **Verification Commands:** `flutter analyze`; `flutter test test/features/online/submissions/student_evaluation_detail_screen_test.dart`
- **Expected Deliverables:** `StudentEvaluationDetailScreen` + passing widget tests.
- **Estimated Engineering Effort:** 1.0 day
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Passing widget tests across active-audio, edited, expired-audio, and `يُعاد` states + commit SHA.
- **Definition of Done:** Students review feedback, jump to exact timestamps, save copies with notice, and retain permanent text after audio expiry.

---

### Task `T-027` — `OnlineSessionSyncService`, `ProgressService` `يُعاد` Guard & Quick Quarter Confirmation Shortcut
- **Objective:** Implement idempotent auto-upsert of linked local teacher `Session` records upon evaluation publication/edit (supporting multi-surah segments), enforce the `ProgressService` `يُعاد` exclusion guard (`RULE-017`), and build the non-intrusive quick confirmation shortcut for `MemorizedRanges` and manual `JuzQuarterProgress`.
- **Referenced Requirement IDs:** `FR-050`, `FR-051`, `FR-053`, `NFR-015`, `NFR-025`, `BC-002`
- **Referenced Decision IDs:** `DEC-009` (A1, B1), `DEC-005` (A2), `DEC-008` (B1)
- **Referenced Architecture Decisions:** `ADR-004`, `ADR-005`
- **Dependencies:** `T-005`, `T-014`, `T-025`
- **Prerequisites:** Drift `v11` multi-surah `SessionMemorizations` & `Sessions.onlineSubmissionId`, `QuranPortionResolver`, `TeacherEvaluationScreen`.
- **Entry Criteria:** `T-005`, `T-014`, `T-025` `DONE`.
- **Current-State Context:** `SessionDao.getMemorizationsForStudent` currently does NOT exclude `recitationOutcome == 'يُعاد'`; no `OnlineSessionSyncService` exists.
- **In-Scope Changes:** Update BOTH `SessionDao.getMemorizationsForStudent` AND `SessionDao.countByStudentAndAttendance` (`excludeRepeatOutcome: true` default in `ProgressService`, filtering `session_attendances.recitation_outcome IS NULL OR session_attendances.recitation_outcome != 'يُعاد'` so `يُعاد` NEVER promotes a beginner's `level` or advances `completedJuz`/`Goals` — `F-004`!); verify `ProgressService.syncStudentProgress` preserves `Students.cloudStudentId` & `cloudLinkId` (never clobbering via `.replace()`); implement `lib/domain/services/online/online_session_sync_service.dart` following `TECHNICAL_SPECIFICATION.md §8.1` verbatim (1-to-1 idempotent upsert keyed by `Sessions.onlineSubmissionId`, multi-surah `SessionMemorizations` or `SessionRevisions`, `SessionEvaluations`, `SessionAttendances` with `recitationOutcome`, triggering `ProgressService` on New Memorization and returning candidate `MemorizedRanges`/`JuzQuarterProgress` suggestions ONLY on New Memorization `اجتاز`); wire quick confirmation bottom sheet in `TeacherEvaluationScreen` after publish; add exhaustive service tests.
- **Out-of-Scope Changes:** Reports/Dashboard UI badges & `v11` BackupService updates (`T-028`).
- **Expected Affected Files & Components:** `lib/data/local/database/daos/session_dao.dart`, `lib/domain/services/progress_service.dart`, `lib/domain/services/online/online_session_sync_service.dart`, `lib/features/online/evaluation/widgets/progress_confirm_sheet.dart`, `lib/features/online/evaluation/screens/teacher_evaluation_screen.dart`, `test/domain/services/online/online_session_sync_service_test.dart`, `test/domain/services/progress_service_test.dart`.
- **Detailed Implementation Instructions:** Test EVERY edge case: (1) Raw student submission creates **0** local sessions; (2) Publish New Mem `اجتاز` (multi-surah Page 604) upserts **1** `Session` with **3** `SessionMemorizations` rows and updates `ProgressService` WITHOUT silently mutating `JuzQuarterProgress`; (3) Publish `يُعاد` upserts **1** `Session` (`recitationOutcome = 'يُعاد'`) with **ZERO** advancement in `ProgressService`, `MemorizedRanges`, or `JuzQuarterProgress`; (4) Post-publication edit updates the EXACT same `Session` (total count stays 1) and recalculates `ProgressService` cleanly if outcome flips `اجتاز ↔ يُعاد`; (5) Confirming the quick shortcut explicitly marks selected `MemorizedRanges` / `JuzQuarterProgress` quarters.
- **Applicable Business Rules:** `RULE-015`, `RULE-016`, `RULE-017`
- **Security Requirements:** Syncs only for teacher's explicitly linked local student (`Students.cloudStudentId`).
- **Migration Requirements:** Uses Drift `v11` `Sessions.onlineSubmissionId`, `source`, multi-row `SessionMemorizations`.
- **Integration Requirements:** All existing `progress_service_test.dart` tests remain 100% green.
- **Expected Error Behavior:** If student isn't linked locally, returns `skippedUnlinked` without crashing publish.
- **Test Scenarios:** `TS-027` (All 5 edge cases above + multi-surah Revision + existing offline `ProgressService` regression).
- **Acceptance Criteria:** `AC-024`, `AC-025`.
- **Verification Commands:** `flutter analyze`; `flutter test test/domain/services/online/online_session_sync_service_test.dart test/domain/services/progress_service_test.dart`
- **Expected Deliverables:** `OnlineSessionSyncService`, `ProgressService` `يُعاد` guard, quick confirmation sheet, passing tests.
- **Estimated Engineering Effort:** 1.5 days
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Passing service tests verifying exact session count = 1 on publish+edit and 0 progress on `يُعاد` + commit SHA.
- **Definition of Done:** Online evaluations flow idempotently into local sessions & approved progress rules with zero silent `JuzQuarterProgress` mutation.

---

### Task `T-028` — Reports/Dashboard Online Indicators & `v11` `BackupService` Link-Metadata Boundary
- **Objective:** Surface linked online sessions cleanly across existing Student Details, Sessions List, Dashboard, and Reports (with subtle `أونلاين` badge), and extend hardened `BackupService` to round-trip `v11` link metadata while explicitly excluding ephemeral cloud tables/tokens.
- **Referenced Requirement IDs:** `FR-052`, `FR-054`, `BC-002`, `NFR-026`
- **Referenced Decision IDs:** `DEC-009` (A1, C1)
- **Referenced Architecture Decisions:** `ADR-004`, `ADR-011`
- **Dependencies:** `T-002`, `T-005`, `T-027`
- **Prerequisites:** Hardened `BackupService` (`T-002`), Drift `v11` (`T-005`), `OnlineSessionSyncService` (`T-027`).
- **Entry Criteria:** `T-002`, `T-005`, `T-027` `DONE`.
- **Current-State Context:** Existing session cards, student details, and reports do not distinguish `source == 'online_recitation'`; `BackupService` covers 17 tables from `v10`.
- **In-Scope Changes:** Add subtle `أونلاين` pill badge (per `docs/DESIGN_SPEC.md`) on `SessionCard`, `StudentDetailsScreen`, `SessionListScreen`, and `ReportsScreen` when `session.source == 'online_recitation'`, and render multi-surah `session.memorizations` cleanly in `SessionCard` & reports; extend `BackupService` (`lib/domain/services/backup_service.dart`) to export/restore `Users.cloudUserId`, `Students.cloudStudentId`/`cloudLinkId`, `Sessions.onlineSubmissionId`/`source`, and `SessionMemorizations.sortOrder` while verifying `OnlineRecitationDrafts`, `AudioCacheEntries`, `MushafPages`, `JuzQuarters`, and OAuth/FCM tokens are NEVER exported or wiped on restore; update tests.
- **Out-of-Scope Changes:** Modifying existing offline report math.
- **Expected Affected Files & Components:** `lib/core/widgets/session_card.dart`, `lib/features/students/screens/student_details_screen.dart`, `lib/features/reports/screens/reports_screen.dart`, `lib/domain/services/backup_service.dart`, `test/domain/services/backup_service_test.dart`, `test/widgets/session_card_test.dart`, `test/features/reports/reports_screen_test.dart`.
- **Detailed Implementation Instructions:** Verify existing golden tests (`shared_widgets_golden_test.dart`) remain 100% passing (local sessions have `source == 'local'` so their visual rendering is unchanged!). Add negative test asserting exported backup JSON contains zero `audioPath`, `access_token`, `refresh_token`, or `fcm_token` strings.
- **Applicable Business Rules:** `RULE-016`, `RULE-018`, `BC-002`
- **Security Requirements:** Zero cloud tokens/audio paths in JSON backup (`RULE-018`).
- **Migration Requirements:** Preserves pre-v4, v4–v9, v10, and v11 JSON restore compatibility (`DATA_MIGRATION_STRATEGY.md §3.2`).
- **Integration Requirements:** Linked online sessions appear in existing student report cards automatically (`FR-052`).
- **Expected Error Behavior:** Missing `v11` fields in older backups default cleanly (`source = 'local'`, `cloud* = null`, `sortOrder = 0`).
- **Test Scenarios:** `TS-028` (Online badge renders for `online_recitation` and hides for `local`; `v11` backup round-trip includes link metadata & excludes drafts/cache/tokens; `v10` backup restores cleanly onto `v11` keeping `MushafPages`/`JuzQuarters` intact).
- **Acceptance Criteria:** `AC-002`, `AC-024`, `AC-026`, `AC-033`.
- **Verification Commands:** `flutter analyze`; `flutter test`
- **Expected Deliverables:** Online session badges + `v11`-aware `BackupService` + passing full test suite.
- **Estimated Engineering Effort:** 1.0 day
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Full `flutter test` PASS including `backup_service_test.dart`, `reports_screen_test.dart`, and `shared_widgets_golden_test.dart` + commit SHA.
- **Definition of Done:** Online evaluations integrate seamlessly into Reports/Student History and `v11` backups respect all boundaries.

---

### Task `T-029` — Persistent In-App Notification Feed, Unread Badges & Supabase Realtime Subscriptions
- **Objective:** Implement Layers 1 & 2 of the notification stack: paginated In-App Notification Center (`/online/notifications`), unread badge counts on Teacher & Student headers, deep-link routing for all 12 notification types, and lifecycle-aware Supabase Realtime subscriptions.
- **Referenced Requirement IDs:** `FR-056`, `FR-057`, `FR-059`, `NFR-018`, `NFR-020`, `NFR-026`
- **Referenced Decision IDs:** `DEC-011` (Option A)
- **Referenced Architecture Decisions:** `ADR-009`
- **Dependencies:** `T-007`, `T-016`, `T-024`, `T-026`
- **Prerequisites:** `notifications` table + Realtime publication (`T-007`), routes (`/online/teacher/*`, `/student/*`).
- **Entry Criteria:** `T-007`, `T-016`, `T-024`, `T-026` `DONE`.
- **Current-State Context:** No in-app cloud notification feed or Realtime subscriber exists.
- **In-Scope Changes:** Implement `SupabaseNotificationRepo` (paginated 20/page, `markRead`, `markAllRead`, unread count), `SupabaseRealtimeManager` (subscribes to `postgres_changes` `INSERT` on `notifications` filtered by `recipient_id=eq.<uid>` ONLY while app is foregrounded, cleanly unsubscribes on `paused`/sign-out to respect 200 concurrent connections limit, and invalidates inbox/assignments/submissions providers on matching event types), `NotificationsScreen` (`/online/notifications`), and unread bell badge widget; add unit/widget tests.
- **Out-of-Scope Changes:** FCM push SDK (`T-030`).
- **Expected Affected Files & Components:** `lib/data/remote/supabase_notification_repo.dart`, `lib/data/remote/supabase_realtime_manager.dart`, `lib/features/online/notifications/**`, `test/features/online/notifications/**`.
- **Detailed Implementation Instructions:** Map every `entity_type` + `entity_id` to its exact `go_router` destination (`TECHNICAL_SPECIFICATION.md §9.1`). If Realtime socket drops, degrade silently to pull-to-refresh without showing noisy error modals (`FR-059`, `NFR-018`).
- **Applicable Business Rules:** `RULE-021`
- **Security Requirements:** RLS enforces `recipient_id = auth.uid()` on both REST and Realtime channels.
- **Migration Requirements:** None.
- **Integration Requirements:** Existing local `NotificationService` review/group reminders remain completely untouched.
- **Expected Error Behavior:** Offline notification screen shows cached items or friendly Arabic offline empty state.
- **Test Scenarios:** `TS-029` (Paginated feed render, mark-read updates unread badge, deep-link routing for all 9+ event categories, Realtime disconnect does not crash or block workflow).
- **Acceptance Criteria:** `AC-030` (Layers 1 & 2), `AC-033`.
- **Verification Commands:** `flutter analyze`; `flutter test test/features/online/notifications/`
- **Expected Deliverables:** Notification repo, lifecycle-aware Realtime manager, Notification Center UI, tests.
- **Estimated Engineering Effort:** 1.0 day
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Passing notification & Realtime lifecycle tests + commit SHA.
- **Definition of Done:** Persistent feed, unread badges, deep-links, and foreground Realtime work cleanly and degrade safely offline.

---

### Task `T-030` — Firebase Android FCM Integration, Device Token Lifecycle & Deep-Link Routing
- **Objective:** Implement Layer 3 (FCM Spark `$0` background push) cleanly in Flutter & Android Gradle with fail-safe initialization (so CI/offline builds without `google-services.json` never fail), automatic token registration/refresh/revocation, and lock-screen tap deep-linking.
- **Referenced Requirement IDs:** `FR-058`, `FR-059`, `NFR-007`, `NFR-012`, `NFR-017`, `NFR-018`
- **Referenced Decision IDs:** `DEC-011` (Option A)
- **Referenced Architecture Decisions:** `ADR-009`
- **Dependencies:** `T-012`, `T-015`, `T-029`
- **Prerequisites:** `dispatch-push` (`T-012`), `CloudAuthRepository` sign-out hook (`T-015`), `NotificationsScreen` deep-link router (`T-029`); `MAN-007` (`google-services.json`) needed for real-device push verification.
- **Entry Criteria:** `T-012`, `T-015`, `T-029` `DONE`.
- **Current-State Context:** `android/app/build.gradle.kts` does not apply Google Services plugin; `NotificationService` handles local reminders only.
- **In-Scope Changes:** Conditionally apply `com.google.gms.google-services` in `android/app/build.gradle.kts` ONLY when `file("google-services.json").exists()` (preserving CI `flutter build apk --debug` green without committing Firebase files!); implement `lib/data/remote/fcm_push_adapter.dart` (fail-safe `Firebase.initializeApp()`, `getToken()` + `onTokenRefresh` → upsert `device_tokens`, delete token on cloud sign-out/delete, foreground message display via dedicated channel in `NotificationService`, background/terminated tap routing via `getInitialMessage()` & `onMessageOpenedApp`); add unit tests.
- **Out-of-Scope Changes:** Firebase Storage or Cloud Functions (strictly prohibited by `BC-001`).
- **Expected Affected Files & Components:** `android/settings.gradle.kts`, `android/app/build.gradle.kts`, `lib/bootstrap.dart`, `lib/core/services/notification_service.dart`, `lib/data/remote/fcm_push_adapter.dart`, `test/data/remote/fcm_push_adapter_test.dart`.
- **Detailed Implementation Instructions:** Ensure existing local notification IDs in `NotificationService` (review reminders + `GroupNotificationPlanner` `1,000,000+`) never collide with foreground FCM display IDs (use dedicated channel `samma3ly_online_push` and ID range `900000000+`). If OS `POST_NOTIFICATIONS` permission is denied or `Firebase.initializeApp()` throws, disable FCM cleanly and keep 100% of core app working (`FR-059`).
- **Applicable Business Rules:** `RULE-021`, `BC-001`
- **Security Requirements:** Zero Firebase private keys in client (`NFR-007`); metadata-only payload handling (`NFR-012`).
- **Migration Requirements:** None.
- **Integration Requirements:** CI `flutter build apk --debug` MUST still pass with no `google-services.json` present.
- **Expected Error Behavior:** Missing config, denied OS notification permission, or Google Play Services absence degrades gracefully.
- **Test Scenarios:** `TS-030` (Conditional Gradle build without `google-services.json`; token register/refresh/revoke unit tests; tap deep-link routing; push-disabled graceful workflow test).
- **Acceptance Criteria:** `AC-030`, `FR-059`, `NFR-018`.
- **Verification Commands:** `flutter analyze`; `flutter test test/data/remote/fcm_push_adapter_test.dart`; `flutter build apk --debug`
- **Expected Deliverables:** Conditional Gradle wiring, `FcmPushAdapter`, foreground channel, passing tests & debug APK build.
- **Estimated Engineering Effort:** 1.0 day
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** `MAN-007` (for live device push verification in `T-032`/`T-033`)
- **Completion Evidence:** Passing unit tests + `flutter build apk --debug` PASS without `google-services.json` + commit SHA.
- **Definition of Done:** FCM registers/refreshes/revokes tokens cleanly, routes taps, and degrades with zero breakage when unavailable.

---

### Task `T-031` — Operator Health View, Graceful Outage UX & Pre-Release Static Security Audit
- **Objective:** Build the concise Operator Storage & Retention Health view (`FR-064`), polish graceful Arabic outage/circuit-breaker banners across online screens, and create an automated static security/secret-hygiene audit script (`AC-028`).
- **Referenced Requirement IDs:** `FR-063`, `FR-064`, `NFR-007`, `NFR-008`, `NFR-017`, `NFR-027`, `NFR-028`
- **Referenced Decision IDs:** `DEC-010` (C1)
- **Referenced Architecture Decisions:** `ADR-008`, `ADR-010`
- **Dependencies:** `T-008`, `T-013`, `T-029`
- **Prerequisites:** `rpc_get_operator_health` (`T-008`).
- **Entry Criteria:** `T-008`, `T-013`, `T-029` `DONE`.
- **Current-State Context:** No operator usage screen or automated secret-scan script exists.
- **In-Scope Changes:** Build `OperatorHealthScreen` (`/online/operator-health`, visible in Settings ONLY when `profile.isOperator == true` — shows aggregate bucket MB / % of 1 GB, 75%/90% status indicator, pending unevaluated count, last `retention-sweep` timestamp & summary); verify global Arabic connectivity/outage/circuit-breaker banner across online screens; create `tool/security_static_audit.ps1` scanning repo & APK for forbidden secret patterns (`service_role`, `BEGIN PRIVATE KEY`, `FIREBASE_SERVICE_ACCOUNT`, `CRON_SHARED_SECRET`, raw `http://` non-localhost endpoints, `lib/domain/` cloud SDK imports); run audit + full `flutter test`.
- **Out-of-Scope Changes:** Cloud provisioning (`T-032`).
- **Expected Affected Files & Components:** `lib/features/online/settings/operator_health_screen.dart`, `lib/core/widgets/online_status_banner.dart`, `tool/security_static_audit.ps1`, `test/features/online/settings/operator_health_screen_test.dart`.
- **Detailed Implementation Instructions:** Verify non-operator users never see the Settings menu entry and server `rpc_get_operator_health` rejects them anyway (`THREAT-009`). Audit ALL error banners across `lib/features/online/` to confirm zero raw English exception strings or stack traces leak to users (`NFR-027`, `AC-033`).
- **Applicable Business Rules:** `RULE-020`, `RULE-024`
- **Security Requirements:** Covers `THREAT-009`, `THREAT-010`, `NFR-007`, `NFR-008`.
- **Migration Requirements:** None.
- **Integration Requirements:** None.
- **Expected Error Behavior:** Non-operator direct route access displays Arabic access-denied state.
- **Test Scenarios:** `TS-031` (Operator view renders metrics; non-operator denied; static audit script passes 0 violations on repo + debug APK).
- **Acceptance Criteria:** `AC-028` (static secret scan), `AC-032` (operator status), `AC-033` (zero raw English errors).
- **Verification Commands:** `flutter analyze`; `flutter test`; `pwsh -File tool/security_static_audit.ps1` (or Windows PowerShell `powershell -File tool/security_static_audit.ps1`)
- **Expected Deliverables:** `OperatorHealthScreen`, `OnlineStatusBanner`, passing `tool/security_static_audit.ps1`.
- **Estimated Engineering Effort:** 0.5–1.0 day
- **Rollback Strategy:** `git revert <sha>`
- **Required Manual Owner Actions:** None
- **Completion Evidence:** Static audit PASS (0 secrets, 0 domain SDK imports, 0 non-TLS URLs) + full `flutter test` PASS + commit SHA.
- **Definition of Done:** Operator monitoring works, outage UX is localized in Arabic, and static security audit passes cleanly.

---

### Task `T-032` — Hosted Production Provisioning, Secrets Setup, Cron Activation & Backup Drill
- **Objective:** Deploy migrations `0001`–`0007` and all 6 Edge Functions to the owner's hosted Supabase Free project, verify Google OAuth & FCM Spark credentials, activate daily `pg_cron` + GitHub Actions ops/backup workflows, and pass all post-deployment smoke tests at `$0.00/month`.
- **Referenced Requirement IDs:** `BC-001`, `FR-060`, `FR-063`, `NFR-004`, `NFR-007`, `NFR-008`
- **Referenced Decision IDs:** `DEC-001`, `DEC-010`, `DEC-011`, `OQ-002`
- **Referenced Architecture Decisions:** `ADR-001`, `ADR-008`, `ADR-010`
- **Dependencies:** `T-009`, `T-013`, `T-030`, `T-031`
- **Prerequisites:** **`MAN-004`, `MAN-005`, `MAN-006`, `MAN-007`, `MAN-008`, `MAN-009`, `MAN-010` ALL COMPLETED** by owner.
- **Entry Criteria:** All `MAN-004`–`MAN-010` verified; Phase 0–6 checkpoints `CP-0`..`CP-6` all `DONE`; explicit owner authorization to deploy to hosted Supabase project.
- **Current-State Context:** Backend has been verified solely against local Docker Supabase.
- **In-Scope Changes:** Execute `DEPLOYMENT_AND_OPERATIONS_GUIDE.md §3 & §5`: `supabase link`, `supabase db push`, deploy all 6 Edge Functions, verify Vault + Secrets (`FIREBASE_SERVICE_ACCOUNT_JSON`, `CRON_SHARED_SECRET`), set owner `is_operator = true`, trigger `.github/workflows/ops-maintenance.yml` daily keep-alive & weekly encrypted `pg_dump` backup drill, verify decrypt + `pg_restore --list`, execute all 6 smoke tests (`DOG-001 §5`).
- **Out-of-Scope Changes:** Activating any paid plan or attaching any payment method (strictly forbidden by `BC-001`).
- **Expected Affected Files & Components:** Hosted Supabase Free project, GitHub Actions workflow runs, `IMPLEMENTATION_EXECUTION_TRACKER.md` evidence log.
- **Detailed Implementation Instructions:** Follow `DEPLOYMENT_AND_OPERATIONS_GUIDE.md §3 & §5` step-by-step. Explicitly verify: (a) Supabase plan = `Free`, Billing = `$0.00`, no card; (b) Firebase plan = `Spark`, `$0.00`, no card; (c) unauthenticated GET to private `recitations` bucket returns `400`/`401`/`404`; (d) wrong `X-Cron-Secret` returns `401`; (e) weekly encrypted `pg_dump` decrypts and passes `pg_restore --list`.
- **Applicable Business Rules:** `RULE-019`, `RULE-024`, `BC-001`
- **Security Requirements:** Zero secrets pasted in chat or committed; TLS 1.2+ verified; private bucket verified (`AC-028`).
- **Migration Requirements:** `0001`–`0007` applied cleanly to hosted Postgres.
- **Integration Requirements:** Google OAuth & FCM HTTP v1 verified live.
- **Expected Error Behavior:** Any smoke-test failure halts `T-033` until resolved.
- **Test Scenarios:** `TS-032` (All 6 Post-Deployment Smoke Tests + Encrypted Backup Restore Drill + `$0.00` Billing Audit).
- **Acceptance Criteria:** `AC-028` (hosted private bucket), `AC-031` (hosted cron sweep), `AC-032` (`$0.00` billing verification).
- **Verification Commands:** `supabase db push --dry-run` → `supabase db push`; `supabase functions deploy ...`; smoke `curl` checks; `workflow_dispatch` on `ops-maintenance.yml`.
- **Expected Deliverables:** Live hosted `$0` backend + recorded smoke-test & backup-drill evidence.
- **Estimated Engineering Effort:** 1.0 day
- **Rollback Strategy:** Redeploy previous Edge Function commit / restore from snapshot (`DOG-001 §6.2`).
- **Required Manual Owner Actions:** `MAN-004`, `MAN-005`, `MAN-006`, `MAN-007`, `MAN-008`, `MAN-009`, `MAN-010`
- **Completion Evidence:** Passing smoke-test results table + backup decrypt verification + `$0.00` plan confirmation.
- **Definition of Done:** Hosted backend passes all 6 smoke tests, backup drill succeeds, and recurring cost is verified `$0.00`.

---

### Task `T-033` — Hosted Cross-Device E2E Acceptance Suite (`E2E-01`–`E2E-14`) & Upgrade Verification
- **Objective:** Execute and record verifiable evidence for ALL 14 mandatory end-to-end acceptance scenarios (`E2E-01`–`E2E-14`) across **two separate physical Android devices** connected to the hosted production/staging Supabase + FCM backend, covering all 33 BRD Acceptance Criteria (`AC-001`–`AC-033`).
- **Referenced Requirement IDs:** ALL mandatory `FR-001`–`FR-064`, `NFR-001`–`NFR-028`
- **Referenced Decision IDs:** `DEC-001`–`DEC-012`
- **Referenced Architecture Decisions:** `ADR-001`–`ADR-012`
- **Dependencies:** `T-032`
- **Prerequisites:** `MAN-002` (2 physical Android devices), `MAN-013` (owner UAT execution), hosted backend live (`T-032`).
- **Entry Criteria:** `T-032` `DONE`; release-candidate APK installed on Device A (upgraded over existing `1.0.0+2` populated DB for `E2E-10`!) and Device B (fresh install).
- **Current-State Context:** Unit, widget, RLS, and local Edge Function tests have passed; real hosted two-device E2E has not yet been executed.
- **In-Scope Changes:** Execute every scenario in `TEST_STRATEGY.md §4` (`E2E-01` through `E2E-14`), capturing concrete pass/fail evidence (screenshots, network/egress verification for `AC-020`, DB/storage object counts for `E2E-07`/`E2E-08`/`E2E-12`, upgrade row counts for `E2E-10`, quota/90%-breaker verification for `E2E-11`, push-disabled test for `E2E-13`), and record complete Gate E evidence table in `IMPLEMENTATION_EXECUTION_TRACKER.md`.
- **Out-of-Scope Changes:** Fixing code defects inside this test task (any defect discovered logs a targeted fix task and re-runs affected scenarios).
- **Expected Affected Files & Components:** `docs/online-recitation/IMPLEMENTATION_EXECUTION_TRACKER.md` (Gate E evidence log).
- **Detailed Implementation Instructions:** Do NOT accept mocked demonstrations as final E2E evidence (Prompt 02 §18). Every single scenario `E2E-01`–`E2E-14` must execute against the real hosted Supabase + FCM Spark backend on two real Android devices.
- **Applicable Business Rules:** `RULE-001`–`RULE-024`
- **Security Requirements:** Re-verify `E2E-07` (Student B blocked from Student A's audio) and `E2E-08` (Teacher B blocked from Teacher A's submissions) against hosted production RLS.
- **Migration Requirements:** `E2E-10` verifies in-place upgrade of real `1.0.0+2` v10 database → v11 with 0 lost rows.
- **Integration Requirements:** `E2E-14` proves full Student → Teacher → Local Session/Reports → Student loop across two separate physical Android devices.
- **Expected Error Behavior:** Any `FAIL` blocks `T-034` and Gate E sign-off until remediated and re-verified.
- **Test Scenarios:** `TS-033` + `E2E-01` through `E2E-14` (`TEST_STRATEGY.md §3–§4`).
- **Acceptance Criteria:** `AC-001` through `AC-033` — 100% `PASS`.
- **Verification Commands:** Real-device execution + `adb logcat` inspection (0 unhandled exceptions) + Supabase Dashboard usage verification.
- **Expected Deliverables:** Completed, evidence-backed E2E Acceptance Matrix (`14/14 PASS`).
- **Estimated Engineering Effort:** 1.0–1.5 days
- **Rollback Strategy:** Fix blocking defects on branch and re-run verification before release.
- **Required Manual Owner Actions:** `MAN-002`, `MAN-013`
- **Completion Evidence:** Signed-off `E2E-01`–`E2E-14` evidence table with dates, device models, and pass proofs.
- **Definition of Done:** All 14 E2E scenarios and 33 ACs are verified `PASS` on real hardware + hosted backend with zero Critical/High open defects.

---

### Task `T-034` — Signed Android Release APK Build, Security Scan, GitHub Releases Draft & Operational Handover
- **Objective:** Build the signed production Android APK (`com.samma3ly.app`, bumped `versionCode`), verify release signature & zero embedded secrets (`AC-028`), verify in-place upgrade over `1.0.0+2`, and prepare the GitHub Releases package & operational handover for Gate E owner acceptance.
- **Referenced Requirement IDs:** `BC-001`, `BC-002`, `BC-003`, `BC-005`, `NFR-007`
- **Referenced Decision IDs:** `DEC-001`–`DEC-012`
- **Referenced Architecture Decisions:** `ADR-001`, `ADR-010`
- **Dependencies:** `T-033`
- **Prerequisites:** `MAN-012` (untracked `android/key.properties` & `samma3ly-release.jks`), `T-033` 14/14 E2E PASS.
- **Entry Criteria:** `T-033` `DONE`; `MAN-012` verified; explicit owner authorization for release build & tag.
- **Current-State Context:** `pubspec.yaml` is at `version: 1.0.0+2`.
- **In-Scope Changes:** Bump `pubspec.yaml` version (e.g., `2.0.0+3`); build signed release APK via `flutter build apk --release --dart-define-from-file=.env.prod`; verify APK signing certificate SHA-1 via `apksigner verify`; run `tool/security_static_audit.ps1` against the release APK (`0` secrets found); generate `SHA256SUMS.txt`; run in-place `adb install -r` smoke check; draft release notes & present Gate E Final Acceptance Package to owner for explicit approval & GitHub Releases publication (`MAN-013`).
- **Out-of-Scope Changes:** Publishing to GitHub Releases or pushing tags without explicit owner authorization (Global Rules §4 & Prompt 02 §25).
- **Expected Affected Files & Components:** `pubspec.yaml`, `README.md` (updated capabilities summary), `IMPLEMENTATION_EXECUTION_TRACKER.md` (final Gate E summary).
- **Detailed Implementation Instructions:** Follow `DEPLOYMENT_AND_OPERATIONS_GUIDE.md §4` verbatim. Double-check `git status` confirms `android/key.properties`, `*.jks`, `.env.prod`, and `google-services.json` are NOT staged or tracked.
- **Applicable Business Rules:** `BC-001`, `BC-002`, `BC-003`, `BC-005`, `RULE-024`
- **Security Requirements:** `apksigner` SHA-1 matches `1.0.0+2` release cert; `security_static_audit.ps1` reports 0 secrets in release APK (`AC-028`).
- **Migration Requirements:** Verified in-place upgrade over `1.0.0+2`.
- **Integration Requirements:** Final CI (`flutter analyze`, `flutter test`, `flutter build apk --debug`) passes 100%.
- **Expected Error Behavior:** Missing `android/key.properties` must fail release gate (NEVER ship a debug-signed APK to users!).
- **Test Scenarios:** `TS-034` (APK signature check, secret scan, in-place upgrade smoke check, `$0.00` final billing check).
- **Acceptance Criteria:** `AC-001`, `AC-002`, `AC-028`, `AC-032`, **Gate E Ready**.
- **Verification Commands:** `flutter build apk --release --dart-define-from-file=.env.prod`; `apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk`; `powershell -File tool/security_static_audit.ps1`; `flutter test`
- **Expected Deliverables:** Audited signed release APK, `SHA256SUMS.txt`, release notes, Gate E Acceptance Brief.
- **Estimated Engineering Effort:** 0.5 day
- **Rollback Strategy:** Increment `versionCode` for patched release (`DOG-001 §6.2`).
- **Required Manual Owner Actions:** `MAN-012`, `MAN-013` (explicit Gate E sign-off & GitHub Release publish)
- **Completion Evidence:** `apksigner` SHA-1 match, 0-secret audit output, `SHA256SUMS.txt`, full test suite PASS, commit SHA.
- **Definition of Done:** Gate E package complete, signed APK audited & verified, ready for owner's explicit release publication.
