# Samma3ly — Online Recitation Platform
# Technical Specification

- **Document ID:** TS-001
- **Status:** `APPROVED & FROZEN` (Gate C Approved `2026-12-09` — Owner verbatim: *"approve Gate C"*; Technical Review Errata `v1.0.1` applied for `F-001`, `F-004`, `F-005`, `F-006`, `F-007`, `F-008`, `F-013`, `F-014`, `F-015`)
- **Date:** 2026-12-09
- **Authoritative BRD Baseline:** `BUSINESS_REQUIREMENTS_DOCUMENT.md` (`v1.0.0-approved`)
- **Companion Docs:** `TARGET_ARCHITECTURE.md` (`TA-001`), `DATABASE_DESIGN.md` (`DD-001`), `SECURITY_AND_THREAT_MODEL.md` (`STM-001`)

---

## 1. Authentication, Identity Mapping & Role Lifecycle (`FR-001`–`FR-008`)

### 1.1 Google Sign-In OAuth Flow (`DEC-001`, `ADR-003`)
1. Client initializes `GoogleSignIn.instance.initialize(serverClientId: OnlineConfig.googleWebClientId)` once during online auth action (never blocking offline startup).
2. `GoogleSignIn.instance.authenticate()` opens the native Android Credential Manager picker and returns `googleUser.authentication.idToken`.
3. Client exchanges `idToken` via `supabase.auth.signInWithIdToken(provider: OAuthProvider.google, idToken: idToken)`.
4. Supabase verifies the token against the Google OAuth Web Client ID configured in Supabase Auth, creates/loads `auth.users`, and issues a short-lived access JWT (1h) + refresh token persisted securely by `supabase_flutter`.
5. A PostgreSQL trigger (`on_auth_user_created`) automatically creates a minimal `public.profiles` row (`id = auth.uid()`, `display_name = left(coalesce(nullif(trim(raw_user_meta_data->>'full_name'), ''), nullif(trim(raw_user_meta_data->>'name'), ''), 'مستخدم سمعلي'), 80)`, `is_teacher = false`, `is_student = false`) — safely satisfying `CHECK (char_length(trim(display_name)) BETWEEN 1 AND 80)` even when Google metadata omits `full_name` or exceeds 80 characters.
6. **Account Recovery:** Handled 100% by Google Account Recovery (`RULE-001`).

### 1.2 First-Time Role Selection, Guardian Consent & Offline Linking
- If `profile.is_teacher == false && profile.is_student == false`, router opens `/online/onboarding`:
  - User chooses initial mode (**معلم** or **طالب**), confirms Arabic `display_name` (2–80 chars).
  - If **طالب** is chosen (`FR-008`, `DEC-012`): mandatory step asks *"هل عمر الطالب أقل من ١٦ عاماً أو يُدار الحساب بواسطة ولي الأمر؟"*. If yes, requires explicit checkbox confirmation of guardian consent (`guardian_consent_confirmed = true`, `guardian_consent_at = now()`, `is_parent_operated = true|false`) and shows concise guidance for parent-operated Student Mode.
- **Activating Second Capability (`FR-003`):** From Settings/Profile, an authenticated user can enable the second flag (`is_teacher = true` or `is_student = true`, running the guardian-consent step if activating Student).
- **Linking Existing Offline Teacher (`FR-005`):** When an offline teacher (`Users` local row exists) signs in with Google and enables Teacher capability, local `Users.cloudUserId` is updated to `auth.uid()` without modifying or uploading any local students, sessions, groups, schedules, or goals (`RULE-002`, `NFR-009`).
- **Sign-Out (`FR-006`):** Deletes the device's current FCM token from `public.device_tokens`, calls `supabase.auth.signOut()` + `GoogleSignIn.instance.signOut()`, clears active online state, sets `appMode = offlineTeacher` (if local `Users` exists), and leaves local SQLite untouched.
- **Self-Service Cloud Account Deletion (`FR-007`, `DEC-012`):** Requires typing/confirming a destructive dialog (`"حذف حسابي السحابي"`), then invokes Edge Function `lifecycle-action` (`action: 'delete_cloud_account'`). Clears local cloud drafts/cache/session, clears `Users.cloudUserId`, `Students.cloudStudentId`, `Students.cloudLinkId` locally **without deleting any local teacher `Students`, `Sessions`, `Groups`, `Goals`, or `Progress` rows**.

---

## 2. Data Ownership & Synchronization Architecture

Samma3ly explicitly avoids bidirectional sync conflict complexity by assigning a **single authoritative owner** per data category:

| Data Category | Authoritative Store | Local Persistence | Cloud Persistence | Sync Direction & Trigger | Conflict Resolution | Offline Behavior | Deletion Propagation |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Offline Teacher Core Data** (Students, Groups, Sessions, Goals, Schedules, Progress) | Device SQLite (Drift) | Full (`v11`) | **None** (`NFR-009`) | Local-only (exported via hardened JSON `BackupService`) | Single-device local authority | 100% full read/write | Local delete; unaffected by cloud account deletion |
| **Cloud Profile & Capabilities** | Cloud PostgreSQL (`profiles`) | Cached in `SharedPreferences` + `Users.cloudUserId` | Authoritative | Cloud → Client on login/foreground; Client → Cloud via explicit profile edit | Last-write-wins on `display_name` (owner-only) | Read cached mode; edits require network | Hard delete via `delete_cloud_account` |
| **Teacher–Student Links & Invite Codes** | Cloud PostgreSQL (`teacher_student_links`, `invite_codes`) | Local 1-to-1 bridge `Students.cloudStudentId` & `cloudLinkId` | Authoritative | Cloud → Client (Realtime + fetch); Teacher explicit local link writes local `Students` columns | Server state machine wins; local `UNIQUE(cloud_student_id)` prevents 2:1 local mapping | Read-only cached status; mutations require network | Soft `ended` in cloud; pending audio purged immediately; local `Student` preserved |
| **Teacher-Assigned Tasks** | Cloud PostgreSQL (`recitation_assignments`) | In-memory Riverpod cache | Authoritative | Cloud → Client (Realtime + paginated fetch) | Server state machine wins | Read cached if loaded; mutations require network | Soft `cancelled` on teacher cancel or link end |
| **Unsent Recitation Drafts** | Device SQLite (`OnlineRecitationDrafts`) + `<appDocs>/recitation_drafts/*.m4a` | Authoritative | None until `finalize-submission` | Local → Cloud one-way on explicit student Submit | Idempotent `client_submission_id` UUIDv4 | 100% offline record, preview, edit, delete (`BC-004`) | Immediate local `.m4a` + row deletion |
| **Submitted Recitations & Segments** | Cloud PostgreSQL (`recitation_submissions`) | Origin device moves local `.m4a` into LRU cache | Authoritative | Client → Cloud (2-phase atomic); Cloud → Client paginated read | Immutable portion after `submitted`; server status transitions authoritative | Student sees cached list/local file; upload retries when online | Withdrawal/link-end/account-delete purges Storage blob immediately |
| **Cloud Recitation Audio Blobs (`.m4a`)** | Private Supabase Storage (`recitations`) | Bounded **150 MB LRU** cache (`AudioCacheEntries`) | Authoritative until expiry (14d post-eval / 60d uneval) | Upload: Student → Storage; Playback: Storage → Client LRU cache (once) | Content-addressed per `client_submission_id`; immutable once finalized | Cached files play offline with 0 egress | Server deletes Storage object; DB sets `audio_status = 'expired'`/`'deleted'` |
| **Evaluations & Timestamp Notes** | Cloud PostgreSQL (`recitation_evaluations`, `evaluation_timestamp_notes`) | Draft auto-saved locally + cloud `draft`; published synced to local `Session` | Authoritative | Teacher → Cloud (`draft` / `publish` / `edit`); Published → Teacher Local `Session` (one-way upsert) | Optimistic lock via `edit_version` on edits; server timestamps win | Teacher can continue drafting offline and retry save/publish | Permanent textual history even after audio expiry or link end |
| **Linked Local Teacher `Session`** | Derived local record in Teacher SQLite (`Sessions.onlineSubmissionId`) | Stored in `Sessions` + `SessionMemorizations`/`SessionRevisions`/`SessionEvaluations`/`SessionAttendances` | Source evaluation in Postgres | One-way: Cloud published/edited evaluation → Idempotent upsert into Teacher SQLite | Keyed by `UNIQUE(online_submission_id)`; teacher edit in cloud updates local session in place (`FR-051`) | Available offline in Reports, Dashboard, Student Details | Never deleted when cloud audio expires; preserved on cloud account delete |
| **In-App Notifications** | Cloud PostgreSQL (`notifications`) | In-memory Riverpod + unread badge | Authoritative | Cloud → Client (Realtime `INSERT` + paginated fetch) | Append-only events (`dedupe_key` unique); `read_at` idempotent | Graceful degradation; refreshes on reconnect | Pruned >180d if read, or deleted on account delete |

---

## 3. Canonical Quran Portion Resolution (`FR-017`–`FR-019`, `DEC-005`)

Every assignment, draft, and submission stores:
1. `selection_mode`: `'surah_ayah' | 'full_surah' | 'page_range' | 'juz_quarter'`
2. Mode parameters: `from_page`, `to_page` (`1..604`), OR `juz_number` (`1..30`) + `from_quarter`, `to_quarter` (`1..8`), OR `surah_id` + `from_ayah`..`to_ayah`
3. Resolved canonical ordered segments: `segments: [{segment_order: 1..N, surah_id, from_ayah, to_ayah, is_full_surah}]`
4. `recitation_type`: `'new_memorization'` (**حفظ جديد**) | `'revision'` (**مراجعة**)

### 3.1 Verification Rules for 604-Page & 240-Quarter Datasets (`AC-009`)
- Both `mushaf_pages` (604 pages of the standard King Fahd Complex Madinah 15-line Hafs Mushaf) and `juz_quarters` (240 *rub' al-hizb* quarters: `juz 1..30`, `quarter 1..8`, global index `1..240`) MUST be generated from authoritative open Quran metadata (`api.quran.com` / Tanzil / `api.alquran.cloud`), cross-checked by a Dart verification test asserting:
  - Exactly 604 pages (`1..604`) and 240 quarters (`1..240`).
  - Starts at `(surah: 1, ayah: 1)` and ends at `(surah: 114, ayah: 6)`.
  - Zero gaps and zero overlaps across adjacent pages and across adjacent quarters (every ayah of all 6,236 ayahs in the 114 surahs appears in exactly 1 page and exactly 1 quarter).
  - Every `(surah_id, from_ayah, to_ayah)` is strictly within `1 <= from_ayah <= to_ayah <= QuranUtils.getAyahCount(surah_id)`.
- **Multi-Surah Resolution Example:** Selecting Page `604` resolves deterministically to 3 ordered segments: `(112, 1, 4, true)`, `(113, 1, 5, true)`, `(114, 1, 6, true)`.
- **Server-Side Re-Validation (`NFR-005`):** `initiate-upload` and `rpc_upsert_assignment` validate every submitted segment against Postgres `surahs` (`from_ayah >= 1 AND to_ayah <= ayah_count AND from_ayah <= to_ayah`), `1 <= segments.length <= 20`, and page/quarter bounds.

---

## 4. Audio Recording, Playback & Caching Specification (`FR-023`–`FR-028`, `FR-040`–`FR-041`, `ADR-006`)

### 4.1 Recording Engine (`lib/data/audio/record_audio_recorder_gateway.dart`)
- **Permission & Notice Gate (`FR-023`):**
  - First-time student recorder launch displays an in-app Arabic consent card explaining that voice recordings are uploaded privately to their active teacher, deleted automatically 14 days after evaluation (max 60 days if unevaluated), and never shared publicly (`NFR-010`). Stored in `SharedPreferences` (`audio_privacy_notice_accepted_v1`).
  - Calls `Permission.microphone.request()` via `permission_handler`. On `permanentlyDenied`, displays Arabic recovery sheet with button calling `openAppSettings()`.
- **Pre-Flight Device Storage Check (`FR-027`):** Check available free bytes in `<appDocs>` via a zero-dependency ~15-line Android Kotlin `MethodChannel` (`StatFs(filesDir.path).availableBytes` in `MainActivity.kt`); require **≥ 20 MB** free before starting recording; otherwise show localized Arabic warning.
- **Codec Configuration (`DEC-006`, `OQ-003`):**
  ```dart
  RecordConfig(
    encoder: AudioEncoder.aacLc,
    bitRate: runtimeConfig.audioBitRateBps, // default 48000 (configurable 32000..64000 via remote/build config)
    sampleRate: 44100,                      // verified vs 24000 Hz during AC-015 listening test
    numChannels: 1,                         // mono
    autoGain: false,                        // preserve natural Quran recitation dynamics / madd / ghunnah
    echoCancel: false,                      // avoid vocal distortion on Tajweed sibilants
    noiseSuppress: false,                   // avoid clipping quiet huruf (ه / ح / ث)
  )
  ```
- **Output Path:** `<appDocs>/recitation_drafts/<client_submission_id>.m4a` (atomic rename from `.tmp.m4a` on stop).
- **Duration & Size Guards (`FR-024`, `FR-028`):**
  - Hard warning banner at `14:00`; hard auto-stop and save at `15:00` (`900s`).
  - On stop: reject `< 2s` (offer re-record) and verify file size `<= 10,485,760 bytes` (`10 MB`).
- **Interruption & Lifecycle Handling (`FR-027`):**
  - Register `audio_session` interruption stream + `WidgetsBindingObserver`.
  - On `AudioInterruptionEvent(begin: true)` (incoming phone call, alarm) or `AppLifecycleState.paused`: invoke `recorder.pause()` (Android API 24+); if pause throws or `detached` fires, invoke `recorder.stop()` to finalize the `.m4a` `moov` atom cleanly and persist draft metadata to `OnlineRecitationDrafts` so zero corrupted files occur.

### 4.2 Playback & Bounded LRU Cache (`lib/data/audio/just_audio_player_gateway.dart` & `lru_audio_cache_repository_impl.dart`)
- **Resolution Order (`NFR-021`):**
  1. Check `AudioCacheEntries` for `submission_id` and verify file exists on disk → play via `AudioSource.file(path)` (**0 cloud egress**). Touch `lastAccessedAt = now()`.
  2. If not cached and `audio_status == 'available'`: call Edge Function `get-audio-url` (returns 10-minute signed URL), download to `<appCache>/recitation_audio_cache/<submission_id>.m4a.part`, atomically rename to `.m4a`, insert `AudioCacheEntries`, run LRU eviction if `SUM(sizeBytes) > 150 MB` (`157,286,400` bytes), then play via `AudioSource.file(path)`.
  3. If `audio_status != 'available'`: display Arabic banner `"انتهت صلاحية التسجيل الصوتي — التقييم النصي محفوظ"` (`FR-049`).
- **Player Controls (`FR-041`, `FR-048`):** Play/Pause, scrubbable seek bar, ±5s skip buttons, speed selector (`0.75×`, `1.0×`, `1.25×`, `1.5×`), `seek(Duration(milliseconds: timestampMs))` with verified `±0.5s` accuracy (`NFR-019`).
- **"Save Copy to Device" (`FR-061`):** Available only while cached/downloadable audio exists. Shows explicit Arabic confirmation dialog stating that the exported copy is stored outside Samma3ly cloud retention and local JSON backups, then exports via Android `share_plus` / file-save sheet.

### 4.3 Mandatory Real-Device Tajweed Listening Gate (`AC-015`, `OQ-003`)
Before freezing the release bitrate, execute on ≥2 physical Android devices (1 mid-range, 1 budget):
- Record identical 2-minute Arabic passages covering *ghunnah* (`نّ`/`مّ`), *qalqalah* (`ق ط ب ج د`), *madd*, and subtle *makharij* pairs (`س/ص`, `ت/ط`, `ح/ه`, `ذ/ظ`) at: (a) `32 kbps / 24 kHz`, (b) `32 kbps / 44.1 kHz`, (c) `48 kbps / 44.1 kHz`.
- Measure exact file size (must be `≤ 1.6 MB / 4 min` extrapolated), verify `just_audio` seek accuracy at 5 timestamps (`≤ ±0.5s`), and record owner/Quran-teacher blind listening sign-off. Lock `defaultAudioBitRateBps` (`48000` or `32000`) accordingly.

---

## 5. Audio Storage & Two-Phase Atomic Upload Protocol (`FR-029`–`FR-033`, `ADR-007`)

1. **Private Bucket:** `recitations` (`public = false`, `file_size_limit = 10485760`, `allowed_mime_types = ['audio/mp4', 'audio/x-m4a', 'audio/m4a']`).
2. **Object Path Convention:** `<student_uid>/<client_submission_id>.m4a` (no display names or PII in paths).
3. **Upload State & Consistency Guarantees:**
   - **Step A (`initiate-upload`):** Validates auth, active link, `teacher_id <> student_id`, assignment/parent ownership, canonical Quran segments, duration `2..900s`, declared `size_bytes <= 10 MB`, per-student quotas (`4/day`, `125/30d`, `5 pending`), and **Global Storage Circuit Breaker (`< 90%` of 1 GB = `900,000,000` bytes)**.
     - If `client_submission_id` already exists in `recitation_submissions` (retry after dropped response): returns `{already_finalized: true, submission_id}` (`200 OK`) — **zero duplicate rows (`FR-032`)**.
     - Otherwise inserts/updates `upload_intents(client_submission_id, student_id, teacher_id, storage_path, expected_size_bytes, duration_sec, metadata_json, status='uploading', expires_at=now()+24h)` and returns `{upload_mode: size <= 6MB ? 'direct' : 'tus', signed_upload_url, signed_token, storage_path}`.
   - **Step B (Binary Upload):**
     - `direct` (`≤ 6 MB`): HTTP `PUT` streaming chunks from disk to `signed_upload_url` with live progress (`0.0..1.0`) and `CancelToken` abort.
     - `tus` (`> 6 MB`): Supabase **Signed Resumable Upload** endpoint (`/storage/v1/upload/resumable/sign` authenticated via `x-signature` token minted by `initiate-upload` + strictly scoped `storage.objects` `SELECT`/`UPDATE` policies bound to active `upload_intents`) with 2 MB chunks; saves `tusUploadUrl` into `OnlineRecitationDrafts` so retry after disconnect resumes from last confirmed offset (`FR-030`).
   - **Step C (`finalize-submission`):**
     - Verifies `upload_intents` row belongs to `auth.uid()`.
     - Fetches object metadata + Range `bytes=0-31` from private `recitations` bucket using Storage Admin API.
     - **Magic-Byte Validation (`NFR-005`):** Verifies bytes `[4..7] == 'ftyp'` (ASCII `0x66 0x74 0x79 0x70`) AND major/compatible brand in `{'M4A ', 'isom', 'mp42', 'mp41', 'iso2', 'M4B '}` AND actual stored size `<= 10,485,760` bytes (`> 0`). If invalid, **immediately deletes object** and returns `422 INVALID_AUDIO_FORMAT`.
     - Inside a single DB transaction: re-checks active link, quotas, and `<90%` circuit breaker; inserts `recitation_submissions(status='submitted', audio_status='available', audio_expires_at=now()+60d)` + `recitation_submission_segments`; updates `recitation_assignments.status = 'submitted'` (if linked); updates `upload_intents.status = 'completed'`; inserts teacher `notifications` row (which triggers `dispatch-push` once via the authoritative `AFTER INSERT ON public.notifications` trigger); increments `ops_heartbeat.cached_storage_bytes`.
   - **Failure / Cancellation Recovery:**
     - Cancel mid-upload: aborts HTTP/TUS stream, reverts local draft to `draft` (`FR-030`). Any partial Storage object is cleaned by 24h orphan sweep (`FR-060`).
     - Network drop before `finalize-submission` returns: local draft transitions to `upload_failed` (never `submitted`!). On Retry, client calls `initiate-upload` with the **same `client_submission_id`** — if Step C had actually committed on server before response dropped, Step A immediately returns `already_finalized: true` (`FR-031`, `FR-032`).

---

## 6. Authoritative Technical State Machines

### 6.1 Submission Lifecycle (`BRD §17.1`)

| Source State | Destination State | Authorized Actor | Trigger | Preconditions & Validation | Side Effects | Error / Idempotency |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| *(none)* | `draft` *(local)* | Student | Finish recording | Local `.m4a` valid (`2..900s`, `<=10MB`) | Insert `OnlineRecitationDrafts` with UUIDv4 `client_submission_id` | Local file kept intact |
| `draft` | `deleted` *(local)* | Student | Delete draft | Status in (`draft`, `upload_failed`) | Delete local `.m4a` + draft row | Idempotent |
| `draft` / `upload_failed` | `uploading` *(local)* | Student | Tap Submit / Retry | Active link exists, online | Call `initiate-upload` → transfer audio | Revert to `draft` on cancel; `upload_failed` on network error |
| `uploading` | `draft` *(local)* | Student | Cancel upload | Transfer in progress | Abort HTTP/TUS stream; keep local `.m4a` | Orphan cleaned after 24h |
| `uploading` | `upload_failed` *(local)* | System | Network/5xx error | Transfer or finalize fails | Preserve local `.m4a`, `client_submission_id`, `tusUploadUrl` | Retryable safely |
| `uploading` | `submitted` *(cloud)* | System (`finalize-submission`) | Verified upload | Active link, quotas OK, bucket <90%, valid `ftyp` `.m4a` | Insert submission + segments, set `audio_expires_at = +60d`, assignment → `submitted`, notify teacher | Idempotent via `UNIQUE(client_submission_id)` |
| `submitted` | `withdrawn` *(cloud)* | Student (`lifecycle-action`) | Withdraw recitation | `submission.status == 'submitted'` AND `student_id = auth.uid()` | Delete Storage object immediately, `audio_status = 'deleted'`, revert assignment to `'needs_repeat'` if `parent_submission_id IS NOT NULL` else `'assigned'` (if no newer attempt & link active) | Returns `409 ALREADY_IN_REVIEW` if `in_review`/`evaluated` (`RULE-011`) |
| `submitted` | `in_review` *(cloud)* | Teacher (`rpc_start_submission_review`) | Open review / Save draft | `teacher_id = auth.uid()`, active link | Transition `submitted → in_review` (locks student withdrawal) | Idempotent if already `in_review` |
| `submitted` / `in_review` | `evaluated` *(cloud)* | Teacher (`rpc_publish_evaluation`) | Publish evaluation | `teacher_id = auth.uid()`, outcome in (`اجتاز`,`يُعاد`), valid optional scores | Evaluation → `published` (`edit_version=1`), `audio_expires_at = now() + 14d`, assignment → `completed`/`needs_repeat`, notify student | Idempotent (no duplicate publish) |
| `submitted` / `in_review` | `cancelled` *(cloud)* | Teacher or Student (`lifecycle-action`) | Terminate link / Delete account | Active link ended or account deleted | Immediately delete Storage object, `audio_status = 'deleted'` | Idempotent |
| `submitted` / `in_review` | `expired` *(cloud)* | System (`retention-sweep`) | `now() >= audio_expires_at` (60d) | Still unevaluated at day 60 | Delete Storage object, `audio_status = 'expired'`, revert linked assignment (if active link & no newer attempt) to `'needs_repeat'` if `parent_submission_id IS NOT NULL` else `'assigned'`, notify both parties | Idempotent |

### 6.2 Evaluation Lifecycle (`BRD §17.2`)

| Source | Destination | Actor | Trigger | Side Effects |
| :--- | :--- | :--- | :--- | :--- |
| *(none)* | `draft` | Teacher | Save evaluation draft / add note | Visible strictly to `teacher_id` (RLS denies student); ensures submission is `in_review`. |
| `draft` | `published` | Teacher (`rpc_publish_evaluation`) | Tap Publish | Validates mandatory `outcome` (`اجتاز`/`يُعاد`), optional scores `0.0–10.0`; sets `edit_version = 1`, `published_at = now()`; updates submission & assignment; notifies student; Teacher app upserts local `Session`. |
| `published` | `published` (`v+1`) | Teacher (`rpc_edit_published_evaluation`) | Edit published evaluation | Checks `expected_edit_version` (optimistic concurrency); increments `edit_version`, sets `edited_at = now()`; reconciles assignment (`completed` ↔ `needs_repeat`) if outcome flipped; notifies student (`"تم التعديل"`); Teacher app updates linked local `Session` idempotently. |

### 6.3 Teacher-Assigned Task Lifecycle (`BRD §17.3`)
- `assigned` → `submitted` (student finalizes submission with `assignment_id`) → `completed` (teacher publishes `اجتاز`) OR `needs_repeat` (teacher publishes `يُعاد`) → `submitted` (student finalizes linked retake inheriting `assignment_id`).
- `assigned` / `submitted` / `needs_repeat` → `cancelled` (teacher cancels task OR relationship ends).
- Post-publication outcome flip: `completed` ↔ `needs_repeat`.

### 6.4 Relationship Lifecycle (`BRD §17.4`)
- `pending` → `active` (teacher approves via `rpc_respond_connection_request` + links local student); `pending` → `rejected` (teacher rejects); `pending` → `cancelled` (student cancels).
- `active` → `ended` (either party calls `lifecycle-action: terminate_link` OR `delete_cloud_account` → cancels open assignments, cancels/purges pending unevaluated audio immediately, revokes ongoing audio URL minting, preserves published text read-only).

### 6.5 Cloud Audio Asset Lifecycle (`BRD §17.5`)
- `uploading` (`upload_intents`, 24h TTL) → `available` (`recitation_submissions`) → `deleted` (withdrawal / termination / account delete) OR `expired` (14d post-eval or 60d unevaluated via `retention-sweep`).

---

## 7. API, RPC & Edge Function Contracts

### 7.1 PostgreSQL `SECURITY DEFINER` RPCs (Tier 2)

All RPCs enforce `auth.uid() IS NOT NULL`, explicit ownership checks, `SET search_path = public`, atomic transactions, and localized error codes mapped by Flutter `AppError`:

| RPC Name | Actor | Inputs | Outputs | Key Validations / Rate Limits / Idempotency |
| :--- | :--- | :--- | :--- | :--- |
| `rpc_generate_invite_code()` | Online Teacher (`is_teacher`) | none | `{code, created_at}` | Revokes any previous active code (`revoked_at = now()`); generates 8-char code from `ABCDEFGHJKLMNPQRSTUVWXYZ23456789` (no `0/O/1/I`). |
| `rpc_redeem_invite_code(p_code)` | Online Student (`is_student`) | `p_code: text` | `{link_id, teacher_id, teacher_name, status:'pending'}` | Rate limit: max **10 failed attempts/hour** per `auth.uid()` (`NFR-006`). Rejects invalid/revoked code, self-link (`teacher_id = auth.uid()`), or existing `active`/`pending` link (`RULE-003`, `RULE-005`). Inserts teacher notification. |
| `rpc_lookup_invite_code(p_code)` | Online Student | `p_code: text` | `{teacher_display_name}` | Same 10/hr failure rate limit; returns only teacher display name for preview (`FR-010`), never leaks teacher email/ID if invalid. |
| `rpc_respond_connection_request(p_link_id, p_approve, p_reason)` | Online Teacher | `uuid, bool, text?` | `{link_id, status}` | Checks `link.teacher_id = auth.uid() AND status = 'pending'`. Re-verifies student has no other `active` link (partial unique index). Updates `active`/`rejected`, notifies student. |
| `rpc_cancel_connection_request(p_link_id)` | Online Student | `uuid` | `{link_id, status:'cancelled'}` | Checks `link.student_id = auth.uid() AND status = 'pending'`. Idempotent. |
| `rpc_upsert_assignment(p_assignment_id?, p_student_id, p_recitation_type, p_selection_mode, p_selection_meta, p_segments, p_due_date?, p_instructions?)` | Online Teacher | JSON/typed params | `{assignment_id, status}` | Checks active link with `p_student_id`, validates segments against `surahs` (`1..20` segments), edits allowed only while `status = 'assigned'`. Notifies student on create. |
| `rpc_cancel_assignment(p_assignment_id)` | Online Teacher | `uuid` | `{assignment_id, status:'cancelled'}` | Checks `teacher_id = auth.uid()`, `status IN ('assigned','submitted','needs_repeat')`. |
| `rpc_start_submission_review(p_submission_id)` | Online Teacher | `uuid` | `{submission_id, status:'in_review'}` | Checks `teacher_id = auth.uid()` & active link; transitions `submitted → in_review` atomically (locks student withdrawal). Idempotent if already `in_review`. |
| `rpc_publish_evaluation(p_submission_id, p_outcome, p_mem_score?, p_tajweed_score?, p_fluency_score?, p_accuracy_score?, p_general_notes?, p_timestamp_notes)` | Online Teacher | Typed params + JSONB notes | `{evaluation_id, edit_version:1, published_at, audio_expires_at}` | Validates `teacher_id = auth.uid()`, `outcome IN ('اجتاز','يُعاد')`, all 4 scores either all `NULL` or all `0.0..10.0`, `timestamp_ms <= duration_ms`. Atomically upserts evaluation (`published`), replaces timestamp notes, sets submission `evaluated` + `audio_expires_at = now()+14d`, updates linked assignment (`completed`/`needs_repeat`), inserts student notification (`type = 'evaluation_published'` on `اجتاز` or `'retake_requested'` on `يُعاد`, with `dedupe_key`). |
| `rpc_edit_published_evaluation(p_evaluation_id, p_expected_version, ...)` | Online Teacher | Same + `expected_version` | `{evaluation_id, edit_version, edited_at}` | Optimistic lock (`edit_version = p_expected_version`); enforces all-or-none scores; increments `edit_version`, updates `edited_at`, reconciles linked assignment if outcome flipped, notifies student (`type = 'evaluation_edited'`, `"تم التعديل"`). |
| `rpc_get_operator_health()` | Operator (`is_operator = true` ONLY) | none | `{total_storage_bytes, storage_pct, circuit_breaker_state, pending_submissions, last_sweep_at}` | Strictly enforces `is_operator = true` (`THREAT-009`); supports `FR-064` without exposing user PII. |

### 7.2 Supabase Edge Functions (Tier 3 — 6 Functions)

| Edge Function | Auth | Purpose & Contract | Error Codes |
| :--- | :--- | :--- | :--- |
| `POST /initiate-upload` | User JWT | Validates active link, quotas (`4/d`, `125/30d`, `5 pending`), file size `<=10MB`, duration `2..900s`, global storage `<90%` (`900 MB`), segments. Checks idempotency (`client_submission_id`). Creates/reuses `upload_intents` and returns `{already_finalized, upload_mode, signed_upload_url, storage_path, token}`. | `401`, `403 NO_ACTIVE_LINK`, `422 INVALID_PORTION/SIZE/DURATION`, `429 QUOTA_DAILY/MONTHLY/PENDING`, `503 STORAGE_CIRCUIT_BREAKER` |
| `POST /finalize-submission` | User JWT | Verifies `upload_intents` ownership, checks Storage object existence + actual size `<=10MB` + Range(0..31) **`ftyp` M4A magic bytes**, runs atomic DB finalize RPC `internal_finalize_submission` (`recitation_submissions` + segments + assignment update + `notifications` insert, which fires `dispatch-push` via DB trigger). | `401`, `404 INTENT_NOT_FOUND`, `422 INVALID_AUDIO_FORMAT`, `429 QUOTA_EXCEEDED`, `503 STORAGE_CIRCUIT_BREAKER` |
| `POST /get-audio-url` | User JWT | Validates `auth.uid()` is submission's `student_id` OR (`teacher_id` **AND** `teacher_student_links.status = 'active'` — strictly denying ended/former teachers per `FR-015`/`RULE-007`/`AC-008`), verifies `audio_status = 'available'`, mints **10-minute** signed Storage URL (`<=15m` per `NFR-004`). | `401`, `403 ACCESS_DENIED`, `410 AUDIO_EXPIRED` |
| `POST /lifecycle-action` | User JWT | Dispatches 3 privileged storage-deleting actions:<br>1. `withdraw_submission(submission_id)`: locks row if `status='submitted'`, deletes Storage blob, marks `withdrawn` + `audio_status='deleted'`, reverts linked assignment (`'needs_repeat'` if retake else `'assigned'`).<br>2. `terminate_link(link_id)`: marks `ended`, cancels open assignments, cancels & deletes Storage blobs of all `submitted`/`in_review` submissions under that link, notifies counterparty.<br>3. `delete_cloud_account(confirmation_text)`: ends active links (notifying counterparties), deletes ALL Storage blobs from `recitation_submissions` & `upload_intents` where `student_id = uid OR teacher_id = uid`, deletes `device_tokens`, deletes `auth.users` via Admin API (`ON DELETE CASCADE`). | `401`, `403`, `409 ALREADY_IN_REVIEW` |
| `POST /dispatch-push` | `X-Internal-Secret` Header (`INTERNAL_DISPATCH_SECRET`) | Invoked exclusively by the authoritative `AFTER INSERT ON public.notifications` DB trigger (`pg_net`); reads recipient `device_tokens`, sends metadata-only FCM HTTP v1 payload using `FIREBASE_SERVICE_ACCOUNT_JSON` secret, removes `UNREGISTERED` tokens, never throws back to block caller (`FR-059`). | Logs errors cleanly; returns `{sent, pruned, failed}` |
| `POST /retention-sweep` | `X-Cron-Secret` Header | Idempotent daily job (`pg_cron` + GH Actions fallback):<br>1. Delete Storage blobs for `evaluated` submissions where `audio_expires_at <= now()` → `audio_status='expired'`.<br>2. Send day 7 & 14 teacher reminders and day 45 both-party warnings for unevaluated submissions (using `reminder_stage` column for idempotency).<br>3. Purge unevaluated submissions where `audio_expires_at <= now()` (60d) → `status='expired'`, `audio_status='expired'`, revert linked assignment (`'needs_repeat'` if retake else `'assigned'`).<br>4. Purge `upload_intents` where `status='uploading' AND expires_at <= now()` (24h) + orphaned Storage objects.<br>5. Recompute `ops_heartbeat.cached_storage_bytes` via `service_role` RPC `internal_recompute_storage_bytes()`; emit operator alert if `>= 75%` (`750 MB`); update `ops_heartbeat`. | `401` if bad secret; returns JSON summary counts |

### 7.3 Direct PostgREST + RLS Reads/Writes (Tier 1)
- Paginated reads (`range(offset, offset + 19)`, default 20/page per `NFR-020`): Teacher Inbox (`recitation_submissions` filtered by status/student/type), Student Submission History, Assigned Tasks, Published Evaluations + Timestamp Notes, In-App Notifications (`notifications`), Connected Students.
- Direct RLS-protected writes: `profiles` display name update, `recitation_evaluations` draft upsert (teacher only, `status = 'draft'`), `evaluation_timestamp_notes` CRUD (teacher only while evaluation is `draft`), `notifications.read_at` update (recipient only), `device_tokens` upsert/delete (owner only).

---

## 8. Existing Samma3ly Feature Integration (`FR-050`–`FR-055`, `DEC-009`)

### 8.1 Idempotent Local `Session` Upsert (`OnlineSessionSyncService`)
Triggered automatically on the Teacher device immediately after `rpc_publish_evaluation` or `rpc_edit_published_evaluation` succeeds (and also lazily reconciled if a teacher signs in on a device where a published evaluation hasn't been synced locally yet):
1. Look up local `Student` by `cloudStudentId == submission.studentId`. If unlinked, skip cleanly (never create an orphan student).
2. Look up local `Session` by `onlineSubmissionId == submission.id`.
3. Inside a single Drift transaction:
   - **Upsert `Sessions`:** `studentId = localStudent.id`, `sessionType = 'فردي'`, `source = 'online_recitation'`, `onlineSubmissionId = submission.id`, `date = publishedAt (date)`, `time = HH:mm`, `notes = evaluation.generalNotes`.
   - **Upsert `SessionAttendances`:** `attendanceStatus = 'حاضر'`, `recitationOutcome = evaluation.outcome` (`'اجتاز'` or `'يُعاد'`).
   - **If `recitationType == 'new_memorization'`:**
     - Replace `SessionMemorizations` rows for this `sessionId` with all `1..N` canonical segments (`sortOrder = 0..N-1`, `surahId`, `fromAyah`, `toAyah`, `isFullSurah`) — cleanly supporting multi-surah pages/quarters via `ADR-005`!
     - Delete any stale `SessionRevisions` for this `sessionId`.
     - If any 4-criteria score was entered: upsert `SessionEvaluations` (`memorizationScore`, `tajweedScore`, `fluencyScore`, `accuracyScore`); else delete `SessionEvaluations` so `hasEvaluation == false` (`RULE-013`).
   - **If `recitationType == 'revision'`:**
     - Delete any stale `SessionMemorizations` and `SessionEvaluations` for this `sessionId`.
     - Replace `SessionRevisions` rows with the `1..N` canonical segments (`label = 'مراجعة أونلاين'`, `sortOrder = 0..N-1`, attaching the 4 scores onto segment 0 if entered so `Session.overallScore` computes accurately without inflating averages).
4. **Progress Rules (`FR-053`, `RULE-017`):**
   - Call `ProgressService.syncStudentProgress(localStudent.id)` and `syncGoalProgress(localStudent.id)` ONLY when `recitationType == 'new_memorization'`.
   - Because BOTH `SessionDao.getMemorizationsForStudent` AND `SessionDao.countByStudentAndAttendance` exclude `recitationOutcome == 'يُعاد'` (`excludeRepeatOutcome: true` in `ProgressService`), publishing **`يُعاد`** (or editing **`اجتاز` → `يُعاد`**) **guarantees zero progress or level advancement** (and cleanly recalculates/reverts if flipped from `اجتاز` to `يُعاد`). Also, `StudentDao` and `SessionDao` update paths MUST use partial `.write(companion)` (or explicitly carry `cloudStudentId`/`cloudLinkId`/`onlineSubmissionId`/`source`) so `ProgressService` or profile edits never clobber cloud links with `NULL`.
   - When `recitationType == 'new_memorization' && outcome == 'اجتاز'`: resolve which `JuzQuarters` (`1..240`) intersect the submission's canonical segments and present a non-intrusive bottom sheet / snackbar shortcut (**"تأكيد تحديث سجل الحفظ والأرباع"**) letting the teacher confirm marking `MemorizedRanges` and/or `JuzQuarterProgress` with 1 tap — **never silently auto-marking `JuzQuarterProgress`**.
5. **Reports & Dashboard Visibility (`FR-052`):** Existing `SessionRepositoryImpl`, `DashboardService`, `StudentDetailsScreen`, and `ReportsScreen` automatically read the upserted individual `Session` and display a subtle pill badge (`أونلاين`) when `session.source == 'online_recitation'`.

### 8.2 Prerequisite `BackupService` Hardening (`FR-054`, `FR-055`, `ADR-011`)
- Hardened before online link metadata ships: wraps `restore()` in `_db.transaction(...)`, adds the 5 omitted tables (`Groups`, `GroupMembers`, `GroupScheduleSlots`, `ScheduleExceptions`, `JuzQuarterProgress`), adds `v11` link metadata columns (`cloudUserId`, `cloudStudentId`, `cloudLinkId`, `onlineSubmissionId`, `source`, `SessionMemorizations.sortOrder`), preserves pre-`v10` JSON backward compatibility, and excludes cloud audio blobs, auth tokens, `OnlineRecitationDrafts`, and `AudioCacheEntries`.

---

## 9. 3-Layer Notification Architecture (`FR-056`–`FR-059`, `ADR-009`)

### 9.1 Supported Event Types (All 9 Mandatory Events)

| Event Type (`notifications.type`) | Recipient | Arabic Push Title (Metadata-Only, Zero PII/URLs) | Deep-Link Route |
| :--- | :--- | :--- | :--- |
| `connection_requested` | Teacher | `طلب انضمام طالب جديد` | `/online/teacher/students` |
| `connection_approved` | Student | `تم قبول طلب انضمامك للمعلم` | `/student` |
| `connection_rejected` | Student | `تم رفض طلب الانضمام` | `/student/profile` |
| `relationship_ended` | Counterparty | `تم إنهاء الارتباط` | `/online/notifications` |
| `assignment_created` | Student | `مهمة تسميع جديدة من معلمك` | `/student/assignments` |
| `submission_received` | Teacher | `تسميع صوتي جديد بانتظار التقييم` | `/online/teacher/submissions/:id` |
| `evaluation_published` | Student | `تم نشر تقييم تلاوتك` | `/student/submissions/:id` |
| `evaluation_edited` | Student | `تم تعديل تقييم تلاوتك` | `/student/submissions/:id` |
| `retake_requested` | Student | `مطلوب إعادة التسميع` | `/student/submissions/:id` |
| `pending_review_reminder` | Teacher | `لديك تسميعات بانتظار التقييم` | `/online/teacher/inbox` |
| `audio_expiry_warning` | Student & Teacher | `تنبيه: اقترب انتهاء صلاحية تسجيل صوتي` | `/online/notifications` |
| `storage_quota_warning` | Operator | `تنبيه سعة التخزين السحابي (75%+)` | `/online/operator-health` |

### 9.2 Graceful Degradation Guarantees (`FR-059`, `NFR-018`)
- If `google-services.json` is absent (local dev/CI) or FCM fails or OS notification permission is denied: `FcmPushAdapter` disables silently; in-app `notifications` feed + Supabase Realtime + pull-to-refresh deliver 100% of workflow state.

---

## 10. Retention, Quotas & Global Storage Circuit Breaker (`FR-060`–`FR-064`, `DEC-010`)

- **Configurable Policy Table (`public.quota_config`, single row):**
  - `max_submissions_per_day = 3`
  - `max_submissions_per_30d = 25`
  - `max_pending_submissions = 5` *(deprecated/unused — pending limit removed in `0026_remove_pending_submissions_limit.sql`)*
  - `max_audio_size_bytes = 10485760` (`10 MB`)
  - `max_audio_duration_sec = 900` (`15 min`)
  - `evaluated_retention_days = 14`
  - `unevaluated_retention_days = 60`
  - `orphan_retention_hours = 24`
  - `storage_limit_bytes = 1000000000` (`1 GB`)
  - `warning_threshold_pct = 75` (`750 MB`)
  - `circuit_breaker_pct = 90` (`900 MB`)
- **Circuit Breaker Execution (`FR-063`):**
  - `initiate-upload` and `finalize-submission` check `ops_heartbeat.cached_storage_bytes` (updated continuously on finalize/delete and reconciled daily from `storage.objects`).
  - At `>= 75%`: operator alert emitted (`storage_quota_warning`, deduped daily).
  - At `>= 90%`: `initiate-upload` returns HTTP `503` `{code: 'STORAGE_CIRCUIT_BREAKER'}` mapped to Arabic message: *"التخزين السحابي وصل للحد الأقصى مؤقتاً. يمكنك حفظ التسميع كمسودة محلية، بينما تظل قراءة التقييمات والوضع الأوفلاين متاحة بالكامل."* Reads, evaluations, audio playback, and offline teacher mode remain 100% available.
