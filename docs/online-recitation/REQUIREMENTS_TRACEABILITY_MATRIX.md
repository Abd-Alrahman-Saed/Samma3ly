# Samma3ly — Requirements Traceability Matrix (RTM)

- **Document ID:** RTM-001
- **Status:** `APPROVED & FROZEN` (`BRD v1.0.0-approved` — `2026-12-09`)
- **Date:** 2026-12-09
- **Authoritative Source:** `BUSINESS_REQUIREMENTS_DOCUMENT.md` (`v1.0.0-approved`), `DECISION_REGISTER.md` (`DR-001`)

---

## 1. Traceability Overview

Every mandatory requirement (`BR`, `FR`, `NFR`, `RULE`) in the BRD traces backward to an approved Business Objective (`OBJ`), Business Constraint (`BC`), or Decision (`DEC`), and forward to one or more measurable Business Acceptance Criteria (`AC`). Zero orphan `Must` requirements exist.

---

## 2. Business Requirements to Objectives, Constraints, Decisions & Acceptance Criteria

| BR ID | Objective / Constraint | Approved Decision(s) | Functional Reqs | Non-Functional Reqs | Business Rules | Acceptance Criteria | Priority | Release |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :---: | :---: |
| **BR-001** | OBJ-02, BC-001, BC-002, BC-004 | DEC-001, DEC-002 | FR-001, FR-002, FR-005, FR-006 | NFR-007, NFR-008, NFR-017 | RULE-001, RULE-002, RULE-024 | AC-001, AC-002, AC-003 | Must | MVP |
| **BR-002** | OBJ-01, BC-003 | DEC-002 | FR-003, FR-004 | NFR-001, NFR-003, NFR-026 | RULE-003 | AC-001, AC-004 | Must | MVP |
| **BR-003** | OBJ-01, OBJ-06 | DEC-003, DEC-004 | FR-009..FR-016 | NFR-001, NFR-002, NFR-006 | RULE-004..RULE-007 | AC-001, AC-005, AC-006, AC-007, AC-008 | Must | MVP |
| **BR-004** | OBJ-01, OBJ-05 | DEC-005 | FR-017..FR-022 | NFR-005, NFR-024, NFR-025 | RULE-008, RULE-012 | AC-001, AC-009, AC-010, AC-011 | Must | MVP |
| **BR-005** | OBJ-01, OBJ-04, BC-004, BC-005 | DEC-006, DEC-012 | FR-023..FR-028 | NFR-005, NFR-010, NFR-014, NFR-019, NFR-022 | RULE-009 | AC-001, AC-012, AC-013, AC-014, AC-015 | Must | MVP |
| **BR-006** | OBJ-01, BC-004 | DEC-007, DEC-010 | FR-029..FR-035 | NFR-005, NFR-006, NFR-015, NFR-016, NFR-020 | RULE-010, RULE-011, RULE-012 | AC-001, AC-016, AC-017, AC-018 | Must | MVP |
| **BR-007** | OBJ-01, OBJ-04 | DEC-008, DEC-010 | FR-036..FR-041, FR-044 | NFR-004, NFR-014, NFR-019, NFR-020, NFR-021 | RULE-014 | AC-001, AC-019, AC-020 | Must | MVP |
| **BR-008** | OBJ-01, OBJ-04 | DEC-008 | FR-042..FR-046 | NFR-001, NFR-015, NFR-019 | RULE-013, RULE-014, RULE-015 | AC-001, AC-021, AC-022, AC-023 | Must | MVP |
| **BR-009** | OBJ-01, OBJ-04 | DEC-008, DEC-010 | FR-047, FR-048, FR-049 | NFR-004, NFR-019, NFR-021 | RULE-014, RULE-019 | AC-001, AC-021, AC-023, AC-031 | Must | MVP |
| **BR-010** | OBJ-02, OBJ-05, BC-002 | DEC-009 | FR-050..FR-055 | NFR-015, NFR-023, NFR-024, NFR-025 | RULE-015..RULE-018 | AC-001, AC-002, AC-024, AC-025, AC-026 | Must | MVP |
| **BR-011** | OBJ-01, BC-001 | DEC-011 | FR-056..FR-059 | NFR-012, NFR-017, NFR-018, NFR-020 | RULE-021 | AC-001, AC-030 | Must | MVP |
| **BR-012** | OBJ-03, BC-001 | DEC-006, DEC-010 | FR-060..FR-064 | NFR-013, NFR-016, NFR-017, NFR-021 | RULE-019, RULE-020, RULE-024 | AC-031, AC-032 | Must *(FR-064 Should)* | MVP |
| **BR-013** | OBJ-06 | DEC-001, DEC-002, DEC-004, DEC-012 | FR-007, FR-008, FR-011, FR-023 | NFR-001..NFR-013 | RULE-003, RULE-004, RULE-014, RULE-022, RULE-023 | AC-004, AC-012, AC-027, AC-028, AC-029 | Must | MVP |
| **BR-014** | OBJ-04, BC-002, BC-003 | — | All UI FRs | NFR-026, NFR-027, NFR-028 | — | AC-033 | Must | MVP |

---

## 3. Detailed Functional Requirement Traceability (`FR-001`–`FR-064`)

| FR ID | Short Title | Parent BR | Source DEC / BC | Linked RULE(s) | Verification AC(s) | MoSCoW | Release |
| :--- | :--- | :---: | :--- | :--- | :--- | :---: | :---: |
| FR-001 | Offline Teacher Mode preservation | BR-001 | BC-002, BC-004, DEC-002 | RULE-002 | AC-002 | Must | MVP |
| FR-002 | Google Sign-In OAuth & persistent session | BR-001 | BC-001, DEC-001 | RULE-001 | AC-001, AC-003 | Must | MVP |
| FR-003 | Initial mode & second capability activation | BR-002 | BC-003, DEC-002 | RULE-003 | AC-004 | Must | MVP |
| FR-004 | Teacher/Student Mode Switcher & isolation | BR-002 | BC-003, DEC-002 | RULE-003 | AC-004, AC-033 | Must | MVP |
| FR-005 | Link existing local teacher to cloud account | BR-001 | BC-002, DEC-002 | RULE-002 | AC-002, AC-003 | Must | MVP |
| FR-006 | Cloud sign-out preserving local SQLite | BR-001 | BC-002, DEC-001 | RULE-002 | AC-003 | Must | MVP |
| FR-007 | Self-service cloud account deletion | BR-013 | BC-002, DEC-012 | RULE-023 | AC-029 | Must | MVP |
| FR-008 | Minor/guardian consent & parent Student Mode | BR-013 | DEC-012 | RULE-022 | AC-029 | Must | MVP |
| FR-009 | Teacher revocable Invite Code generation | BR-003 | DEC-003 | RULE-004 | AC-001, AC-005 | Must | MVP |
| FR-010 | Student invite code entry & pending request | BR-003 | DEC-003 | RULE-004, RULE-005 | AC-001, AC-005, AC-006 | Must | MVP |
| FR-011 | Reject self-link, invalid code, duplicate active link | BR-003, BR-013 | DEC-002, DEC-003 | RULE-003, RULE-005 | AC-004, AC-006 | Must | MVP |
| FR-012 | Teacher approve/reject & student cancel pending | BR-003 | DEC-003 | RULE-004 | AC-005 | Must | MVP |
| FR-013 | Explicit 1-to-1 local student link or create | BR-003 | BC-002, DEC-004 | RULE-006 | AC-001, AC-007 | Must | MVP |
| FR-014 | Manage connected students & view active teacher | BR-003 | DEC-003, DEC-004 | RULE-005, RULE-006 | AC-001, AC-007 | Must | MVP |
| FR-015 | Soft relationship termination & audio cleanup | BR-003 | DEC-004, DEC-005 | RULE-007 | AC-008 | Must | MVP |
| FR-016 | Duplicate-free reconnection with same teacher | BR-003 | DEC-004 | RULE-006 | AC-007 | Must | MVP |
| FR-017 | Verified Madinah 604-page & 240-quarter tables | BR-004 | DEC-005 | RULE-008 | AC-009 | Must | MVP |
| FR-018 | 4-mode Quran portion selector & multi-surah segments | BR-004 | DEC-005 | RULE-008 | AC-001, AC-009, AC-011 | Must | MVP |
| FR-019 | Recitation Type (New Mem/Revision) & notes | BR-004 | DEC-005 | RULE-008 | AC-001, AC-011 | Must | MVP |
| FR-020 | Teacher-Assigned Recitation Tasks CRUD/cancel | BR-004 | DEC-005 | RULE-007, RULE-008 | AC-008, AC-010 | Must | MVP |
| FR-021 | Student Assigned Tasks list & one-tap start | BR-004 | DEC-005 | RULE-008 | AC-010 | Must | MVP |
| FR-022 | Ad-hoc student submissions without assignment | BR-004 | DEC-005 | RULE-008 | AC-011 | Must | MVP |
| FR-023 | Mic permission & first-recording privacy notice | BR-005, BR-013 | DEC-006, DEC-012 | RULE-022 | AC-012 | Must | MVP |
| FR-024 | AAC-LC mono `.m4a` recording (48 kbps target, 15m cap) | BR-005 | DEC-006, BC-005 | RULE-009 | AC-001, AC-014, AC-015 | Must | MVP |
| FR-025 | Pre-submission preview, seek, re-record, delete | BR-005 | DEC-006, DEC-007 | RULE-011 | AC-001, AC-013 | Must | MVP |
| FR-026 | Offline local draft persistence across restarts | BR-005 | BC-004, DEC-007 | RULE-011 | AC-013 | Must | MVP |
| FR-027 | Interruption (call/background) & low-storage handling | BR-005 | DEC-006 | RULE-009 | AC-013 | Must | MVP |
| FR-028 | Client pre-flight duration (15m) & size (10 MB) checks | BR-005 | DEC-006 | RULE-009 | AC-014 | Must | MVP |
| FR-029 | Pre-submission summary confirmation screen | BR-006 | DEC-003, DEC-005 | RULE-005 | AC-001 | Must | MVP |
| FR-030 | HTTPS upload progress, cancel, retry & recovery | BR-006 | BC-004, DEC-007 | RULE-010 | AC-001, AC-016 | Must | MVP |
| FR-031 | Server-verified atomic delivery confirmation | BR-006 | DEC-007 | RULE-010 | AC-016 | Must | MVP |
| FR-032 | Client idempotency key duplicate prevention | BR-006 | DEC-007 | RULE-010 | AC-016 | Must | MVP |
| FR-033 | Unreviewed student withdrawal & immediate audio purge | BR-006 | DEC-007, DEC-010 | RULE-011 | AC-017 | Must | MVP |
| FR-034 | Paginated Student Submission History | BR-006 | DEC-007 | RULE-010, RULE-012 | AC-001, AC-018, AC-019 | Must | MVP |
| FR-035 | One-tap linked retake (`parent_submission_id`) after `يُعاد` | BR-006 | DEC-007, DEC-005 | RULE-012 | AC-010, AC-018 | Must | MVP |
| FR-036 | Asynchronous Teacher Recitation Inbox | BR-007 | DEC-008 | RULE-014 | AC-001, AC-019 | Must | MVP |
| FR-037 | Inbox card metadata & expiry countdown | BR-007 | DEC-005, DEC-008, DEC-010 | RULE-019 | AC-019, AC-031 | Must | MVP |
| FR-038 | Inbox status/student/type filters & pagination | BR-007 | DEC-008 | — | AC-019 | Must | MVP |
| FR-039 | Transition to `in_review` & resume draft evaluations | BR-007 | DEC-007, DEC-008 | RULE-011, RULE-014 | AC-017, AC-021 | Must | MVP |
| FR-040 | Short-lived signed URL playback + bounded local cache | BR-007 | BC-001, DEC-010 | RULE-014 | AC-020, AC-028 | Must | MVP |
| FR-041 | Teacher audio player controls & speed (`0.75×`–`1.5×`) | BR-007 | DEC-008 | — | AC-001, AC-020 | Must | MVP |
| FR-042 | 0..N timestamped notes (optional Ayah/category) | BR-008 | DEC-008 | RULE-013 | AC-001, AC-021 | Must | MVP |
| FR-043 | Mandatory `اجتاز`/`يُعاد`, optional 4-criteria `0–10` & notes | BR-008 | BC-002, DEC-008 | RULE-013 | AC-001, AC-022 | Must | MVP |
| FR-044 | Save & resume unpublished evaluation drafts | BR-007, BR-008 | DEC-008 | RULE-014 | AC-021 | Must | MVP |
| FR-045 | Idempotent evaluation publication & side effects | BR-008 | DEC-005, DEC-008, DEC-010 | RULE-013..RULE-016 | AC-001, AC-022, AC-024 | Must | MVP |
| FR-046 | Post-publication teacher edit (`edit_version`, `"تم التعديل"`) | BR-008 | DEC-008, DEC-009 | RULE-015 | AC-023, AC-024 | Must | MVP |
| FR-047 | Student published evaluation review view | BR-009 | DEC-008 | RULE-014, RULE-015 | AC-001, AC-023 | Must | MVP |
| FR-048 | Student tap-to-seek timestamped audio navigation | BR-009 | DEC-008 | — | AC-001, AC-021 | Must | MVP |
| FR-049 | Permanent textual feedback view after audio expiry | BR-009 | DEC-010 | RULE-019 | AC-031 | Must | MVP |
| FR-050 | Auto-upsert linked local `Session` on publish | BR-010 | BC-002, DEC-009 | RULE-016 | AC-001, AC-024 | Must | MVP |
| FR-051 | Idempotent update of linked local `Session` on edit | BR-010 | DEC-008, DEC-009 | RULE-015, RULE-016 | AC-024 | Must | MVP |
| FR-052 | Surface linked online sessions in Reports/Dashboard | BR-010 | BC-002, DEC-009 | RULE-016 | AC-001, AC-024 | Must | MVP |
| FR-053 | Approved progress update rules & quarter shortcut | BR-010 | BC-002, DEC-005, DEC-009 | RULE-017 | AC-025 | Must | MVP |
| FR-054 | Local JSON `BackupService` boundary & link metadata | BR-010 | BC-002, DEC-009 | RULE-018 | AC-026 | Must | MVP |
| FR-055 | Prerequisite `BackupService` 5-table & tx hardening | BR-010 | BC-002, DEC-009 | RULE-018 | AC-026 | Must | MVP |
| FR-056 | Persistent In-App Notification Feed (9 event types) | BR-011 | DEC-011, DEC-005, DEC-010 | RULE-021 | AC-030 | Must | MVP |
| FR-057 | Supabase Realtime live UI updates | BR-011 | DEC-011 | RULE-021 | AC-030 | Must | MVP |
| FR-058 | FCM Spark (`$0`) metadata-only background push | BR-011 | BC-001, DEC-011 | RULE-021 | AC-030 | Must | MVP |
| FR-059 | Core workflow resilience when push fails/denied | BR-011 | DEC-011 | RULE-021 | AC-030 | Must | MVP |
| FR-060 | Scheduled server-side hybrid retention & orphan purge | BR-012 | BC-001, DEC-010 | RULE-019 | AC-016, AC-031 | Must | MVP |
| FR-061 | Bounded playback cache + explicit "Save copy to device" | BR-012 | BC-001, DEC-010 | RULE-019 | AC-020, AC-031 | Must | MVP |
| FR-062 | Server-enforced per-student rate/count/size quotas | BR-012 | BC-001, DEC-006, DEC-010 | RULE-009, RULE-020 | AC-014, AC-032 | Must | MVP |
| FR-063 | Global storage circuit breaker (75% warn / 90% block) | BR-012 | BC-001, DEC-010 | RULE-020, RULE-024 | AC-032 | Must | MVP |
| FR-064 | Operator storage & retention health status view | BR-012 | BC-001, DEC-010 | RULE-020 | AC-032 | Should | MVP |

---

## 4. Non-Functional Requirement Traceability (`NFR-001`–`NFR-028`)

| NFR ID | Category | Requirement Summary | Linked AC(s) | Priority |
| :--- | :--- | :--- | :--- | :---: |
| NFR-001 | Security | 100% RLS / server-enforced authz by `auth.uid()` & relationship | AC-027 | Must |
| NFR-002 | Security | Zero cross-user / cross-teacher leakage (incl. former teachers) | AC-027 | Must |
| NFR-003 | Security | Anti-self-link & role-escalation DB/RLS guards | AC-004, AC-027 | Must |
| NFR-004 | Security | Private audio bucket + short-lived signed URLs (≤15 min TTL) | AC-020, AC-027, AC-028 | Must |
| NFR-005 | Security | Server-side MIME/magic-byte, size, duration, Quran-range checks | AC-009, AC-014, AC-032 | Must |
| NFR-006 | Security | Invite-code & submission rate limiting | AC-005, AC-032 | Must |
| NFR-007 | Security | Zero secrets/service-role keys in Git or APK | AC-028 | Must |
| NFR-008 | Security | 100% HTTPS / WSS TLS 1.2+ transport | AC-028 | Must |
| NFR-009 | Privacy | Strict cloud data minimization (no phone/address/parent PII) | AC-029 | Must |
| NFR-010 | Privacy | Explicit Arabic recording & retention consent disclosure | AC-012 | Must |
| NFR-011 | Privacy | Minor guardian consent & parent-operated Student Mode | AC-029 | Must |
| NFR-012 | Privacy | Metadata-only FCM push payloads (no PII/URLs/notes) | AC-030 | Must |
| NFR-013 | Privacy | Physical object-storage deletion on account delete/purge | AC-029, AC-031 | Must |
| NFR-014 | Reliability | Draft & evaluation persistence across restart/offline | AC-013, AC-021 | Must |
| NFR-015 | Reliability | Idempotent submit, publish/edit & local session upsert | AC-016, AC-024 | Must |
| NFR-016 | Reliability | No phantom submissions; 24h orphan audio cleanup | AC-016, AC-031 | Must |
| NFR-017 | Reliability | Graceful degradation on backend/pause/90%-cap/push outage | AC-002, AC-030, AC-032 | Must |
| NFR-018 | Reliability | Core workflow independent of Realtime/FCM delivery | AC-030 | Must |
| NFR-019 | Performance | Recording start ≤1.0s; cached playback/seek ≤500ms (±0.5s) | AC-015, AC-021 | Must |
| NFR-020 | Performance | Paginated lists (default 20/page) across all feeds/histories | AC-019 | Must |
| NFR-021 | Performance | Cache-first playback (0 bytes repeat egress on same device) | AC-020 | Must |
| NFR-022 | Performance | Tajweed-clear `.m4a` ≤1.6 MB / 4 min (verified via listening test) | AC-015 | Must |
| NFR-023 | Maintainability | Cloud SDKs isolated behind domain interfaces (`lib/data/remote/`) | AC-002 | Must |
| NFR-024 | Maintainability | Append-only Drift migrations (`v11+`) + `SchemaVerifier` tests | AC-002, AC-009, AC-026 | Must |
| NFR-025 | Maintainability | Automated unit/integration/RLS denial-path test coverage | AC-002, AC-009, AC-027 | Must |
| NFR-026 | Usability | Strict `docs/DESIGN_SPEC.md` & Arabic RTL (`ar_SA`) fidelity | AC-033 | Must |
| NFR-027 | Usability | Clear localized Arabic error & state messaging (zero raw errors) | AC-012, AC-032, AC-033 | Must |
| NFR-028 | Usability | Accessible audio controls & ≤3-step non-technical onboarding | AC-033 | Must |
