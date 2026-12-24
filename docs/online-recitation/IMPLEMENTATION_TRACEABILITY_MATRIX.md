# Samma3ly — Online Recitation Platform
# Implementation Traceability Matrix (Requirements → Architecture → Tasks → Tests)

- **Document ID:** ITM-001
- **Status:** `APPROVED & FROZEN` (Gate D Approved `2026-12-09` — Owner verbatim: *"approve Gate D"*)
- **Date:** 2026-12-09
- **Authoritative Sources:** `BUSINESS_REQUIREMENTS_DOCUMENT.md` (`v1.0.0-approved`), `REQUIREMENTS_TRACEABILITY_MATRIX.md` (`RTM-001`), `MASTER_IMPLEMENTATION_PLAN.md` (`MIP-001`), `TEST_STRATEGY.md` (`TST-001`)

---

## 1. Measurable Traceability Coverage Report

| Audit Metric | Verified Count | Coverage | Status |
| :--- | :---: | :---: | :---: |
| Mandatory MVP Functional Requirements (`FR-001`–`FR-063` `Must` + `FR-064` `Should`) mapped to Tasks & Tests | **64 / 64** | **100%** | **PASS** |
| Mandatory Non-Functional Requirements (`NFR-001`–`NFR-028`) mapped to Architecture, Tasks & Tests | **28 / 28** | **100%** | **PASS** |
| Mandatory Business Acceptance Criteria (`AC-001`–`AC-033`) mapped to Verification Scenarios | **33 / 33** | **100%** | **PASS** |
| Mandatory End-to-End Scenarios (`E2E-01`–`E2E-14`) mapped to Tasks & Gate E | **14 / 14** | **100%** | **PASS** |
| Security-Critical Requirements (`NFR-001`–`NFR-008`, `THREAT-001`–`THREAT-014`) with Negative Tests | **14 / 14** | **100%** | **PASS** |
| External/Manual Dependencies (`MAN-001`–`MAN-013`) linked to Dependent Tasks | **13 / 13** | **100%** | **PASS** |
| Implementation Tasks (`T-001`–`T-034`) traced to Approved Requirements / Decisions / ADRs | **34 / 34** | **100%** | **PASS** |
| Orphan `Must` Requirements | **0** | — | **PASS** |
| Unjustified Tasks (no BRD/ADR traceability) | **0** | — | **PASS** |
| Deferred Post-MVP Features Accidentally Included in MVP (`BRD §7.2`, `§8`) | **0** | — | **PASS** |

---

## 2. Functional Requirements Traceability (`FR-001`–`FR-064`)

| Req ID | Decisions | Architecture Components / ADRs | Implementation Task(s) | Acceptance Criteria | Test Scenario(s) | Required Evidence & Release Condition |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **FR-001** | `DEC-002`, `BC-002` | `bootstrap.dart`, `AppRouter`, `ADR-002` | `T-015`, `T-016` | `AC-002` | `TS-015`, `E2E-09` | Offline boot & Airplane Mode UAT PASS |
| **FR-002** | `DEC-001`, `BC-001` | `GoogleOAuthAdapter`, Supabase Auth, `ADR-003` | `T-006`, `T-015`, `T-032` | `AC-001`, `AC-003` | `TS-015`, `TS-032`, `E2E-01` | Real-device Google OAuth login & restart persistence PASS |
| **FR-003** | `DEC-002`, `BC-003` | `profiles` (`is_teacher`/`is_student`), `ADR-002`, `ADR-003` | `T-006`, `T-015`, `T-016` | `AC-004` | `TS-015`, `TS-016` | Onboarding + 2nd capability activation tests PASS |
| **FR-004** | `DEC-002`, `BC-003` | `ModeSwitcherBar`, `StudentShell`, `AppShell`, `ADR-002` | `T-016` | `AC-004`, `AC-033` | `TS-016`, `E2E-08` | Mode switch isolation & RTL tests PASS |
| **FR-005** | `DEC-002`, `BC-002` | Drift `v11` `Users.cloudUserId`, `ADR-004` | `T-005`, `T-015` | `AC-002`, `AC-003` | `TS-005`, `TS-015`, `E2E-10` | Local teacher linked with 0 local data loss |
| **FR-006** | `DEC-001`, `BC-002` | `SupabaseCloudAuthRepo.signOut`, `FcmPushAdapter` | `T-015`, `T-030` | `AC-003` | `TS-015`, `TS-030` | Sign-out revokes cloud/FCM while preserving SQLite |
| **FR-007** | `DEC-012`, `BC-002` | `lifecycle-action: delete_cloud_account`, `ADR-008` | `T-011`, `T-015` | `AC-029` | `TS-011`, `TS-015`, `E2E-14` | 0 cloud blobs + auth user deleted + local SQLite intact |
| **FR-008** | `DEC-012` | `profiles` guardian consent columns + Onboarding UI | `T-006`, `T-015` | `AC-029` | `TS-015` | Minor consent timestamped; parent-operated guidance verified (`MAN-011`) |
| **FR-009** | `DEC-003` | `invite_codes`, `rpc_generate_invite_code`, `ADR-008` | `T-006`, `T-008`, `T-017` | `AC-001`, `AC-005` | `TS-008`, `TS-009`, `TS-017`, `E2E-14` | Revoking invalidates old code without breaking active students |
| **FR-010** | `DEC-003` | `rpc_lookup_invite_code`, `rpc_redeem_invite_code` | `T-008`, `T-017` | `AC-001`, `AC-005`, `AC-006` | `TS-008`, `TS-017`, `E2E-14` | Teacher preview + pending link created |
| **FR-011** | `DEC-002`, `DEC-003` | `CHECK (teacher_id <> student_id)`, partial unique indexes | `T-006`, `T-008`, `T-009`, `T-017` | `AC-004`, `AC-006` | `TS-009`, `TS-017`, `E2E-08` | Server rejects self-link, invalid code, and 2nd active/pending link |
| **FR-012** | `DEC-003` | `rpc_respond_connection_request`, `rpc_cancel_connection_request` | `T-008`, `T-017` | `AC-005` | `TS-008`, `TS-017`, `E2E-14` | Approve/reject/cancel transitions verified |
| **FR-013** | `DEC-004`, `BC-002` | `Students.cloudStudentId` (unique), Link Sheet, `ADR-004` | `T-005`, `T-017` | `AC-001`, `AC-007` | `TS-005`, `TS-017`, `E2E-14` | Mandatory 1:1 local link or create; duplicate link rejected |
| **FR-014** | `DEC-003`, `DEC-004` | `SupabaseRelationshipRepo`, Teacher/Student link views | `T-017` | `AC-001`, `AC-007` | `TS-017` | Connected list & active teacher card verified |
| **FR-015** | `DEC-004`, `DEC-005` | `lifecycle-action: terminate_link`, `ADR-008` | `T-011`, `T-017` | `AC-008` | `TS-011`, `TS-017`, `E2E-14` | Pending blobs purged; open tasks cancelled; published text read-only |
| **FR-016** | `DEC-004` | `Students.cloudStudentId` match on re-approval | `T-017` | `AC-007` | `TS-017` | Reconnecting offers existing local student (0 duplicates) |
| **FR-017** | `DEC-005` | `MushafPages` (604), `JuzQuarters` (240) local & cloud, `ADR-005` | `T-004`, `T-005`, `T-006` | `AC-009` | `TS-004`, `TS-005`, `TS-006` | 6,236/6,236 ayahs gapless, overlap-free, dual-source verified |
| **FR-018** | `DEC-005` | `QuranPortionResolver`, 4-mode `QuranPortionPicker` | `T-014`, `T-018` | `AC-001`, `AC-009`, `AC-011` | `TS-014`, `TS-018`, `E2E-01` | All 4 modes resolve multi-surah segments accurately |
| **FR-019** | `DEC-005` | `recitation_type` + optional notes on picker/draft | `T-014`, `T-018`, `T-021` | `AC-001`, `AC-011` | `TS-018`, `TS-021`, `E2E-01` | New Mem & Revision persisted accurately |
| **FR-020** | `DEC-005` | `recitation_assignments`, `rpc_upsert_assignment`, `rpc_cancel_assignment` | `T-006`, `T-008`, `T-018` | `AC-008`, `AC-010` | `TS-008`, `TS-018`, `E2E-14` | Teacher assignment CRUD/cancel verified |
| **FR-021** | `DEC-005` | Student Assignments tab + pre-filled `/student/record` | `T-018`, `T-021` | `AC-010` | `TS-018`, `E2E-14` | One-tap "ابدأ التسميع" binds `assignment_id` through completion |
| **FR-022** | `DEC-005` | Ad-hoc `/student/record` (`assignmentId = null`) | `T-018`, `T-021` | `AC-011` | `TS-021`, `E2E-01` | Ad-hoc submission works across all 4 modes |
| **FR-023** | `DEC-006`, `DEC-012` | `permission_handler`, first-recording privacy consent | `T-019`, `T-021` | `AC-012` | `TS-019`, `TS-021`, `E2E-01` | Mic permission + Arabic privacy notice before first recording |
| **FR-024** | `DEC-006`, `BC-005` | `RecordAudioRecorderGateway` (AAC-LC mono `.m4a`), `ADR-006` | `T-019`, `T-021` | `AC-001`, `AC-014`, `AC-015` | `TS-019`, `TS-021`, `E2E-01` | **Real-device `AC-015` Tajweed gate PASS**; 15m auto-stop |
| **FR-025** | `DEC-006`, `DEC-007` | Preview player, Re-record, Delete draft | `T-020`, `T-021` | `AC-001`, `AC-013` | `TS-021`, `E2E-01` | Preview seek, overwrite, and `.m4a` delete verified |
| **FR-026** | `BC-004`, `DEC-007` | Drift `OnlineRecitationDrafts` + `LocalRecitationDraftRepo` | `T-005`, `T-021` | `AC-013` | `TS-021`, `E2E-06` | Draft survives app force-close & Airplane Mode |
| **FR-027** | `DEC-006` | `audio_session` interruption + `DeviceStorageChecker` (≥20 MB) | `T-019`, `T-021` | `AC-013` | `TS-019`, `TS-021` | Call/background pause/finalize + low-storage guard PASS |
| **FR-028** | `DEC-006` | Client pre-flight duration (2s–15m) & size (≤10 MB) checks | `T-019`, `T-021` | `AC-014` | `TS-019`, `TS-021` | Out-of-bounds blocked with localized Arabic copy |
| **FR-029** | `DEC-003`, `DEC-005` | `SubmissionSummaryScreen` | `T-022`, `T-023` | `AC-001` | `TS-023`, `E2E-01` | Teacher, portion, type, duration/size confirmed pre-upload |
| **FR-030** | `BC-004`, `DEC-007` | `ResumableAudioUploader` (Direct PUT + TUS > 6 MB), `ADR-007` | `T-022`, `T-023` | `AC-001`, `AC-016` | `TS-022`, `TS-023`, `E2E-06` | Progress, cancel, TUS resume & retry after disconnect PASS |
| **FR-031** | `DEC-007` | `initiate-upload` + `finalize-submission` + `ftyp` check | `T-010`, `T-022` | `AC-016` | `TS-010`, `TS-022`, `E2E-06` | Never `submitted` before server audio+metadata confirmation |
| **FR-032** | `DEC-007` | `UNIQUE(client_submission_id)` + idempotent retry | `T-006`, `T-010`, `T-022` | `AC-016` | `TS-010`, `TS-022`, `E2E-06` | Retries/double-taps produce exact count = 1 row |
| **FR-033** | `DEC-007`, `DEC-010` | `lifecycle-action: withdraw_submission` | `T-011`, `T-023` | `AC-017` | `TS-011`, `TS-023` | `submitted` withdrawn & blob purged; `in_review`/`evaluated` → `409` |
| **FR-034** | `DEC-007` | `StudentSubmissionsScreen` (20/page paginated) | `T-023` | `AC-001`, `AC-018`, `AC-019` | `TS-023`, `E2E-01` | Paginated history with all statuses & badges |
| **FR-035** | `DEC-007`, `DEC-005` | One-tap retake (`parent_submission_id`, `attempt_number`, `assignment_id`) | `T-006`, `T-010`, `T-023` | `AC-010`, `AC-018` | `TS-023`, `E2E-14` | Linked retake chain verified end-to-end |
| **FR-036** | `DEC-008` | `TeacherInboxScreen` (async cloud query) | `T-024` | `AC-001`, `AC-019` | `TS-024`, `E2E-02` | Submissions arrive while teacher offline/killed |
| **FR-037** | `DEC-005`, `DEC-008`, `DEC-010` | Inbox Card metadata + `AudioRetentionFormatter` | `T-014`, `T-024` | `AC-019`, `AC-031` | `TS-014`, `TS-024`, `E2E-02` | All required fields & expiry countdown rendered |
| **FR-038** | `DEC-008` | Inbox status/student/type filters + 20/page pagination | `T-024` | `AC-019` | `TS-024` | Filters & pagination verified |
| **FR-039** | `DEC-007`, `DEC-008` | `rpc_start_submission_review` (`in_review`) + draft resume | `T-008`, `T-024`, `T-025` | `AC-017`, `AC-021` | `TS-008`, `TS-025`, `E2E-03` | Locks withdrawal & resumes draft across restarts |
| **FR-040** | `BC-001`, `DEC-010` | `get-audio-url` (10m TTL) + `LruAudioCacheRepository` (150 MB) | `T-010`, `T-020`, `T-025` | `AC-020`, `AC-028` | `TS-010`, `TS-020`, `E2E-03` | 0 bytes repeat egress on 2nd+ playback |
| **FR-041** | `DEC-008` | `JustAudioPlayerGateway` + speed (`0.75×`–`1.5×`) & ±5s skip | `T-020`, `T-025` | `AC-001`, `AC-020` | `TS-020`, `TS-025`, `E2E-03` | Playback, seek, replay, speed verified |
| **FR-042** | `DEC-008` | `evaluation_timestamp_notes` + Teacher Timestamp Editor | `T-006`, `T-025` | `AC-001`, `AC-021` | `TS-025`, `E2E-03` | 0..N timestamp notes (Ayah/category) CRUD & seek |
| **FR-043** | `BC-002`, `DEC-008` | `ScoreField`, `GradeUtils`, `RecitationOutcome` (`اجتاز`/`يُعاد`) | `T-008`, `T-025` | `AC-001`, `AC-022` | `TS-025`, `E2E-03` | Exact 4-criteria scale parity + outcome-only allowed |
| **FR-044** | `DEC-008` | Teacher Evaluation Draft persistence (cloud + local mirror) | `T-007`, `T-025` | `AC-021` | `TS-025`, `E2E-03` | Survives force-kill; hidden from student via RLS |
| **FR-045** | `DEC-005`, `DEC-008`, `DEC-010` | `rpc_publish_evaluation` (+14d expiry, assignment sync, notify) | `T-008`, `T-025` | `AC-001`, `AC-022`, `AC-024` | `TS-008`, `TS-025`, `E2E-04` | Atomic idempotent publication verified |
| **FR-046** | `DEC-008`, `DEC-009` | `rpc_edit_published_evaluation` (`edit_version`, `"تم التعديل"`) | `T-008`, `T-025` | `AC-023`, `AC-024` | `TS-008`, `TS-009`, `TS-025`, `E2E-04` | Version increments, student notified, local session updated |
| **FR-047** | `DEC-008` | `StudentEvaluationDetailScreen` | `T-026` | `AC-001`, `AC-023` | `TS-026`, `E2E-04` | Outcome, `"تم التعديل"`, scores, general & timestamp notes visible |
| **FR-048** | `DEC-008` | Tap-to-seek timestamp chips → `just_audio.seek` | `T-020`, `T-026` | `AC-001`, `AC-021` | `TS-026`, `E2E-05` | Seeks within ±0.5s on real Android device |
| **FR-049** | `DEC-010` | Post-expiry Arabic banner + permanent text history | `T-026` | `AC-031` | `TS-026`, `E2E-12` | Full scores/notes/timestamps readable after blob expiry |
| **FR-050** | `BC-002`, `DEC-009` | `OnlineSessionSyncService` + Drift `v11` `onlineSubmissionId` | `T-005`, `T-027` | `AC-001`, `AC-024` | `TS-027`, `E2E-04` | Auto-upserts 1 local `Session` on publish (0 on raw submit) |
| **FR-051** | `DEC-008`, `DEC-009` | `OnlineSessionSyncService` idempotent update on edit | `T-027` | `AC-024` | `TS-027`, `E2E-04` | Session count remains 1 after post-pub edit |
| **FR-052** | `BC-002`, `DEC-009` | `Sessions.source = 'online_recitation'` + UI `أونلاين` badge | `T-005`, `T-028` | `AC-001`, `AC-024` | `TS-028`, `E2E-04` | Visible in Student Details, Sessions, Dashboard, Reports |
| **FR-053** | `BC-002`, `DEC-005`, `DEC-009` | `SessionDao` `يُعاد` guard + `ProgressConfirmSheet` (`ADR-005`) | `T-027` | `AC-025` | `TS-027`, `E2E-04`, `E2E-14` | 0 progress on `يُعاد`; quick confirmation for `MemorizedRanges`/`JuzQuarterProgress` |
| **FR-054** | `BC-002`, `DEC-009` | `v11` `BackupService` link-metadata boundary (`ADR-011`) | `T-028` | `AC-026` | `TS-028`, `E2E-09` | Exports local + link meta; excludes audio/tokens/drafts |
| **FR-055** | `BC-002`, `DEC-009` | Prerequisite `BackupService` 5-table + `_db.transaction` fix | `T-002` | `AC-026` | `TS-002`, `E2E-09` | All 17 tables round-trip atomically; pre-v10 backups valid |
| **FR-056** | `DEC-011`, `DEC-005`, `DEC-010` | `notifications` table + `NotificationsScreen` (all 9+ events) | `T-006`, `T-008`, `T-029` | `AC-030` | `TS-029`, `E2E-02`, `E2E-14` | Persistent feed, unread badge & deep-link verified |
| **FR-057** | `DEC-011` | `SupabaseRealtimeManager` (foreground filtered `notifications`) | `T-007`, `T-029` | `AC-030` | `TS-029`, `E2E-04` | Live UI refresh while foregrounded |
| **FR-058** | `BC-001`, `DEC-011` | `dispatch-push` Edge Fn + `FcmPushAdapter` (Firebase Spark `$0`) | `T-012`, `T-030`, `T-032` | `AC-030` | `TS-012`, `TS-030`, `E2E-02` | Metadata-only FCM push received on Android at `$0` |
| **FR-059** | `DEC-011` | Graceful degradation in `dispatch-push` & `FcmPushAdapter` | `T-012`, `T-029`, `T-030` | `AC-030` | `TS-012`, `TS-030`, `E2E-13` | Full workflow completes with OS notifications disabled |
| **FR-060** | `BC-001`, `DEC-010` | `retention-sweep` + `0007_pg_cron` + GHA `ops-maintenance.yml` | `T-013`, `T-032` | `AC-016`, `AC-031` | `TS-013`, `TS-032`, `E2E-12` | Automated 14d/60d/24h purge & day 7/14/45 reminders PASS |
| **FR-061** | `BC-001`, `DEC-010` | 150 MB `LruAudioCacheRepository` + `AudioExportHelper` | `T-020`, `T-025`, `T-026` | `AC-020`, `AC-031` | `TS-020`, `TS-026`, `E2E-12` | Bounded LRU cache + Save copy w/ privacy notice |
| **FR-062** | `BC-001`, `DEC-006`, `DEC-010` | `quota_config` + `initiate-upload` / `finalize-submission` | `T-006`, `T-010`, `T-022` | `AC-014`, `AC-032` | `TS-010`, `TS-022`, `E2E-11` | Server rejects 4th/day, 26th/30d, 6th pending, >10 MB |
| **FR-063** | `BC-001`, `DEC-010` | `ops_heartbeat` 75% warning + 90% upload circuit breaker | `T-006`, `T-010`, `T-013`, `T-031` | `AC-032` | `TS-010`, `TS-013`, `E2E-11` | 75% alert; 90% graceful `503` while reads/offline continue |
| **FR-064** *(Should)* | `BC-001`, `DEC-010` | `rpc_get_operator_health` + `OperatorHealthScreen` | `T-008`, `T-031` | `AC-032` | `TS-031` | Operator-only health overview displays storage/sweep status |

---

## 3. Non-Functional Requirements Traceability (`NFR-001`–`NFR-028`)

| NFR ID | Architecture Enforcement | Implementing Task(s) | Verification Scenario(s) |
| :--- | :--- | :--- | :--- |
| **NFR-001** | 100% RLS forced (`0005`) + `SECURITY DEFINER` RPCs (`0006`) | `T-007`, `T-008`, `T-009` | `TS-009` (`AC-027`), `E2E-07`, `E2E-08` |
| **NFR-002** | Explicit `teacher_id`/`student_id` ownership RLS | `T-007`, `T-009`, `T-010` | `TS-009`, `TS-010`, `E2E-07`, `E2E-08` |
| **NFR-003** | DB `CHECK (teacher_id <> student_id)` + `trg_profiles_guard` | `T-006`, `T-007`, `T-008`, `T-009` | `TS-009`, `E2E-08` (`AC-004`, `AC-027`) |
| **NFR-004** | Private bucket `recitations` + 10m signed URL (`get-audio-url`) | `T-006`, `T-007`, `T-010`, `T-032` | `TS-010`, `TS-032`, `E2E-07` (`AC-028`) |
| **NFR-005** | Server `ftyp` magic-byte, 10 MB, 15m, canonical Quran checks | `T-006`, `T-008`, `T-010` | `TS-008`, `TS-010` (`AC-009`, `AC-014`) |
| **NFR-006** | 10 failed invite attempts/hr (`invite_redeem_attempts`) + quotas | `T-006`, `T-008`, `T-009`, `T-010` | `TS-009`, `TS-010` (`AC-005`, `AC-032`) |
| **NFR-007** | Zero secrets in Git/APK; Supabase & GH Secrets only | `T-003`, `T-012`, `T-030`, `T-031`, `T-034` | `TS-031`, `TS-034` (`AC-028`) |
| **NFR-008** | HTTPS/WSS TLS 1.2+ enforced; static audit blocks non-TLS URLs | `T-003`, `T-031`, `T-032` | `TS-031`, `TS-032` (`AC-028`) |
| **NFR-009** | Zero phone/address/parent-phone columns in `public.profiles` | `T-006`, `T-015`, `T-017` | `TS-006`, `TS-017` (`AC-029`) |
| **NFR-010** | Pre-recording Arabic disclosure + point-of-use `RECORD_AUDIO` | `T-019`, `T-021` | `TS-019`, `TS-021`, `E2E-01` (`AC-012`) |
| **NFR-011** | Minor guardian consent constraint & parent Student Mode UI | `T-006`, `T-015` | `TS-015` (`AC-029`) |
| **NFR-012** | Static generic Arabic FCM titles + opaque entity UUIDs only | `T-012`, `T-030` | `TS-012`, `E2E-02` (`AC-030`) |
| **NFR-013** | Physical `storage.remove()` in `lifecycle-action` & `retention-sweep` | `T-011`, `T-013` | `TS-011`, `TS-013`, `E2E-12`, `E2E-14` (`AC-029`, `AC-031`) |
| **NFR-014** | Local `OnlineRecitationDrafts` + teacher draft cloud/local mirror | `T-005`, `T-021`, `T-025` | `TS-021`, `TS-025`, `E2E-03`, `E2E-06` |
| **NFR-015** | `UNIQUE(client_submission_id)`, `UNIQUE(online_submission_id)` | `T-005`, `T-006`, `T-010`, `T-022`, `T-027` | `TS-010`, `TS-022`, `TS-027`, `E2E-04`, `E2E-06` |
| **NFR-016** | Two-phase upload + 24h `upload_intents` orphan purge | `T-010`, `T-013`, `T-022` | `TS-010`, `TS-013`, `E2E-06` (`AC-016`, `AC-031`) |
| **NFR-017** | Offline-first boot + Arabic outage/90%-breaker banners | `T-003`, `T-015`, `T-022`, `T-031` | `TS-015`, `TS-022`, `E2E-09`, `E2E-11` |
| **NFR-018** | Core workflows 100% independent of Realtime & FCM | `T-012`, `T-029`, `T-030` | `TS-012`, `TS-029`, `TS-030`, `E2E-13` |
| **NFR-019** | Local `.m4a` `moov` seek + cached playback (≤1s start / ≤500ms seek) | `T-019`, `T-020`, `T-025`, `T-026` | `TS-019` (`AC-015`), `E2E-05` (`AC-021`) |
| **NFR-020** | Paginated 20/page queries on Inbox, History, Assignments, Feed | `T-018`, `T-023`, `T-024`, `T-029` | `TS-018`, `TS-023`, `TS-024`, `TS-029` |
| **NFR-021** | 150 MB LRU `AudioCacheRepository` + local self-replay (0 repeat egress) | `T-020`, `T-022`, `T-025`, `T-026` | `TS-020`, `E2E-03`, `E2E-05` (`AC-020`) |
| **NFR-022** | AAC-LC mono `.m4a` ≤1.6 MB / 4 min verified via `AC-015` | `T-019` | `TS-019` (`AC-015`) |
| **NFR-023** | Pure `lib/domain/` with 0 SDK imports (audited by `security_static_audit.ps1`) | `T-003`, `T-014`, `T-031` | `TS-014`, `TS-031` |
| **NFR-024** | Append-only Drift `v11` + `drift: 2.34.0` pin + `SchemaVerifier` | `T-003`, `T-005` | `TS-005`, `E2E-10` |
| **NFR-025** | 5-layer test pyramid (Unit, Widget, `pgTAP`, Deno, Two-Device E2E) | `T-001`–`T-034` | `TS-001`–`TS-034`, `E2E-01`–`E2E-14` |
| **NFR-026** | Strict `docs/DESIGN_SPEC.md` & `ar_SA` RTL fidelity | `T-003`, `T-015`–`T-018`, `T-021`, `T-023`–`T-029` | `TS-016`–`TS-029`, `AC-033` |
| **NFR-027** | Typed `AppError` Arabic mapper (zero raw English errors) | `T-003`, `T-031` | `TS-003`, `TS-031` (`AC-033`) |
| **NFR-028** | ≥44 px touch targets, Arabic semantics, ≤3-step onboarding | `T-015`, `T-016`, `T-021`, `T-025` | `TS-015`, `TS-016`, `TS-021`, `AC-033` |
