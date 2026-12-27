# Samma3ly — Online Recitation Platform
# Target Architecture

- **Document ID:** TA-001
- **Status:** `APPROVED & FROZEN` (Gate C Approved `2026-12-09` — Owner verbatim: *"approve Gate C"*)
- **Date:** 2026-12-09
- **Authoritative BRD Baseline:** `BUSINESS_REQUIREMENTS_DOCUMENT.md` (`v1.0.0-approved`)
- **Governing ADRs:** `ARCHITECTURE_DECISION_RECORDS.md` (`ADR-001`–`ADR-012`)

---

## 1. Architectural Vision

The target architecture evolves **Samma3ly** (`com.samma3ly.app`) from a single-teacher, offline-only Drift/SQLite Flutter application into an **offline-first hybrid asynchronous Quran recitation platform** using a single codebase, single signed Android APK, and a zero-budget managed cloud backend (**Supabase Free + Google OAuth + Firebase Cloud Messaging on Spark Free + GitHub Releases/Actions**).

Core structural guarantees:
1. **Zero Regression for Offline Teachers (`BC-002`, `BC-004`):** Existing offline workflows execute locally against Drift/SQLite with zero network calls and zero login wall.
2. **Strict Layer & SDK Isolation (`NFR-023`):** `lib/domain/` remains pure Dart + Freezed with zero cloud/audio/Firebase SDK imports. All remote and hardware integrations sit behind abstract interfaces in `lib/domain/repositories/` and `lib/domain/services/`.
3. **Zero Client-Side Authorization Trust (`NFR-001`–`NFR-003`):** Every online mutation and private audio read is enforced server-side via PostgreSQL RLS, `SECURITY DEFINER` RPCs, and 6 Edge Functions.

---

## 2. System Context Diagram

```mermaid
flowchart TD
    OT["Offline-Only Teacher\n(Android Device — No Internet Needed)"]
    TE["Online Teacher / Dual-Role\n(Android Device — Teacher Mode)"]
    ST["Online Student / Parent Proxy\n(Android Device — Student Mode)"]
    OP["Project Owner / Operator\n(GitHub + Supabase Dashboard)"]

    APP["Samma3ly Flutter App\n(Single APK: com.samma3ly.app\nDrift SQLite + Audio + Online Client)"]

    GOOGLE["Google Identity Services\n(Android Credential Manager / OAuth 2.0)"]
    SUPA["Supabase Free Platform\n(Auth, Postgres+RLS, Private Storage,\nRealtime, 6 Edge Functions, pg_cron)"]
    FCM["Firebase Cloud Messaging\n(Spark Plan $0 — HTTP v1 Push)"]
    GH["GitHub\n(Releases APK Distribution +\nActions CI / Keep-Alive / Weekly Backup)"]

    OT --> APP
    TE --> APP
    ST --> APP

    APP -- "Native ID Token (HTTPS)" --> GOOGLE
    APP -- "HTTPS REST / RPC / TUS / WSS Realtime" --> SUPA
    APP -- "Device Push Token & Incoming Push" --> FCM

    SUPA -- "Verify Google ID Token" --> GOOGLE
    SUPA -- "FCM HTTP v1 (Service Account Secret)" --> FCM
    GH -- "Daily Retention Fallback & Keep-Alive\nWeekly Encrypted pg_dump" --> SUPA
    OP -- "Releases Signed APK & Monitors Quotas" --> GH
    OP -- "Monitors Usage / Dashboard" --> SUPA
    GH -- "Signed APK Download" --> TE
    GH -- "Signed APK Download" --> ST
```

---

## 3. Container & Component Architecture

```mermaid
flowchart TB
    subgraph Device["Trust Boundary 1: User Android Device (Untrusted Client)"]
        UI["Presentation Layer\nExisting Teacher Shell (AppShell)\nNew Student Shell (StudentShell)\nOnline Feature Screens (lib/features/online/)"]
        PROV["State & DI Layer\nRiverpod Providers (lib/providers.dart + online_providers.dart)\ngo_router Role/Mode Router"]
        DOM["Domain Layer (Pure Dart — Zero SDK Imports)\nExisting Entities/Services + Online Entities/Repos/Services\nQuranPortionResolver, QuotaPolicy, LocalSessionSyncService"]
        LOCAL["Local Persistence (lib/data/local/)\nDrift AppDatabase v11 (SQLite)\nLocal Offline Drafts & 150 MB Audio LRU Cache"]
        AUDIO["Audio Engine (lib/data/audio/)\nrecord (AAC-LC .m4a) + just_audio + audio_session"]
        REMOTE["Remote Adapters (lib/data/remote/)\nSupabaseAuthAdapter, GoogleSignInAdapter (v7)\nSupabaseOnlineRepos, ResumableAudioUploader (Direct/TUS)\nRealtimeSubscriber, FcmPushAdapter"]
    end

    subgraph Cloud["Trust Boundary 2: Supabase Free Cloud (Trusted Server)"]
        AUTH["Supabase Auth\n(Google OAuth JWT Issuer)"]
        API["PostgREST + 11 Postgres RPCs\n(RLS Enforced by auth.uid())"]
        RT["Supabase Realtime\n(Filtered postgres_changes)"]
        EF["6 Deno Edge Functions\ninitiate-upload | finalize-submission | get-audio-url\nlifecycle-action | dispatch-push | retention-sweep"]
        DB[("PostgreSQL 15+\n18 Cloud Tables + RLS\npg_cron + pg_net")]
        STG[("Private Storage Bucket\n'recitations' (.m4a)\nSigned URLs <=15m")]
    end

    subgraph Ext["Trust Boundary 3: External Free Services"]
        FCM2["Firebase Cloud Messaging\n(HTTP v1 — Spark $0)"]
        GHA["GitHub Actions\n(CI, Daily Fallback Cron,\nWeekly Encrypted pg_dump)"]
    end

    UI --> PROV --> DOM
    DOM --> LOCAL
    DOM --> AUDIO
    DOM --> REMOTE

    REMOTE -- "HTTPS/TLS 1.2+" --> AUTH
    REMOTE -- "HTTPS/TLS 1.2+" --> API
    REMOTE -- "WSS/TLS 1.2+" --> RT
    REMOTE -- "HTTPS/TLS 1.2+" --> EF
    REMOTE -- "HTTPS Signed PUT / TUS / Signed GET" --> STG

    AUTH --> DB
    API --> DB
    RT --> DB
    EF --> DB
    EF --> STG
    EF -- "Metadata-only Push" --> FCM2
    GHA -- "X-Cron-Secret HTTPS" --> EF
    GHA -- "SSL pg_dump" --> DB
```

---

## 4. Existing vs. Target Architecture Comparison

| Aspect | Existing Architecture (`main` @ `7cc6c68`) | Target Architecture (Gate C) |
| :--- | :--- | :--- |
| **User Modes** | Single Offline Teacher (`Users` table, passwordless) | 4 explicit modes in 1 APK: Offline Teacher, Online Teacher, Online Student, Dual-Role Switcher (`DEC-002`) |
| **Auth** | Local `AuthService.setupTeacher(fullName)` | Preserved offline setup + opt-in native Google Sign-In (`google_sign_in` v7 → Supabase Auth JWT) |
| **Database** | Local Drift SQLite `v10` (17 tables, local int PKs) | Local Drift SQLite `v11` (21 tables, nullable cloud UUID bridges, multi-surah `SessionMemorizations`) + Cloud PostgreSQL (18 tables: 13 domain + 3 Quran ref + 2 ops/config, UUID PKs, full RLS) |
| **Quran Reference** | `Surahs` (114) + `JuzSurahRanges` (135) | Adds verified `MushafPages` (604) + `JuzQuarters` (240) seeded in both SQLite and Postgres (`DEC-005`) |
| **Audio** | None (`RECORD_AUDIO` not declared) | `record` (AAC-LC mono `.m4a`) + `audio_session` + `just_audio` + 150 MB LRU local cache + Two-phase Direct/TUS private upload |
| **Notifications** | Local scheduled `NotificationService` only | Preserved local reminders + Persistent In-App Feed + Supabase Realtime + FCM Spark `$0` push |
| **Navigation** | Single 5-tab `AppShell` (`/`, `/groups`, `/students`, `/reports`, `/more`) | Preserved `AppShell` (with Online Teacher entry points) + isolated 4-tab `StudentShell` (`/student/*`) + Mode Switcher |
| **Backup** | Local JSON `BackupService` (missing 5 tables, non-transactional) | Hardened transactional `BackupService` covering all 17 existing tables + link metadata (`FR-055`), explicitly excluding cloud audio/tokens (`FR-054`) |
| **Android Permissions** | `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` | Adds `INTERNET`, `ACCESS_NETWORK_STATE`, `RECORD_AUDIO` (runtime) |

---

## 5. Flutter Application Module Boundaries & Directory Layout

All new code follows Samma3ly's existing layered structure without rewriting existing features:

```text
lib/
├── main.dart                                # Unchanged entry
├── bootstrap.dart                           # Extended: fail-safe Supabase + Firebase init
├── app.dart                                 # Unchanged Arabic ar_SA RTL MaterialApp.router
├── providers.dart                           # Preserved offline providers + exports online_providers.dart
├── online_providers.dart                    # NEW: DI wiring for cloud, audio, cache, online repos/services
├── core/
│   ├── config/
│   │   └── online_config.dart               # NEW: --dart-define env reader (SUPABASE_URL, ANON_KEY, GOOGLE_WEB_CLIENT_ID)
│   ├── errors/
│   │   └── app_error.dart                   # EXTENDED: network, auth, forbidden, quotaExceeded, circuitBreaker, audio
│   ├── icons/
│   │   └── app_icons.dart                   # EXTENDED: custom stroke SVGs (mic, play, pause, inbox, switchRole, bell, cloud, lock)
│   ├── router/
│   │   └── app_router.dart                  # EXTENDED: /student/* StudentShell + /online/* routes + mode redirect
│   ├── services/
│   │   └── notification_service.dart        # PRESERVED + foreground FCM local-display channel
│   └── widgets/
│       ├── app_shell.dart                   # PRESERVED (5 teacher tabs)
│       ├── student_shell.dart               # NEW (4 student tabs matching DESIGN_SPEC.md)
│       └── mode_switcher_bar.dart           # NEW (Dual-role indicator & safe mode toggle)
├── domain/                                  # PURE DART — ZERO supabase/firebase/record/just_audio imports!
│   ├── entities/
│   │   ├── session.dart                     # EXTENDED: memorizations list + onlineSubmissionId + source
│   │   ├── student.dart                     # EXTENDED: cloudStudentId + cloudLinkId
│   │   ├── user.dart                        # EXTENDED: cloudUserId
│   │   └── online/                          # NEW Freezed entities
│   │       ├── online_profile.dart
│   │       ├── teacher_student_link.dart
│   │       ├── quran_portion.dart           # SelectionMode + canonical List<QuranSegment>
│   │       ├── recitation_assignment.dart
│   │       ├── recitation_draft.dart
│   │       ├── recitation_submission.dart
│   │       ├── recitation_evaluation.dart
│   │       ├── timestamp_note.dart
│   │       ├── online_notification.dart
│   │       └── quota_status.dart
│   ├── repositories/
│   │   └── online/                          # NEW abstract contracts
│   │       ├── cloud_auth_repository.dart
│   │       ├── relationship_repository.dart
│   │       ├── assignment_repository.dart
│   │       ├── recitation_draft_repository.dart
│   │       ├── submission_repository.dart
│   │       ├── evaluation_repository.dart
│   │       ├── online_notification_repository.dart
│   │       ├── audio_recorder_gateway.dart
│   │       ├── audio_player_gateway.dart
│   │       └── audio_cache_repository.dart
│   └── services/
│       ├── backup_service.dart              # HARDENED (FR-055: 17+ tables inside _db.transaction)
│       ├── progress_service.dart            # EXTENDED (RULE-017: exclude يُعاد from memorization credit)
│       └── online/                          # NEW domain services
│           ├── quran_portion_resolver.dart  # Resolves 4 modes <-> canonical 1..N segments (604p / 240q)
│           ├── online_session_sync_service.dart  # Idempotent local Session upsert + quarter confirmation mapper
│           ├── submission_upload_orchestrator.dart # Local draft -> initiate -> transfer -> finalize state machine
│           └── audio_retention_formatter.dart    # Arabic expiry countdown & quota error formatting
├── data/
│   ├── local/
│   │   └── database/
│   │       ├── app_database.dart            # EXTENDED: schemaVersion = 11 (append-only)
│   │       ├── tables/                      # EXTENDED: mushaf_pages, juz_quarters, online_recitation_drafts, audio_cache_entries
│   │       └── daos/                        # EXTENDED: quran_reference_dao, recitation_draft_dao, audio_cache_dao
│   ├── audio/                               # NEW: hardware audio adapters
│   │   ├── record_audio_recorder_gateway.dart
│   │   ├── just_audio_player_gateway.dart
│   │   └── lru_audio_cache_repository_impl.dart
│   └── remote/                              # NEW: Supabase + Google + FCM adapters
│       ├── supabase_client_factory.dart
│       ├── google_oauth_adapter.dart        # google_sign_in v7 Credential Manager
│       ├── supabase_cloud_auth_repo.dart
│       ├── supabase_relationship_repo.dart
│       ├── supabase_assignment_repo.dart
│       ├── supabase_submission_repo.dart
│       ├── resumable_audio_uploader.dart    # Direct streaming PUT (<=6 MB) + TUS resumable (>6 MB)
│       ├── supabase_evaluation_repo.dart
│       ├── supabase_notification_repo.dart
│       ├── supabase_realtime_manager.dart
│       └── fcm_push_adapter.dart
└── features/
    ├── (existing 13 teacher modules)        # PRESERVED; minor opt-in hooks in dashboard, student_details, reports, more, settings
    └── online/                              # NEW feature modules
        ├── auth/                            # Cloud onboarding, Google Sign-In, Guardian Consent, Account Deletion
        ├── relationships/                   # Invite Code manager, Enter Code, Pending Requests, Local Student Link Sheet
        ├── portion_picker/                  # Shared 4-mode Quran Portion Picker (Surah/Ayah, Full Surah, Page, Juz/Quarter)
        ├── assignments/                     # Teacher Assignment Create/List + Student Assigned Tasks
        ├── recording/                       # Student Audio Recorder, Waveform, Preview, Offline Drafts
        ├── submissions/                     # Student Submission Summary, Upload Progress, History, Evaluation Review, Retake
        ├── teacher_inbox/                   # Teacher Recitation Inbox, Filters, Pagination
        ├── evaluation/                      # Teacher Audio Player, Timestamped Notes Editor, 4-Criteria/Outcome Publish & Edit
        └── notifications/                   # Persistent In-App Notification Center + Unread Badge
```

---

## 6. Backend Component Boundaries (`supabase/` in Repository)

Version-controlled declarative infrastructure inside the same repository (zero hidden console-only SQL):

```text
supabase/
├── config.toml                              # Local Supabase CLI config (Docker)
├── migrations/
│   ├── 0001_core_profiles_and_links.sql     # profiles, invite_codes, invite_redeem_attempts, teacher_student_links
│   ├── 0002_quran_reference_tables.sql      # surahs, mushaf_pages, juz_quarters (canonical Hafs seed)
│   ├── 0003_assignments_submissions_evals.sql # assignments, upload_intents, submissions, segments, evaluations, timestamp_notes
│   ├── 0004_notifications_tokens_quotas.sql # notifications, device_tokens, quota_config, ops_heartbeat
│   ├── 0005_rls_policies.sql                # 100% RLS enable + FORCE + granular policies + storage.objects policies
│   ├── 0006_rpc_functions.sql               # 11 atomic SECURITY DEFINER RPCs
│   └── 0007_pg_cron_schedules.sql           # Daily retention-sweep trigger + weekly cron.job_run_details pruning
├── functions/
│   ├── _shared/                             # Shared CORS, JWT auth helper, Supabase admin client, Arabic error map, ftyp validator
│   ├── initiate-upload/index.ts
│   ├── finalize-submission/index.ts
│   ├── get-audio-url/index.ts
│   ├── lifecycle-action/index.ts            # withdraw_submission | terminate_link | delete_cloud_account
│   ├── dispatch-push/index.ts               # FCM HTTP v1 sender (Google OAuth2 JWT via Web Crypto)
│   └── retention-sweep/index.ts             # 14d evaluated / 60d unevaluated / 24h orphan purge + day 7/14/45 reminders + circuit breaker check
└── tests/
    └── rls_security_test.sql                # Automated pgTAP/SQL negative denial test suite (AC-027)
```

---

## 7. Navigation & Role-Based Routing Architecture

Extending `lib/core/router/app_router.dart`:

1. **Active App Mode State (`appModeProvider`):**
   - `AppMode.offlineTeacher` — Default when local `Users` row exists and user has not switched to Student Mode.
   - `AppMode.onlineTeacher` — Local teacher linked to cloud account with `is_teacher = true` (uses existing `AppShell` + online inbox/students/assignments/notifications entry points).
   - `AppMode.onlineStudent` — Cloud account with `is_student = true` (uses isolated `StudentShell` at `/student/*`).
2. **Startup Redirect Matrix:**
   - Local `Users` row exists AND `savedMode != onlineStudent` → **`/`** (Offline or Online Teacher Dashboard — zero login wall!).
   - No local `Users` row AND no cloud session → **`/setup`** (updated to offer two clear choices: *"أبدأ كمعلم بدون حساب (أوفلاين)"* OR *"تسجيل الدخول بحساب جوجل (معلم أو طالب أونلاين)"*).
   - Cloud session active AND `savedMode == onlineStudent` → **`/student`**.
   - Guardrails: Attempting to open `/student/*` without `is_student` redirects to `/online/activate-role?role=student`; attempting `/online/teacher/*` without `is_teacher` redirects to `/online/activate-role?role=teacher`.
3. **Dual-Role Mode Switcher (`FR-004`):**
   - When `profile.isTeacher && profile.isStudent`: displays a distinct top pill badge (`وضع المعلم` in `#1B5E4A` vs. `وضع الطالب` in `#96731A`/`#FBF3DD` warm gold accent from `DESIGN_SPEC.md`) allowing 1-tap switching that clears transient screen state and navigates cleanly between `/` and `/student`.

---

## 8. Key End-to-End Data Flows

### 8.1 Atomic Audio Submission Flow (Student → Cloud → Teacher)

```mermaid
sequenceDiagram
    actor Student
    participant App as Student App (Flutter)
    participant Local as Drift Drafts + File
    participant EF1 as Edge Fn: initiate-upload
    participant Stg as Private Storage (recitations)
    participant EF2 as Edge Fn: finalize-submission
    participant DB as Postgres + RLS
    participant Push as Edge Fn: dispatch-push + FCM

    Student->>App: Record .m4a (AAC-LC mono) & Preview
    App->>Local: Persist Draft + client_submission_id (UUIDv4)
    Student->>App: Confirm Submit
    App->>EF1: POST {client_submission_id, size_bytes, duration_sec, segments, assignment_id}
    EF1->>DB: Check active link, teacher!=student, quotas (4/d,125/30d,5 pend), bucket <90%
    EF1->>DB: Upsert upload_intents(status='uploading', expires=+24h)
    EF1-->>App: {upload_mode: 'direct'|'tus', object_path, signed_upload_token}
    App->>Stg: Streaming PUT (<=6MB) or TUS Resumable (>6MB) with progress/cancel
    Stg-->>App: 200 OK
    App->>EF2: POST {client_submission_id}
    EF2->>Stg: HEAD/Range(0..31) verify existence, actual size <=10MB, 'ftyp' M4A magic bytes
    EF2->>DB: TX: Insert recitation_submissions(status='submitted') + segments + update assignment + insert notification
    EF2-->>Push: Async invoke dispatch-push (metadata-only payload)
    EF2-->>App: 201 Created {submission_id, status: 'submitted'}
    App->>Local: Mark local draft submitted & retain local copy in audio cache (0-egress self-replay)
```

### 8.2 Evaluation Publication, Local Session Sync & Student Review Flow

```mermaid
sequenceDiagram
    actor Teacher
    participant TApp as Teacher App (Flutter)
    participant EFUrl as Edge Fn: get-audio-url
    participant Stg as Private Storage
    participant RPC as Postgres RPC: publish_evaluation
    participant Local as Teacher Drift DB (v11)
    participant SApp as Student App (Realtime + FCM)

    Teacher->>TApp: Open Submission (RPC start_review -> in_review)
    TApp->>EFUrl: POST {submission_id}
    EFUrl-->>TApp: Short-lived signed URL (TTL 10 min)
    TApp->>Stg: Download .m4a once -> 150 MB LRU local cache
    Teacher->>TApp: Listen (0.75x-1.5x), add timestamp notes, scores, اجتاز/يُعاد
    Teacher->>TApp: Tap Publish
    TApp->>RPC: rpc_publish_evaluation(submission_id, outcome, scores, notes, timestamp_notes)
    RPC-->>SApp: Realtime notification + Async FCM metadata push
    RPC-->>TApp: 200 OK {evaluation_id, edit_version: 1, audio_expires_at: +14d}
    TApp->>Local: OnlineSessionSyncService.upsertLinkedSession(online_submission_id)
    Note over TApp,Local: Updates ProgressService ONLY if New Mem & اجتاز.<br/>Shows quick confirmation sheet for MemorizedRanges / JuzQuarterProgress.
    SApp->>SApp: Student taps timestamp note -> seeks local/cached audio (+/-0.5s)
```

---

## 9. Trust Boundaries & Deployment Topology

| Trust Boundary | Enforced Controls |
| :--- | :--- |
| **TB-1: Android Device ↔ Supabase Cloud** | TLS 1.2+ HTTPS/WSS only; Supabase publishable `anon` key + user JWT only; zero service-role or Firebase private keys in APK (`NFR-007`, `NFR-008`). |
| **TB-2: PostgREST / RPCs ↔ PostgreSQL** | `ENABLE ROW LEVEL SECURITY` + `FORCE ROW LEVEL SECURITY` on all user tables; `SECURITY DEFINER` RPCs set `search_path = public` and validate `auth.uid()` explicitly. |
| **TB-3: Edge Functions ↔ Storage & FCM** | Edge Functions verify incoming user JWT (or `X-Cron-Secret` for `retention-sweep`) before invoking `service_role` Storage/Auth APIs or minting FCM OAuth tokens from Supabase Secrets. |
| **TB-4: GitHub Actions ↔ Supabase** | Uses dedicated GitHub Encrypted Secrets (`CRON_SHARED_SECRET`, `SUPABASE_DB_BACKUP_URL`, `BACKUP_ENCRYPTION_KEY`); backups encrypted before upload as private Artifacts. |

### Environment Topology (Zero-Budget Compliant)
Supabase Free allows **2 active projects per organization**:
- **Local Development:** `supabase start` (Docker local stack: Postgres, Auth, Storage, Realtime, Edge Functions) + Android Emulator / Physical device via `adb reverse`.
- **Staging / Verification Project (Optional 2nd Free Project):** `samma3ly-staging` (Supabase Free) for hosted integration tests and pre-release UAT.
- **Production Project:** `samma3ly-prod` (Supabase Free) + Firebase Spark project `samma3ly-fcm` + GitHub Releases (`com.samma3ly.app` signed with owner's release keystore).
