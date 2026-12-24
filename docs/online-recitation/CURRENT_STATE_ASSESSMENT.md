# Samma3ly — Current State Assessment

- **Document ID:** CSA-001
- **Status:** `APPROVED & FROZEN` (Gate A Baseline Frozen With `BRD v1.0.0-approved` — `2026-12-09`)
- **Date:** 2026-12-09
- **Repository:** `https://github.com/Abd-Alrahman-Saed/Samma3ly`
- **Inspected Baseline:** Branch `main` at commit `7cc6c68` (`إصلاح فشل إنشاء/استعادة النسخة الاحتياطية`), documentation branch `docs-online-recitation-brd`
- **Toolchain Verified:** Flutter `3.44.6`, Dart `3.12.2`, DevTools `2.57.0`

---

## 1. Executive Summary

Samma3ly (`quran_mobile`, Android package `com.samma3ly.app`, version `1.0.0+2`) is a mature, offline-first, Arabic-only (RTL) Flutter mobile application built for a single Quran teacher to manage students, individual and group (*halaqah*) recitation sessions, 4-criteria evaluations, memorization progress, goals, schedules, local reminders, reports, and JSON backups.

The codebase has strong architectural discipline: strict Drift schema migrations (`v1` through `v10`), a layered architecture (`core/`, `data/`, `domain/`, `features/`), Riverpod dependency injection, `go_router` navigation, a formally specified visual design system (`docs/DESIGN_SPEC.md`), and a solid automated test suite (189/189 functional/DAO/migration/service/widget tests passing).

However, the application is currently **100% local and single-teacher**: it declares no `INTERNET` or `RECORD_AUDIO` Android permissions, has no cloud backend or remote auth, uses local auto-increment integer primary keys across all 17 SQLite tables, has no `Student` role or student UX, and exhibits specific technical debt (notably incomplete table coverage in `BackupService` and dual session/progress representations) that must be respected and managed when integrating online recitation.

---

## 2. Repository Governance & Authoritative Documents

- **Agent/Repo Instruction Files:** None (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md` are absent). `.claude/settings.local.json` exists for local tooling settings.
- **Authoritative In-Repo Documents:**
  - `docs/DESIGN_SPEC.md` — Sole authoritative visual design specification (supersedes `docs/UI_DESIGN_SYSTEM.md`). Mandates Arabic (`ar_SA`) RTL, light mode only, `Cairo` body font + `Reem Kufi` display font, custom SVG stroke icons (`lib/core/icons/app_icons.dart`), `#FAF8F3` app background, `#1B5E4A` brand primary, `#C9A227` accent, flat `elevation: 0` bordered cards (`#EEE8DA`).
  - `docs/IMPLEMENTATION_PLAN.md` — Historical unified plan documenting Sprint 0–4 and post-launch refinements (`ح.1`–`ح.14`), including strict append-only Drift migration discipline and scoped `build_runner` invocation rules.
  - `.github/workflows/ci.yml` — Windows CI pipeline running scoped `build_runner`, `flutter analyze`, `flutter test`, and `flutter build apk --debug`.
  - `README.md` — Accurately reflects current offline teacher capabilities and lists online recitation (recorded audio + live calls) and student/parent modes as future roadmap items.

---

## 3. Verified Technology Stack & Build/Test Baseline

### 3.1 Core Dependencies (`pubspec.yaml`)

| Category | Package / Tool | Version Constraint | Notes |
| :--- | :--- | :--- | :--- |
| Framework | Flutter / Dart | SDK `>=3.2.0 <4.0.0` (verified `3.44.6` / `3.12.2`) | Localization `ar_SA` only (`lib/app.dart`) |
| State & DI | `flutter_riverpod` | `^2.5.1` | Centralized providers in `lib/providers.dart` |
| Routing | `go_router` | `^14.2.0` | `lib/core/router/app_router.dart` |
| Local DB | `drift` + `drift_dev` | **Exact pin `2.34.0`** | Pin is load-bearing for `drift_dev` schema verification |
| SQLite | `sqlite3` / `sqlite3_flutter_libs` | `^3.0.0` / `^0.5.0` | Native local DB at `<appDocs>/quran_management.db` |
| Codegen | `freezed`, `json_serializable`, `build_runner` | `^3.2.5`, `^6.14.1`, `^2.4.9` | Requires scoped `--build-filter` flags (see `.github/workflows/ci.yml`) |
| Notifications | `flutter_local_notifications` + `timezone` | `^22.1.0`, `^0.11.1` | Local scheduled reminders only |
| Utilities | `uuid`, `crypto`, `cryptography`, `share_plus`, `url_launcher`, `shared_preferences`, `flutter_svg` | Various | `uuid`, `crypto`, `cryptography` are currently unused or legacy |

### 3.2 Build & Test Verification Baseline (`2026-12-09`)

| Check | Command | Result | Details |
| :--- | :--- | :--- | :--- |
| Static Analysis | `flutter analyze` | **PASS** (exit 0) | 0 errors, 0 warnings; 2 pre-existing `info` lints (`use_build_context_synchronously` in `lib/features/settings/screens/settings_screen.dart:102,115`). |
| Automated Tests | `flutter test` | **PARTIAL** (189 PASS / 8 FAIL) | All 189 unit, DAO, migration (`v1`–`v10`), repository, service, and screen tests pass. All 8 failures are ~0.18% pixel diffs in `test/widgets/shared_widgets_golden_test.dart` (font-rendering variance). |
| Working Tree Hygiene | `git status -s` | 7 pre-existing unstaged desktop registrant files | `linux/flutter/*`, `macos/Flutter/*`, `windows/flutter/*` — preserved untouched. |

---

## 4. Application Architecture & Existing Capabilities

### 4.1 Layered Structure

```text
lib/
├── main.dart, bootstrap.dart, app.dart, providers.dart
├── core/         # Constants, 9 enums, AppError, AppIcons, go_router, PasswordHasher (unused),
│                 # NotificationService, theme tokens, utils (date/error/grade/quran), shared widgets
├── data/
│   ├── local/database/   # AppDatabase (v10), 17 Drift tables, 10 DAOs
│   └── repositories/     # 9 repository implementations
├── domain/
│   ├── entities/         # 13 Freezed immutable domain entities
│   ├── repositories/     # 9 abstract repository contracts
│   └── services/         # 9 domain services (Auth, Backup, Dashboard, GroupSession,
│                         # JuzQuarterProgress, MemorizedRange, Progress, Recurrence, WeeklyCalendar)
└── features/     # 13 feature modules (attendance, auth, calendar, dashboard, goals, groups,
                  # memorization, more, onboarding, reports, schedules, sessions, settings, students)
```

### 4.2 Database Schema (`lib/data/local/database/app_database.dart`, `schemaVersion = 10`)

All 17 tables use local SQLite auto-increment integer primary keys (`IntColumn get id => integer().autoIncrement()()`), and `PRAGMA foreign_keys = ON` is executed on every connection open:

| Domain | Tables | Key Characteristics |
| :--- | :--- | :--- |
| Identity | `Users` | Single teacher row created passwordlessly at setup (`username = 'teacher'`, `role = 'Admin'`, unused random `passwordHash`). |
| Quran Reference | `Surahs` (114 rows), `JuzSurahRanges` (135 verified rows) | Seeded on DB creation. Maps Juz `1..30` to `(surahId, fromAyah, toAyah)`. **No Mushaf page table (`1..604`) and no Juz-quarter-to-Ayah mapping table exist.** |
| Students | `Students` | `fullName`, `age`, `phone`, `address`, `parentName?`, `parentPhone?`, `currentSurahId?`, `lastCompletedSurahId?`, `totalCompletedJuz`, `level`. No cloud UUID column. |
| Sessions & Evaluations | `Sessions`, `SessionAttendances`, `SessionMemorizations`, `SessionRevisions`, `SessionEvaluations` | **Dual model:** Individual sessions (`sessionType = 'فردي'`) use `SessionMemorizations` (1:1), `SessionRevisions` (1:N, labeled, per-revision 4 scores), `SessionEvaluations` (1:1 new-mem 4 scores), plus 1 `SessionAttendances` row (`attendanceStatus`, `recitationOutcome`). Group sessions (`sessionType = 'جماعي'`, `studentId = null`, `groupId != null`) store per-student mem/rev ranges, 4+4 scores, notes, and `recitationOutcome` directly on `SessionAttendances`. |
| Groups & Schedules | `Groups`, `GroupMembers`, `GroupScheduleSlots`, `ScheduleExceptions`, `Schedules` | Supports recurring weekly group slots (fixed times; prayer-anchored times dropped in `v9`) plus one-off individual `Schedules`. |
| Progress & Goals | `MemorizedRanges`, `JuzQuarterProgress`, `Goals` | **Dual progress model:** `MemorizedRanges` (surah/ayah intervals + revision cycle dates) and `ProgressService` (computed from `SessionMemorizations`) coexist with manual `JuzQuarterProgress` (`30 juz × 8 quarters = 240 quarters`, explicitly decoupled from sessions). |

### 4.3 Authentication, Roles & Navigation

- **Auth (`lib/domain/services/auth_service.dart`, `lib/features/auth/providers/auth_provider.dart`):** Passwordless single-teacher onboarding (`setupTeacher(fullName)`). `AuthService.getTeacher()` loads `users.first`; `isLoggedInProvider` returns `teacher != null`.
- **Roles (`lib/core/enums/user_role.dart`):** Only `UserRole.admin` (`'Admin'`) and `UserRole.teacher` (`'Teacher'`). No `Student` role exists.
- **Navigation (`lib/core/router/app_router.dart`, `lib/core/widgets/app_shell.dart`):** Unauthenticated users are redirected to `/setup`. Authenticated teachers enter a 5-tab `AppShell` (`اليوم`, `الحلقات`, `الطلاب`, `التقارير`, `المزيد`). Every route assumes teacher privileges.

### 4.4 Evaluation & Grading Rules (Verified in Code)

- **Four Criteria (`lib/domain/entities/session.dart`, `lib/features/sessions/screens/session_create_screen.dart`):**
  1. `memorizationScore` — **الحفظ** (Memorization)
  2. `tajweedScore` — **التجويد** (Tajweed)
  3. `fluencyScore` — **الطلاقة** (Fluency)
  4. `accuracyScore` — **التشكيل** (Diacritics / Accuracy)
- **Scale & Formula:** Each criterion is scored **0.0 to 10.0** (`lib/core/widgets/score_field.dart`). `finalScore = (sum / 4 * 10).roundToDouble() / 10` (rounded to 1 decimal). `Session.overallScore` averages only evaluated parts (`hasEvaluation == true`).
- **Grade Bands (`lib/core/utils/grade_utils.dart`):** `>= 9.0` ممتاز · `>= 8.0` جيد جداً · `>= 6.5` جيد · `>= 5.0` مقبول · `< 5.0` ضعيف.
- **Quick Decision (`lib/core/enums/recitation_outcome.dart`):** `RecitationOutcome.excellent` (**اجتاز**) or `RecitationOutcome.repeat` (**يُعاد**) — independent teacher judgment, not derived from numeric scores.

### 4.5 Notifications, Reports & Backup/Restore

- **Notifications (`lib/core/services/notification_service.dart`):** Local scheduled notifications via `flutter_local_notifications` for memorization review dates and upcoming group sessions. No push notification SDK or token registration exists.
- **Reports (`lib/features/reports/`):** Aggregates `Session` records (overall trends + per-student report with shareable image card via `share_plus`).
- **Backup & Restore (`lib/domain/services/backup_service.dart`):** Exports/imports JSON files stored in `<appDocs>/backups/` with backward compatibility for pre-`v4` and pre-`v10` backups. **Critical defect identified:** `BackupService` does **not** back up or restore 5 tables (`Groups`, `GroupMembers`, `GroupScheduleSlots`, `ScheduleExceptions`, `JuzQuarterProgress`), and `restore()` deletes/inserts without a transaction (risking FK failures or partial corruption if group/quarter rows exist).

### 4.6 Android Configuration

- `android/app/build.gradle.kts`: Fixed `applicationId = "com.samma3ly.app"`, `namespace = "com.samma3ly.app"`, Java 17 + core library desugaring (`2.1.4`), release signing configured from untracked `android/key.properties` + `samma3ly-release.jks` (verified untracked in Git).
- `android/app/src/main/AndroidManifest.xml`: Currently declares only `POST_NOTIFICATIONS` and `RECEIVE_BOOT_COMPLETED`. Neither `INTERNET`, `ACCESS_NETWORK_STATE`, nor `RECORD_AUDIO` is declared.

---

## 5. Reusable Assets vs. Missing Capabilities

| Area | Reusable As-Is or With Minor Extension | Missing (Required for Online Recitation) |
| :--- | :--- | :--- |
| UI & Design System | `AppTheme`, `AppColors`, `AppIcons`, `AppFormField`, `ScoreField`, `SurahDropdown`, `JuzDropdown`, `StatusBadge`, `EmptyState`, `ErrorBanner`, `ConfirmDialog` | Role/mode switcher UX, Student navigation shell, Teacher Inbox UI, Audio recorder/waveform/preview UI, Audio player with timestamped notes UI |
| Quran Domain | `Surahs` (114), `JuzSurahRanges` (135), `QuranUtils.getAyahCount`, `QuranUtils.rangeLabel` | Mushaf page (`1..604`) mapping (if pages are in scope), Juz-quarter-to-Ayah mapping (if quarters are mapped to Ayahs) |
| Evaluation Domain | 4-criteria (`0..10`) scoring model, `GradeUtils`, `RecitationOutcome` (`اجتاز` / `يُعاد`) | Timestamped audio notes/markers, draft vs. published evaluation lifecycle, student-facing feedback view, retake linkage |
| Persistence & Sync | Drift `AppDatabase` + strict `MigrationStrategy` + `SchemaVerifier` tests | Cloud backend (Postgres + Auth + Storage + RLS), local-to-cloud UUID mapping, offline draft queue & upload state persistence, audio cache management |
| Identity & Access | Local `Users` table for offline teacher continuity | Cloud authentication (Google OAuth), dual teacher/student capability model (`DEC-002`), teacher–student invitation/approval lifecycle (`DEC-003`), local-student linking (`DEC-004`) |
| Notifications | `NotificationService` (local notification channels & Android `POST_NOTIFICATIONS`) | Persistent in-app notification center, Realtime updates, optional FCM push token lifecycle |
| Audio & Network | None | Microphone permission handling, `.m4a` AAC-LC mono recording, lifecycle/interruption handling, chunked/resumable/retryable upload, signed-URL streaming/caching playback |

---

## 6. Key Integration Risks & Technical Debt to Manage

1. **Local Auto-Increment IDs vs. Cloud UUIDs:** Cloud records must use UUIDs; local SQLite tables keep integer PKs to avoid breaking existing foreign keys and backup compatibility, bridged via explicit nullable cloud-ID mapping columns.
2. **`BackupService` Gaps:** Before online features add more local tables (or link local students to cloud IDs), `BackupService` must be documented as covering local offline data only (and its existing 5-table gap tracked so restores cannot silently break linked cloud mappings or fail on FK constraints).
3. **Dual Session & Progress Models:** Online evaluations must map cleanly onto one canonical integration path (decided in `DEC-009`) rather than creating a third parallel session/progress store.
4. **Scoped `build_runner` & Exact `drift 2.34.0` Pin:** New Freezed/Drift models introduced during implementation must follow the scoped `--build-filter` pattern in `.github/workflows/ci.yml` and avoid breaking the `drift 2.34.0` pin.
5. **Golden Test Fragility:** The 8 golden tests in `test/widgets/shared_widgets_golden_test.dart` show environment-sensitive pixel drift; CI/local baselines must be kept synchronized when UI changes begin.
