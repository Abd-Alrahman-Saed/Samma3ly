# Samma3ly — Online Recitation Platform
# BRD Readiness Review & Repository Baseline Revalidation (Entry Gate)

- **Document ID:** BRR-001
- **Status:** `PASSED — ENTRY GATE SATISFIED`
- **Date:** 2026-12-09
- **Authoritative BRD Baseline:** `BUSINESS_REQUIREMENTS_DOCUMENT.md` (`v1.0.0-approved`, `FROZEN`)
- **Repository:** `https://github.com/Abd-Alrahman-Saed/Samma3ly`
- **Revalidated Git State:** Branch `docs-online-recitation-brd` @ `88225e5` (codebase `main` @ `7cc6c68`)

---

## 1. Entry Gate Verdict

**ENTRY GATE: `PASS` (0 Blocking BRD Deficiencies; 0 Code Drift; Ready for Gate C Technical Architecture)**

All prerequisites in Prompt 02 §3 are verified against the repository's frozen requirements artifacts and live source code. No material business decision is unresolved, no contradiction exists in the frozen BRD, and no application source code has drifted since the `7cc6c68` discovery baseline.

Two **implementation-relevant codebase findings** were surfaced during deeper code inspection (Section 4.3 below) that do not alter frozen business requirements (`v1.0.0-approved`) and are cleanly absorbed into the Gate C Technical Specification and Database Design.

---

## 2. Frozen BRD Readiness Checklist

| # | Prerequisite (Prompt 02 §3) | Status | Authoritative Evidence |
| :-: | :--- | :---: | :--- |
| 1 | Gate A completed | **PASS** | `DECISION_REGISTER.md:9` — Owner verbatim approval (`2026-12-09`). |
| 2 | Gate B explicitly approved | **PASS** | `DECISION_REGISTER.md:10`, `BRD_HANDOFF.md:15`, commit `88225e5` — Owner verbatim: *"approve Gate B and authorize freezing BRD"*. |
| 3 | BRD approved and frozen | **PASS** | `BUSINESS_REQUIREMENTS_DOCUMENT.md:5-6` — `Version: 1.0.0-approved`, `Status: APPROVED & FROZEN`. |
| 4 | Identifiable BRD version | **PASS** | `v1.0.0-approved` recorded consistently across all 7 files in `docs/online-recitation/`. |
| 5 | Material business decisions resolved | **PASS** | `DECISION_REGISTER.md` — `DEC-001` through `DEC-012` (12/12) marked `APPROVED` with verbatim owner quotes and cascading-impact analysis. Zero blocking open questions (`BRD §26.1`). |
| 6 | MVP scope clearly defined | **PASS** | `BRD §7.1` (In Scope), `§7.2` (Deferred), `§8` (Out of Scope), `§21` (MoSCoW). |
| 7 | Stable requirement IDs | **PASS** | `OBJ-001..006`, `BC-001..005`, `BR-001..014`, `FR-001..064`, `NFR-001..028`, `RULE-001..024`, `AC-001..033`, `RISK-001..012`, `OQ-001..005`. |
| 8 | Measurable acceptance criteria | **PASS** | `BRD §22` — 33 concrete, testable acceptance criteria (`AC-001`–`AC-033`), including mandatory real-device Tajweed listening gate (`AC-015`) and automated RLS denial suite (`AC-027`). |
| 9 | Cost constraints explicit | **PASS** | `BC-001` (`$0/month`, no credit card, no paid domain/VPS/store/overages) + formula-verified `COST_AND_CAPACITY_ANALYSIS.md` (`CCA-001`). |
| 10 | Deferred requirements documented | **PASS** | `BRD §7.2`, `§8`, `§21`, `BRD_HANDOFF.md §6`. |
| 11 | Blocking feasibility issues resolved | **PASS** | `FEASIBILITY_ASSESSMENT.md` (`FA-001`) — `DEC-001` resolves zero-domain SMTP blocker; `DEC-006` + `DEC-010` resolve 1 GB storage headroom; `DEC-011` verifies FCM Spark `$0`; Cloudflare R2 / Firebase Storage & Functions disqualified for MVP under `BC-001`. |
| 12 | Requirements traceability complete | **PASS** | `REQUIREMENTS_TRACEABILITY_MATRIX.md` (`RTM-001`) — 64/64 FRs and 28/28 NFRs traced backward to `BR`/`DEC`/`BC` and forward to `AC` (0 orphan `Must` requirements). |
| 13 | BRD handoff available | **PASS** | `BRD_HANDOFF.md` (`HND-001`) present, complete, and consistent with `BRD v1.0.0-approved`. |

---

## 3. Repository Governance & Authoritative Sources Discovered

1. **Repository Instruction Files:** None (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md` are absent). Global engineering rules and `eng-plan-task` apply alongside project-specific authoritative docs. `.claude/settings.local.json` contains local tool settings only.
2. **Project Skills:** None under `.agents/skills/`, `.claude/skills/`, or `.agent/skills/`. Global engineering lifecycle skills (`eng-plan-task`, `eng-groom-task`, `eng-implement-task`, `eng-code-review-task`) govern stage execution.
3. **Authoritative Pre-Existing Repository Documents:**
   - `docs/DESIGN_SPEC.md` — Sole authoritative visual design specification (Arabic `ar_SA` RTL, light mode only, `Cairo` + `Reem Kufi`, custom SVG stroke icons in `lib/core/icons/app_icons.dart`, `#FAF8F3` / `#1B5E4A` / `#FFFFFF` / `#EEE8DA`, `elevation: 0`, `min-height: 44px`).
   - `docs/IMPLEMENTATION_PLAN.md` — Historical Sprint 0–4 + `ح.1`–`ح.14` record establishing Drift migration safety rules and scoped `build_runner` invocation discipline.
   - `.github/workflows/ci.yml` — Authoritative CI validation pipeline (`windows-latest`): `flutter pub get` → scoped `dart run build_runner build --delete-conflicting-outputs --build-filter=...` → `flutter analyze` → `flutter test` → `flutter build apk --debug`.
4. **Authoritative Online Recitation Documents (`docs/online-recitation/`):**
   - `CURRENT_STATE_ASSESSMENT.md` (`CSA-001`)
   - `FEASIBILITY_ASSESSMENT.md` (`FA-001`)
   - `DECISION_REGISTER.md` (`DR-001`)
   - `BUSINESS_REQUIREMENTS_DOCUMENT.md` (`BRD-001`, `v1.0.0-approved`)
   - `COST_AND_CAPACITY_ANALYSIS.md` (`CCA-001`)
   - `REQUIREMENTS_TRACEABILITY_MATRIX.md` (`RTM-001`)
   - `BRD_HANDOFF.md` (`HND-001`)

---

## 4. Repository Baseline Revalidation (`2026-12-09`)

### 4.1 Git & Working Tree Verification

- **Current Branch:** `docs-online-recitation-brd`
- **Current HEAD:** `88225e5` (`docs(online-recitation): approve Gate B and freeze BRD v1.0.0-approved`)
- **Application Code Base (`main`):** `7cc6c68` (`إصلاح فشل إنشاء/استعادة النسخة الاحتياطية`)
- **Diff `main..HEAD --stat`:** Exclusively the 7 documentation files in `docs/online-recitation/` (`1,482 insertions`, **0 code files modified**).
- **Pre-existing Unstaged Working Tree Files (Preserved Untouched):** 7 desktop generated plugin registrant files (`linux/flutter/generated_plugin_registrant.{cc,h}`, `linux/flutter/generated_plugins.cmake`, `macos/Flutter/GeneratedPluginRegistrant.swift`, `windows/flutter/generated_plugin_registrant.{cc,h}`, `windows/flutter/generated_plugins.cmake`) — identical to `CSA-001 §3.2`.

### 4.2 Build, Static Analysis & Test Baseline Revalidation

| Check | Command | Revalidated Result (`2026-12-09`) | Drift vs. `CSA-001` |
| :--- | :--- | :--- | :---: |
| Static Analysis | `flutter analyze` | **PASS** (exit 0; 0 errors, 0 warnings; 2 pre-existing `info` notices at `lib/features/settings/screens/settings_screen.dart:102,115`) | None |
| Test Suite Inventory | 36 `*_test.dart` files under `test/` | Baseline in `CSA-001`: 189 PASS / 8 FAIL (`test/widgets/shared_widgets_golden_test.dart` font pixel-diff failures in `test/widgets/failures/`) | None |
| Dependency Pins | `pubspec.yaml` | `drift: 2.34.0` + `drift_dev: 2.34.0` exact pins intact; `flutter_riverpod: ^2.5.1`, `go_router: ^14.2.0`, `freezed: ^3.2.5`, `json_serializable: ^6.14.1` | None |
| Android Config | `android/app/build.gradle.kts`, `AndroidManifest.xml` | `applicationId = "com.samma3ly.app"`, Java 17 + `desugar_jdk_libs:2.1.4`, release keystore via untracked `android/key.properties`; permissions currently only `POST_NOTIFICATIONS` + `RECEIVE_BOOT_COMPLETED` (no `INTERNET` or `RECORD_AUDIO`) | None |
| Drift Schema | `lib/data/local/database/app_database.dart` | `schemaVersion = 10`, 17 tables, `PRAGMA foreign_keys = ON`, append-only migration guards (`from < N && to >= N`, plus `from >= 4` for `v4`-created tables), `SchemaVerifier` tests in `test/migration_test.dart` | None |

### 4.3 Deep Codebase Revalidation Findings (New Technical Insights for Gate C)

Re-inspecting the actual Dart implementations surfaced **4 concrete technical insights** that directly govern the Gate C design:

1. **`ProgressService` / `SessionDao.getMemorizationsForStudent` Does Not Filter Out `recitationOutcome == 'يُعاد'` (Critical Integration Constraint):**
   - **Evidence:** `lib/domain/services/progress_service.dart:45-48` calls `_sessionDao.getMemorizationsForStudent(studentId, attendanceStatus: AttendanceStatus.present.arabic)`. In `lib/data/local/database/daos/session_dao.dart:130-147`, that query filters solely on `sessions.studentId` and `sessionAttendances.attendanceStatus == 'حاضر'` — it ignores `sessionAttendances.recitationOutcome`.
   - **Impact:** Under `DEC-009` (`FR-050`, `FR-053`, `RULE-016`, `RULE-017`), publishing an online New Memorization evaluation with outcome **`يُعاد`** creates a linked local `Session` (so it appears in Student History / Reports with its `يُعاد` badge), **but MUST NEVER advance `ProgressService` (`completedJuz`, `lastCompletedSurahId`, `Goal` status)**. Without filtering out `recitationOutcome == 'يُعاد'` in `SessionDao.getMemorizationsForStudent`, inserting `SessionMemorizations` on a `يُعاد` linked session would violate `RULE-017` and `AC-025`.
   - **Resolution in Gate C:** Specify an explicit filter in `SessionDao.getMemorizationsForStudent` (`excludeRepeatOutcome: true`, SQL `session_attendances.recitation_outcome IS NULL OR session_attendances.recitation_outcome != 'يُعاد'`) verified against all existing `progress_service_test.dart` tests plus new `يُعاد` negative tests.

2. **`SessionMemorizations` Multi-Surah Evolution Mirrors `v10`'s `SessionRevisions` Pattern (`OQ-001`):**
   - **Evidence:** `lib/data/local/database/tables/session_memorizations_table.dart:7` still declares `sessionId => integer().references(Sessions, #id).unique()()`. However, `v10` in `app_database.dart:239-258` already demonstrated the exact Drift `TableMigration` pattern when it removed `UNIQUE` from `SessionRevisions.sessionId` and added `sortOrder`, while `lib/domain/entities/session.dart:49` preserved backward compatibility via a convenience getter (`SessionRevision? get revision => revisions.isEmpty ? null : revisions.first`).
   - **Resolution in Gate C:** Apply the exact same pattern in Drift `v11` for `SessionMemorizations` (drop `UNIQUE` on `session_id`, add `sort_order`, add `List<SessionMemorization> memorizations` alongside backward-compatible `SessionMemorization? get memorization` getter).

3. **`BackupService` Confirmed Defect Scope (`FR-055`):**
   - **Evidence:** `lib/domain/services/backup_service.dart:45-64` and `109-255` confirm that `Groups`, `GroupMembers`, `GroupScheduleSlots`, `ScheduleExceptions`, and `JuzQuarterProgress` are neither exported nor cleared/restored, and `restore()` runs 12 `delete()` calls and insert loops without `_db.transaction(...)`. Furthermore, `Sessions.groupId` references `Groups.id`, meaning restoring a backup containing group sessions after `Groups` is populated would violate FK constraints without full-table transactional coverage.
   - **Resolution in Gate C:** Define `BackupService` hardening (`FR-055`) as an explicit prerequisite before shipping `v11` online link metadata in backups.

4. **`google_sign_in` v7+ Android Credential Manager API Shift:**
   - **Evidence:** Revalidation on `pub.dev` (`2026-12-09`) confirms `google_sign_in` v7+ migrated Android to Credential Manager (`GoogleSignIn.instance.initialize(serverClientId: webClientId)` + `authenticate()`), replacing the legacy v6 constructor and `signIn()` method. Supabase `signInWithIdToken` strictly requires the **Web OAuth Client ID** as `serverClientId` (audience match), while Android verifies app identity via the **Android OAuth Client** (`com.samma3ly.app` + release/debug SHA-1).
   - **Resolution in Gate C:** Specify `google_sign_in` package version pinning and Credential Manager contract explicitly in `ADR-003` and `TECHNICAL_SPECIFICATION.md`.

### 4.4 Component Reusability & Extension Map

| Component / Area | Current File(s) | Classification | Gate C Action |
| :--- | :--- | :--- | :--- |
| Visual Design System & Shared Widgets | `lib/core/theme/*`, `lib/core/icons/app_icons.dart`, `lib/core/widgets/{score_field,status_badge,empty_state,error_banner,confirm_dialog,app_form_field,surah_dropdown,juz_dropdown}.dart` | **Reusable As-Is** (plus new stroke SVG icons in `app_icons.dart`) | Reuse across all Teacher Online & Student Mode screens (`NFR-026`). |
| Evaluation & Quran Helpers | `lib/core/utils/grade_utils.dart`, `lib/core/utils/quran_utils.dart`, `lib/core/enums/recitation_outcome.dart` | **Reusable As-Is / Minor Extension** | Reuse 4-criteria formula and `RecitationOutcome`; add canonical multi-segment portion formatter. |
| Core Error Hierarchy | `lib/core/errors/app_error.dart` | **Extend** | Add `network`, `auth`, `forbidden`, `quotaExceeded`, `storageCircuitBreaker`, `audio` Freezed variants with localized Arabic messages (`NFR-027`). |
| Local Database & DAOs | `lib/data/local/database/app_database.dart`, `tables/{users,students,sessions,session_memorizations}_table.dart`, `daos/session_dao.dart` | **Extend (Append-Only `v11`)** | Add nullable cloud mapping columns, drop `UNIQUE` on `SessionMemorizations.sessionId`, add `MushafPages`, `JuzQuarters`, `OnlineRecitationDrafts`, `AudioCacheEntries`. |
| Progress & Backup Services | `lib/domain/services/progress_service.dart`, `lib/domain/services/backup_service.dart` | **Extend / Harden** | Exclude `يُعاد` from `ProgressService` memorization credit; harden `BackupService` for all 17+ tables inside `_db.transaction`. |
| Navigation & Shell | `lib/core/router/app_router.dart`, `lib/core/widgets/app_shell.dart` | **Extend** | Preserve existing teacher routes intact; add `/student/*`, `/online/*`, `StudentShell`, and Dual-Role Mode Switcher. |
| Bootstrap & Providers | `lib/bootstrap.dart`, `lib/providers.dart` | **Extend** | Conditionally initialize Supabase & Firebase (fail-safe so Offline Mode boots with zero network/config errors). |
| Local Notifications | `lib/core/services/notification_service.dart` | **Preserve + Integrate** | Keep existing review/group local reminders untouched; add FCM foreground/tap channel cleanly alongside. |
| Cloud Data, Audio, Online Features | *(Net-new)* `lib/data/remote/*`, `lib/domain/{entities,repositories,services}/online/*`, `lib/features/online/*`, `supabase/*` | **New Modules** | Build behind clean domain interfaces (`NFR-023`). |

---

## 5. Technical Open Questions Resolution Plan (Mapping `OQ-001`–`OQ-005`)

All 5 non-blocking technical questions deferred by `BRD §26.2` are resolved in Gate C:

| ID | Technical Question | Resolved In |
| :--- | :--- | :--- |
| **OQ-001** | Drift `v11` multi-surah `SessionMemorizations` strategy + v1–v10 backup compatibility | `ADR-005`, `DATABASE_DESIGN.md §4`, `DATA_MIGRATION_STRATEGY.md §3` |
| **OQ-002** | `pg_cron` + `pg_net` vs. GitHub Actions cron for retention, reminders & weekly DB backup | `ADR-010`, `TECHNICAL_SPECIFICATION.md §11` |
| **OQ-003** | Final runtime bitrate (`48 kbps` vs. `32 kbps`) & sample rate locked via `AC-015` | `ADR-006`, `TECHNICAL_SPECIFICATION.md §5` |
| **OQ-004** | Local audio cache LRU cap & standard vs. TUS resumable upload mechanism | `ADR-006`, `ADR-007`, `TECHNICAL_SPECIFICATION.md §5–6` |
| **OQ-005** | Reconciling 8 pre-existing golden pixel-diff failures before adding new goldens | `ADR-012` (carried into Gate D Test Strategy & Prep Task) |

---

## 6. Entry Gate Sign-Off

Entry Gate criteria are **100% satisfied**. Proceeding to Gate C deliverables: `ARCHITECTURE_ASSESSMENT.md`, `ARCHITECTURE_DECISION_RECORDS.md`, `TARGET_ARCHITECTURE.md`, `TECHNICAL_SPECIFICATION.md`, `DATABASE_DESIGN.md`, `SECURITY_AND_THREAT_MODEL.md`, `DATA_MIGRATION_STRATEGY.md`, and `COST_AND_CAPACITY_REVALIDATION.md`.
