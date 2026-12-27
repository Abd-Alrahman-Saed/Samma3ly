# Samma3ly — Online Recitation Platform
# Security Architecture & Threat Model

- **Document ID:** STM-001
- **Status:** `APPROVED & FROZEN` (Gate C Approved `2026-12-09` — Owner verbatim: *"approve Gate C"*; Technical Review Errata `v1.0.1` applied for `F-006`, `F-007`, `F-008`)
- **Date:** 2026-12-09
- **Authoritative BRD Baseline:** `BUSINESS_REQUIREMENTS_DOCUMENT.md` (`v1.0.0-approved`)
- **Governing Requirements:** `NFR-001`–`NFR-013`, `RULE-001`, `RULE-003`, `RULE-004`, `RULE-006`, `RULE-007`, `RULE-014`, `RULE-021`–`RULE-024`, `AC-027`–`AC-029`

---

## 1. Security Architecture Principles

1. **Zero Client Trust (`NFR-001`):** The Flutter APK is an untrusted client. Client-side UI mode (`Teacher Mode` vs. `Student Mode`), route guards, and form validators are UX conveniences only. Every authorization check, quota check, state transition, and relationship boundary is enforced server-side in PostgreSQL RLS, `SECURITY DEFINER` RPCs, and Edge Functions keyed exclusively by verified JWT `auth.uid()`.
2. **Deny-by-Default RLS (`NFR-002`):** Every table in `public` executes `ALTER TABLE ... ENABLE ROW LEVEL SECURITY; ALTER TABLE ... FORCE ROW LEVEL SECURITY;` with zero `anon` privileges on user tables (and explicit `REVOKE ALL` from `anon`/`public`). Static Quran reference tables (`surahs`, `mushaf_pages`, `juz_quarters`) allow authenticated `SELECT` only.
3. **Private-Only Audio Storage (`NFR-004`):** The `recitations` bucket has `public = false`, `file_size_limit = 10485760`, and MIME restrictions. Clients NEVER receive permanent URLs; playback URLs are minted exclusively by Edge Function `get-audio-url` with a **10-minute TTL** (strictly `<= 15 min`) after server-side ownership validation.
4. **Dual-Role Isolation (`DEC-002`, `NFR-003`):** Database `CHECK (teacher_id <> student_id)` constraints on `teacher_student_links`, `recitation_assignments`, `upload_intents`, `recitation_submissions`, and `recitation_evaluations` make self-linking, self-submission, and self-evaluation structurally impossible even if client state is tampered with.
5. **Secret Hygiene (`NFR-007`):** Only public client identifiers live in the APK (`SUPABASE_URL`, publishable `SUPABASE_ANON_KEY`, `GOOGLE_WEB_CLIENT_ID`, Android `google-services.json`). All privileged secrets (`SUPABASE_SERVICE_ROLE_KEY`, `FIREBASE_SERVICE_ACCOUNT_JSON`, `CRON_SHARED_SECRET`, `SUPABASE_DB_BACKUP_URL`, `BACKUP_ENCRYPTION_KEY`, Android release keystore) live strictly in Supabase Secrets, GitHub Encrypted Secrets, or untracked local owner files (`android/key.properties`).

---

## 2. Complete PostgreSQL RLS & Storage Policy Matrix

All `public` tables revoke all access from `anon` and grant minimal privileges to `authenticated`, bounded by the following RLS policies (`0005_rls_policies.sql`):

| Table | `SELECT` Policy (`authenticated`) | `INSERT` Policy | `UPDATE` Policy | `DELETE` Policy |
| :--- | :--- | :--- | :--- | :--- |
| `profiles` | `id = auth.uid()` OR exists `teacher_student_links` (`status IN ('pending','active','ended')`) pairing `auth.uid()` and `profiles.id` | Trigger only (`auth.users`) | `id = auth.uid()` — **WITH CHECK:** `is_operator` immutable (cannot self-promote to operator!) | Edge Function `delete_cloud_account` only |
| `invite_codes` | `teacher_id = auth.uid()` | RPC `rpc_generate_invite_code` only | RPC only | Denied |
| `invite_redeem_attempts` | Denied (internal RPC only) | RPC only | Denied | Retention sweep only |
| `teacher_student_links` | `teacher_id = auth.uid() OR student_id = auth.uid()` | RPC `rpc_redeem_invite_code` only | RPCs / `lifecycle-action` only | Denied (soft lifecycle `ended`/`rejected`/`cancelled`) |
| `surahs`, `mushaf_pages`, `juz_quarters` | `true` (authenticated read-only) | Denied | Denied | Denied |
| `recitation_assignments` | `teacher_id = auth.uid() OR student_id = auth.uid()` | RPC `rpc_upsert_assignment` only | RPCs / `lifecycle-action` only | Denied |
| `recitation_assignment_segments` | Exists parent assignment visible to `auth.uid()` | RPC only | RPC only | RPC only |
| `upload_intents` | `student_id = auth.uid()` | Edge Fn `initiate-upload` only | Edge Fn `finalize-submission` / `retention-sweep` only | Denied |
| `recitation_submissions` | `student_id = auth.uid() OR teacher_id = auth.uid()` | Edge Fn `finalize-submission` only | RPCs / Edge Fns only | Denied |
| `recitation_submission_segments` | Exists parent submission visible to `auth.uid()` | Edge Fn `finalize-submission` only | Denied (immutable after submit) | Denied |
| `recitation_evaluations` | `teacher_id = auth.uid()` **OR** (`student_id = auth.uid()` **AND** `status = 'published'`) | `teacher_id = auth.uid()` AND exists submission with `id = submission_id AND teacher_id = auth.uid() AND status IN ('submitted','in_review')` AND `status = 'draft'` | `teacher_id = auth.uid()` AND `status = 'draft'` (publishing & post-pub edits MUST go through `rpc_publish_evaluation` / `rpc_edit_published_evaluation`) | Denied |
| `evaluation_timestamp_notes` | Exists parent evaluation visible to `auth.uid()` (blocks student reading draft notes!) | Exists parent evaluation with `teacher_id = auth.uid() AND status = 'draft'` | Exists parent evaluation with `teacher_id = auth.uid() AND status = 'draft'` | Exists parent evaluation with `teacher_id = auth.uid() AND status = 'draft'` |
| `notifications` | `recipient_id = auth.uid()` | RPCs / Edge Fns only | `recipient_id = auth.uid()` — **WITH CHECK:** only `read_at` may change (trigger enforces immutability of other columns) | Denied |
| `device_tokens` | `user_id = auth.uid()` | `user_id = auth.uid()` | `user_id = auth.uid()` | `user_id = auth.uid()` |
| `quota_config` | `true` (authenticated read-only limits for client UX) | Denied | Service role / migration only | Denied |
| `ops_heartbeat` | Denied directly (read via `rpc_get_operator_health()` checking `is_operator = true`) | Denied | Service role only | Denied |

### 2.1 `storage.objects` Policies (`recitations` Private Bucket)
- **Direct Client `SELECT` on `storage.objects`:** Allowed **ONLY** on unfinalized upload paths matching an active `upload_intents` row (`student_id = auth.uid() AND storage_path = name AND status = 'uploading' AND expires_at > now()`) strictly to support TUS `HEAD` resume offset checks for `> 6 MB` recordings; **DENIED** for all finalized/submitted/other-user objects (all playback downloads MUST go through Edge Function `get-audio-url`, which verifies `student_id = auth.uid()` OR `teacher_id = auth.uid() AND teacher_student_links.status = 'active'` and mints a 10-minute signed URL).
- **Direct Client `INSERT` / `UPDATE` on `storage.objects`:** Allowed ONLY via **signed upload token** minted by `initiate-upload` (Direct PUT `<= 6 MB` or Signed Resumable TUS `/storage/v1/upload/resumable/sign` `> 6 MB`), strictly scoped to `(storage.foldername(name))[1] = auth.uid()::text` AND matching an active `upload_intents` row (`status = 'uploading' AND expires_at > now()`). Once `finalize-submission` flips `upload_intents.status = 'completed'`, client `SELECT`/`INSERT`/`UPDATE` on that object immediately revokes!
- **Direct Client `DELETE` on `storage.objects`:** **DENIED** (preventing students from deleting audio under review; deletions happen strictly through `lifecycle-action` and `retention-sweep` using Storage Admin API).

### 2.2 Anti-Privilege-Escalation Guard on `profiles`
A `BEFORE UPDATE` trigger (`trg_profiles_guard`) guarantees:
- Non-service callers cannot modify `id`, `is_operator`, or `created_at`.
- Once `is_minor = true`, `guardian_consent_confirmed` cannot be toggled back to `false`.
- Enabling `is_teacher = true` or `is_student = true` is allowed by the profile owner (explicit capability activation under `DEC-002`), while every cross-user action remains strictly gated by relationship records (`teacher_student_links`).

---

## 3. Secret Management & Key Separation

| Secret / Config | Sensitivity | Storage Location | Client Access? | Rotation Procedure |
| :--- | :---: | :--- | :---: | :--- |
| `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `GOOGLE_WEB_CLIENT_ID` | Public Client ID | `--dart-define` (build-time) + `.env.example` template | Yes (safe by design with 100% RLS) | Re-build APK if rotated |
| `android/app/google-services.json` | Public Firebase Android Config | Local build / GitHub Release Secret (untracked or project-scoped per Firebase docs) | Yes (Android FCM client ID only) | Re-download from Firebase Console |
| `SUPABASE_SERVICE_ROLE_KEY` | **CRITICAL SECRET** | Supabase Edge Function auto-injected env only | **NEVER** | Rotate in Supabase Settings → API |
| `FIREBASE_SERVICE_ACCOUNT_JSON` | **CRITICAL SECRET** | Supabase Edge Function Secret (`supabase secrets set`) | **NEVER** | Regenerate key in GCP IAM & update secret |
| `CRON_SHARED_SECRET` | **HIGH SECRET** | Supabase Vault + Edge Function Secret + GitHub Actions Secret | **NEVER** | Rotate quarterly or on exposure |
| `INTERNAL_DISPATCH_SECRET` | **HIGH SECRET** | Supabase Vault (`internal_dispatch_secret`) + Edge Function Secret (`dispatch-push`) | **NEVER** | Rotate quarterly or on exposure |
| `SUPABASE_DB_BACKUP_URL`, `BACKUP_ENCRYPTION_KEY` | **CRITICAL SECRET** | GitHub Actions Encrypted Secrets only | **NEVER** | Rotate DB password & AES key |
| `android/key.properties`, `samma3ly-release.jks` | **CRITICAL SECRET** | Owner offline backup + local untracked path (`.gitignore`) | **NEVER in Git** | Permanent app signing identity (cannot rotate without breaking upgrades) |

---

## 4. Minor & Guardian Privacy Safeguards (`DEC-012`, `NFR-009`–`NFR-013`)

1. **Strict Cloud Data Minimization:** Cloud tables store **zero** phone numbers, home addresses, parent phone numbers, or birthdates — only Arabic `display_name`, Google OAuth identity (in `auth.users`), capability flags, and guardian consent acknowledgement (`is_minor`, `is_parent_operated`, `guardian_consent_confirmed`, `guardian_consent_at`).
2. **Pre-Recording Transparency:** Before the first recording, students acknowledge a clear Arabic notice detailing audio privacy, teacher-only access, 14-day post-evaluation auto-deletion, and 60-day maximum unevaluated retention.
3. **Safe Contextual Push Notifications (`NFR-012`, amended 2026-12-24):** FCM payloads forward only server-authored contextual summaries (`portion_label_ar`, `recitation_type`, and `display_name`) with URL stripping, and never expose phone numbers, emails, signed audio URLs, evaluation scores, or teacher evaluation notes on device lock screens.
4. **Verifiable Physical Deletion (`FR-007`, `NFR-013`):** Account deletion (`delete_cloud_account`), student withdrawal, relationship termination (pending items), and retention sweeps issue explicit `supabase.storage.from('recitations').remove(paths)` calls and verify storage removal before updating `audio_status = 'deleted'/'expired'`.
5. **Preservation of Local Teacher Data on Cloud Delete (`RULE-023`):** Deleting a cloud account removes cloud assets/auth only and never deletes local teacher SQLite tables.

---

## 5. Comprehensive Threat Model (STRIDE)

### 5.1 Protected Assets
- **A1:** Private student Quran recitation audio files (`.m4a` — minors' voice data).
- **A2:** Teacher evaluations, scores, and timestamped Tajweed notes (including unpublished drafts).
- **A3:** Teacher–student relationship integrity & invite codes.
- **A4:** Zero-budget Supabase Free quotas (1 GB storage, 5 GB egress, 500 MB DB).
- **A5:** Existing local offline SQLite teacher database (`quran_management.db`).
- **A6:** Backend privileged secrets (`service_role`, Firebase service account, release keystore).

### 5.2 Threat Actors & Attack Scenarios

| Threat ID | STRIDE | Threat Actor & Attack Scenario | Likelihood | Impact | Concrete Architectural Mitigation | Negative Verification Test | Residual Risk |
| :--- | :---: | :--- | :---: | :---: | :--- | :--- | :--- |
| **THREAT-001** | Information Disclosure | **Unauthorized Student B** calls PostgREST or `get-audio-url` with Student A's `submission_id` or guesses storage path `<studentA>/<uuid>.m4a`. | Medium | **Critical** | Private bucket (`public=false`), RLS `student_id = auth.uid() OR teacher_id = auth.uid()`, `get-audio-url` checks ownership before minting 10m signed URL. | `AC-027`: Student B queries Student A's submission/eval & calls `get-audio-url` → `0 rows` / HTTP `403`. Direct unauth GET to Storage URL → `401/403` (`AC-028`). | Low (10m signed URL bearer risk if device compromised). |
| **THREAT-002** | Information Disclosure | **Teacher B (unrelated or former Teacher A after student switched)** attempts to read submissions/evaluations/audio belonging to Teacher A or Teacher B's new relationship. | Medium | **Critical** | Every submission/evaluation carries explicit `teacher_id`; RLS binds reads strictly to `teacher_id = auth.uid()`. On link termination (`ended`), pending audio is immediately purged and `get-audio-url` strictly requires `teacher_student_links.status = 'active'` for any teacher caller (`FR-015`/`RULE-007`/`AC-008`), denying signed audio URLs to former teachers while keeping published text read-only. | `AC-008` / `AC-027`: Teacher B queries Teacher A's submissions/evals → `0 rows`; terminated Teacher A calls `get-audio-url` on any submission under ended link → `403`. | Low. |
| **THREAT-003** | Elevation of Privilege | **Dual-Role User X** redeems their own invite code, submits recitations to themselves, or evaluates their own submissions (`DEC-002`). | Medium | High | DB `CHECK (teacher_id <> student_id)` on all 5 core tables + RPC check `IF v_teacher_id = auth.uid() THEN RAISE`. | `AC-004` / `AC-027`: Dual-role user calls `rpc_redeem_invite_code` with own code → rejected (`SELF_LINK_FORBIDDEN`). Direct SQL insert with `teacher_id = student_id` → constraint error. | None. |
| **THREAT-004** | Tampering / Info Disclosure | **Student** reads an unpublished `draft` evaluation or directly `INSERT`/`UPDATE`s `recitation_evaluations` / `evaluation_timestamp_notes` via PostgREST. | Medium | High | RLS `SELECT` for student requires `status = 'published'`; `INSERT`/`UPDATE`/`DELETE` policies strictly require `teacher_id = auth.uid()`. | `AC-027`: Student selects draft evaluation & timestamp notes → `0 rows`; Student inserts/updates evaluation → RLS violation (`42501`). | None. |
| **THREAT-005** | Tampering | **Student** overwrites or withdraws audio after Teacher already started reviewing (`in_review`) or published (`evaluated`). | Medium | Medium | Client `UPDATE`/`DELETE` on `storage.objects` is denied; `lifecycle-action: withdraw_submission` atomically locks submission and rejects `status != 'submitted'` with `409 ALREADY_IN_REVIEW`. | `AC-017`: Withdraw call while `in_review` or `evaluated` returns `409`; audio remains intact. | None. |
| **THREAT-006** | Spoofing / Brute Force | **Attacker** brute-forces 8-character teacher invite codes (`rpc_lookup_invite_code` / `rpc_redeem_invite_code`) to enumerate teachers or spam connection requests. | Medium | Medium | 8-char code from 32-char alphabet ($32^8 \approx 1.1 \times 10^{12}$ keyspace) + server-side rate limit (**max 10 failed attempts/hour** tracked in `invite_redeem_attempts`) + single active/pending link per student. | `AC-005`: 11th invalid invite attempt within 1 hour returns `429 RATE_LIMITED`. | Very Low. |
| **THREAT-007** | Denial of Service (Quota Exhaustion) | **Malicious/buggy client** bypasses Flutter app and uploads 50 MB non-audio files or spams 100 submissions/day to exhaust Supabase Free 1 GB storage. | High | **High** | Bucket `file_size_limit = 10 MB`; `initiate-upload` & `finalize-submission` enforce `4/day`, `125/30d`, `5 pending`, `<=10 MB`, `ftyp` M4A magic-byte check, and **90% (900 MB) global upload circuit breaker**; 24h orphan sweep deletes unfinalized uploads. | `AC-014` / `AC-032`: Direct API test uploading 11 MB or `.exe` renamed `.m4a` → `422` & object deleted; 5th daily submission → `429`; 90% simulated bucket → `503`. | Low (unfinalized partial uploads still bounded by 10 MB/intent & purged in 24h). |
| **THREAT-008** | Tampering / Replay | **Flaky network or replay attack** sends `finalize-submission` twice to create duplicate submissions and duplicate local teacher sessions. | High | Medium | `UNIQUE (client_submission_id)` on `recitation_submissions` + `UNIQUE (online_submission_id)` on local `Sessions`. | `AC-016` / `AC-024`: Calling `finalize-submission` twice returns same `submission_id` (count = 1); local upsert twice leaves 1 `Session`. | None. |
| **THREAT-009** | Elevation of Privilege | **Authenticated user** sends `UPDATE profiles SET is_operator = true` via PostgREST to view operator metrics. | Low | Medium | `BEFORE UPDATE` trigger `trg_profiles_guard` rejects any non-service mutation of `is_operator`. | `AC-027`: Authenticated user attempts `UPDATE profiles SET is_operator = true` → rejected. | None. |
| **THREAT-010** | Information Disclosure | **Secret leakage** in Git repository, build logs, or reverse-engineered Android APK (`service_role`, Firebase private key, DB password). | Low | **Critical** | Zero private secrets in Flutter codebase; Edge Functions read secrets solely from Supabase Secrets; automated static scan in CI/pre-release checks repo + APK strings. | `AC-028`: Automated grep/strings scan over repo & built release APK finds 0 secret patterns. | Low (depends on owner keeping local `key.properties` untracked). |
| **THREAT-011** | Information Disclosure | **Lock-screen sensitive data leak** via FCM push notifications revealing evaluation scores, teacher notes, contact PII, or signed audio links. | Medium | Medium | `dispatch-push` forwards only server-authored `title_ar`/`body_ar` (portion + `display_name` per 2026-12-24 owner amendment to `ADR-009`) with URL stripping + opaque entity UUIDs; RPCs never write scores, notes, phones, emails, or URLs into notifications (`NFR-012`). | `AC-030` + `dispatch_push_test.ts` + `rich_notifications_test.sql`: Inspect captured FCM payload & DB rows — zero scores, evaluation notes, contact PII, or URLs. | Low (`display_name` and portion appear on lock screens by explicit product decision). |
| **THREAT-012** | Information Disclosure / Shared Device | **Two users share one Android phone** (e.g. teacher & child or sibling); local audio cache or drafts leak across Google accounts. | Medium | Medium | `OnlineRecitationDrafts` and `AudioCacheEntries` store `ownerCloudUserId`; sign-out clears cloud audio cache and filters drafts by active `ownerCloudUserId`. | Unit/integration test: User B signing in after User A cannot see User A's drafts or cached audio. | Low (local offline teacher DB remains device-level by design `BC-002`). |
| **THREAT-013** | Tampering (Unlinked Local Hijack) | **Malicious student** attempts to claim an existing offline local student's history on the teacher's device. | Low | High | Local student linking (`Students.cloudStudentId`) is 100% teacher-initiated on the teacher's device (`DEC-004`, `RULE-006`) with no automatic name matching. | `AC-007`: Duplicate binding of 2 online students to 1 local student rejected by unique index. | None. |
| **THREAT-014** | Tampering (`retention-sweep`) | **External caller** attempts to invoke `POST /retention-sweep` to DoS Edge Function quota or trigger premature purges. | Low | Medium | Constant-time verification of `X-Cron-Secret` header (32-byte random secret); returns `401` immediately on mismatch; function only deletes rows genuinely past `audio_expires_at <= now()`. | Automated Edge Function test: missing/wrong `X-Cron-Secret` → `401`. | Very Low. |
