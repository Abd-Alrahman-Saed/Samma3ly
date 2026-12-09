# Samma3ly — Online Recitation Platform
# Data Migration & Backward Compatibility Strategy

- **Document ID:** DMS-001
- **Status:** `APPROVED & FROZEN` (Gate C Approved `2026-12-09` — Owner verbatim: *"approve Gate C"*; Technical Review Errata `v1.0.1` applied for `F-002`, `F-003`)
- **Date:** 2026-12-09
- **Authoritative BRD Baseline:** `BUSINESS_REQUIREMENTS_DOCUMENT.md` (`v1.0.0-approved`)
- **Governing ADRs:** `ADR-004`, `ADR-005`, `ADR-011`

---

## 1. Core Migration Invariants

1. **Zero Data Loss on Existing Installations (`BC-002`, `AC-002`):** Existing v10 Android users upgrading to the online-capable APK (`com.samma3ly.app`, same release keystore) retain 100% of their `Users`, `Students`, `Groups`, `GroupMembers`, `GroupScheduleSlots`, `ScheduleExceptions`, `Sessions`, `SessionAttendances`, `SessionMemorizations`, `SessionRevisions`, `SessionEvaluations`, `Schedules`, `Goals`, `MemorizedRanges`, and `JuzQuarterProgress`.
2. **Never Rewrite Historical Migration Semantics (`v1`–`v10`):** Existing `v1`–`v10` blocks in `lib/data/local/database/app_database.dart` remain semantically unchanged; only an append-only `v11` block is added, with the single mandatory Drift forward-compatibility update appending `sessions.onlineSubmissionId, sessions.source` to `v4`'s `TableMigration(sessions, newColumns: [...])` (`§2.1` below) so `v1..v3 → v11` jumps do not crash (`NFR-024`).
3. **Zero Unsolicited Cloud Upload (`NFR-009`, `DEC-012`):** Upgrading the app or signing in with Google **NEVER** automatically uploads existing local `Students`, `Sessions`, `Groups`, or student PII (`phone`, `address`, `parentName`, `parentPhone`) to Supabase.
4. **Offline-Only Users Untouched (`RULE-002`):** Teachers who never sign in with Google stay in Offline Teacher Mode with zero login prompt, zero network calls, and full local functionality.

---

## 2. Local Drift Schema Migration Specification (`v10 → v11`)

### 2.1 `app_database.dart` Guarding Rules
Following Samma3ly's proven migration guard conventions (`app_database.dart:68-260`):
- `Users`, `Students`, `Sessions`, and `SessionMemorizations` have existed since `v1` (`onCreate`) and are **never** created via `m.createTable(...)` in `v2..v10` (note: `Sessions` was altered via `TableMigration` in `v4`, which runs inside `v4` using live columns!).
- **CRITICAL DRIFT TRAP CHECK (`v4` `TableMigration(sessions)`):** Look at `app_database.dart:128-131`! In `v4`, `m.alterTable(TableMigration(sessions, newColumns: [sessions.groupId, sessions.sessionType, sessions.occurrenceDate]))` rebuilds `sessions` using the **current live Dart `Sessions` class** and copies every column **not** listed in `newColumns` via `SELECT col FROM old_sessions`.
  - Therefore, TWO coordinated rules are mandatory:
    1. Append `sessions.onlineSubmissionId` and `sessions.source` to `v4`'s `TableMigration(sessions, newColumns: [...])` so `v1→v11`, `v2→v11`, and `v3→v11` upgrades (and existing `test/migration_test.dart` tests!) do not fail with `no such column: online_submission_id`.
    2. Guard adding `sessions.onlineSubmissionId` and `sessions.source` in `v11` with `if (from >= 4)` (just like `v5`/`v7`/`v8`/`v9` do for `session_attendances` and `group_schedule_slots`) so `v3→v11` does not hit `duplicate column name`.
  - By contrast, `users`, `students`, and `session_memorizations` were NEVER recreated in `v4..v10`, so their `v11` changes use standard `if (from < 11 && to >= 11)`. Also create `uq_students_cloud_student_id` and `uq_sessions_online_submission_id` in **both** `onCreate` and `v11` `onUpgrade`.

### 2.2 Exact `v11` `onUpgrade` Sequence

```dart
if (from < 11 && to >= 11) {
  await transaction(() async {
    // 1) Additive nullable columns on v1-origin tables (not recreated by v4)
    await m.addColumn(users, users.cloudUserId);
    await m.addColumn(students, students.cloudStudentId);
    await m.addColumn(students, students.cloudLinkId);

    // 2) Sessions was rebuilt via TableMigration in v4; only add columns if from >= 4
    if (from >= 4) {
      await m.addColumn(sessions, sessions.onlineSubmissionId);
      await m.addColumn(sessions, sessions.source);
    }

    // 3) Create partial unique indexes for SQLite 1:1 cloud bridges (nullable columns)
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS uq_students_cloud_student_id '
      'ON students (cloud_student_id) WHERE cloud_student_id IS NOT NULL',
    );
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS uq_sessions_online_submission_id '
      'ON sessions (online_submission_id) WHERE online_submission_id IS NOT NULL',
    );

    // 4) Drop UNIQUE constraint from session_memorizations.session_id & add sort_order (OQ-001)
    await m.alterTable(TableMigration(
      sessionMemorizations,
      newColumns: [sessionMemorizations.sortOrder],
    ));

    // 5) Create 4 net-new v11 tables
    await m.createTable(mushafPages);
    await m.createTable(juzQuarters);
    await m.createTable(onlineRecitationDrafts);
    await m.createTable(audioCacheEntries);

    // 6) Seed verified 604-page & 240-quarter Madinah Hafs lookup tables
    await _seedMushafPages();
    await _seedJuzQuarters();
  });
}
```
And in `onCreate`: call `await _seedMushafPages(); await _seedJuzQuarters();` right after `_seedJuzRanges()`.

> **SQLite Unique-Index Detail:** In Drift, defining `.unique()` on a nullable column works in SQLite (`NULL != NULL`), and explicit `CREATE UNIQUE INDEX ... WHERE col IS NOT NULL` makes the partial uniqueness guarantee crystal clear and compatible with `ALTER TABLE ADD COLUMN` (note: SQLite **forbids** `ALTER TABLE ADD COLUMN ... UNIQUE` directly! Adding a plain nullable column via `m.addColumn` followed by `CREATE UNIQUE INDEX` is the **only** valid SQLite pattern without recreating `students` and `sessions`!). This prevents a classic SQLite runtime crash on `v10 → v11`!

### 2.3 Drift Schema Verification Workflow (`NFR-024`)
Every migration step MUST keep exact pins `drift: 2.34.0` + `drift_dev: 2.34.0` and run:
1. `dart run drift_dev schema dump lib/data/local/database/app_database.dart drift_schemas/` (generates `drift_schemas/drift_schema_v11.json`)
2. `dart run drift_dev schema generate drift_schemas/ test/generated_migrations/` (generates `schema_v11.dart`)
3. Scoped `build_runner` matching `.github/workflows/ci.yml`
4. `flutter test test/migration_test.dart` covering:
   - `v10 → v11` isolated step with representative populated fixture (existing teacher, students, groups, group schedule slots, individual & group sessions, memorizations, multiple revisions, evaluations, goals, schedules, `MemorizedRanges`, `JuzQuarterProgress`).
   - Direct jump tests: `v1 → v11`, `v3 → v11` (explicitly verifying the `from >= 4` guard on `Sessions`!), `v4 → v11`, `v9 → v11`.
   - Asserting `PRAGMA foreign_keys = 1`, `MushafPages` has 604 distinct pages, `JuzQuarters` has 240 distinct quarters, existing `SessionMemorizations` rows preserve `sortOrder = 0` and now permit inserting a 2nd surah segment for the same `sessionId`, and `Students.cloudStudentId` rejects duplicate non-null UUIDs while allowing multiple `NULL` offline students.

---

## 3. Prerequisite `BackupService` Hardening & Compatibility (`FR-054`, `FR-055`, `ADR-011`)

### 3.1 Existing Defect Remediation (Executed Before Online Link Metadata Ships)
In `lib/domain/services/backup_service.dart`:
1. Inject `GroupDao` and `JuzQuarterProgressDao` into `BackupService` (and wire in `lib/providers.dart`).
2. Add the 5 omitted tables to `BackupData`: `groups`, `groupMembers`, `groupScheduleSlots`, `scheduleExceptions`, `juzQuarterProgress` (defaulting to empty lists `const []` in `fromJson` so **pre-v10 and v10 legacy backup files restore seamlessly**!).
3. Wrap the entire `restore()` delete + insert sequence in `await _db.transaction(() async { ... })` so any malformed JSON or FK error rolls back atomically with **zero partial corruption** of the user's live DB.
4. Enforce strict reverse-FK deletion order while **preserving static seeded reference tables** (`surahs`, `mushaf_pages`, `juz_quarters`) untouched — because `mushaf_pages` and `juz_quarters` FK-reference `surahs` with `PRAGMA foreign_keys = ON`, deleting `surahs` would throw SQLite FK error `787`! Delete ONLY user-data tables in order:
   `scheduleExceptions` → `groupScheduleSlots` → `groupMembers` → `sessionEvaluations` → `sessionRevisions` → `sessionMemorizations` → `sessionAttendances` → `memorizedRanges` → `juzQuarterProgress` → `goals` → `schedules` → `sessions` → `groups` → `students` → `juzSurahRanges` → `users` (and upsert `surahs` via `insertOnConflictUpdate` only if absent, never `DELETE FROM surahs`).
5. **Backup Boundary for `v11` (`RULE-018`):**
   - **Included:** All 17 local teacher tables + new link metadata columns (`Users.cloudUserId`, `Students.cloudStudentId`, `Students.cloudLinkId`, `Sessions.onlineSubmissionId`, `Sessions.source`, `SessionMemorizations.sortOrder`).
   - **Explicitly Excluded:** `OnlineRecitationDrafts` (ephemeral device audio paths), `AudioCacheEntries` (rebuildable cache), `MushafPages` / `JuzQuarters` (static seeded tables — preserved untouched during restore), cloud audio blobs, and OAuth/FCM tokens.

### 3.2 Backward Compatibility Test Matrix for `BackupService`

| Backup Source Version | Expected Restore Result on `v11` App |
| :--- | :--- |
| Pre-`v4` JSON (no `sessionAttendances`, no `groups`) | Succeeds atomically; recovers `attendanceStatus` into `session_attendances`; `groups`/`juzQuarterProgress` empty; `source = 'local'`; `cloud*` = `null`. |
| `v4`–`v9` JSON (`revision*Score` on `evaluations`) | Succeeds atomically; migrates legacy revision scores to first `SessionRevisions` row; preserves all existing records. |
| `v10` JSON (missing 5 tables) | Succeeds atomically; preserves all backed-up rows; `sortOrder = 0` on `SessionMemorizations`. |
| `v11` Hardened JSON (all 17 tables + link metadata) | Full round-trip lossless restore of all 17 tables + cloud link metadata; static `MushafPages`/`JuzQuarters` intact; zero OAuth/FCM tokens in exported JSON. |
| Corrupted / truncated JSON | Throws localized `AppError`; transaction rolls back completely; pre-existing live DB remains 100% intact. |

---

## 4. Existing Teacher Opt-In Linking & Privacy Boundary

| Local Entity | Stays 100% Local | May Link to Cloud (Explicit User Action Only) |
| :--- | :--- | :--- |
| `Users` (`fullName`, offline row) | Yes | On explicit Google Sign-In + Teacher activation: sets `Users.cloudUserId = auth.uid()`. |
| `Students` (`phone`, `address`, `parentName`, `parentPhone`, `age`, `level`, progress) | **Always 100% local (`NFR-009`)** | Only after teacher explicitly approves a student's invite request and picks that local student in the Link Sheet (`FR-013`): writes `Students.cloudStudentId` & `cloudLinkId` locally. Zero local PII is sent to Supabase. |
| `Sessions`, `Groups`, `Goals`, `Schedules`, `MemorizedRanges`, `JuzQuarterProgress` | **Always 100% local** | One-way inbound only: published online evaluations upsert a linked local `Session` (`Sessions.onlineSubmissionId`) on the teacher's device (`FR-050`). |

---

## 5. Migration Failure Handling & Rollback Strategy

1. **Pre-Upgrade Safety:** Because `onUpgrade` wraps the entire `v11` block inside SQLite `await transaction(() async { ... })`, any mid-migration failure rolls SQLite back cleanly to the intact `v10` database without partial schema mutations.
2. **Release Keystore Continuity (`android/app/build.gradle.kts`):** Release APKs MUST continue using the exact `applicationId = "com.samma3ly.app"` and the owner's untracked `android/key.properties` / `samma3ly-release.jks` so Android performs an in-place upgrade over `1.0.0+2` preserving `<appDocs>/quran_management.db`.
3. **Cloud Schema Rollback:** Cloud PostgreSQL migrations live in version-controlled `supabase/migrations/0001..0007.sql`. Every migration is tested locally (`supabase db reset` + `rls_security_test.sql`) and on staging before production apply. Prior to applying production migrations, take a manual logical `pg_dump` snapshot.
4. **User-Initiated Recovery:** If a teacher ever needs to revert to offline-only operation, signing out (`FR-006`) or deleting their cloud account (`FR-007`) returns the app immediately to Offline Teacher Mode with 100% of local SQLite data intact.
