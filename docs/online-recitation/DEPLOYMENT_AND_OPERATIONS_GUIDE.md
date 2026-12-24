# Samma3ly — Online Recitation Platform
# Deployment & Operations Guide

- **Document ID:** DOG-001
- **Status:** `APPROVED & FROZEN` (Gate D Approved `2026-12-09` — Owner verbatim: *"approve Gate D"*)
- **Date:** 2026-12-09
- **Approved Architecture Baseline:** `TARGET_ARCHITECTURE.md` (`TA-001`, Gate C Frozen)
- **Operating Cost Envelope:** `$0.00/month` (`BC-001`, `CCR-001`)

---

## 1. Development-to-Production Workflow Overview

```mermaid
flowchart LR
    DEV["Local Workstation\nFlutter + Drift v11\nSupabase CLI (Docker)"]
    CI["GitHub Actions CI\nbuild_runner + analyze\nflutter test + debug APK\nSQL RLS Tests"]
    STG["Optional Staging\n(Supabase Free #2)\nPre-release smoke"]
    PROD["Production\nSupabase Free #1 +\nFirebase Spark FCM +\nGitHub Releases APK"]
    OPS["GitHub Actions Ops\nDaily Retention Fallback\nWeekly Encrypted pg_dump"]

    DEV --> CI --> STG --> PROD
    OPS --> PROD
```

---

## 2. Local Development Environment Setup

### 2.1 Environment Configuration Template (`.env.example` — Committed to Git)
Create `.env.example` in repo root (real `.env.local` is strictly `.gitignore`d):
```dotenv
# Public client build-time defines (passed via --dart-define-from-file=.env.local)
SUPABASE_URL=http://127.0.0.1:54321
SUPABASE_ANON_KEY=your-local-or-hosted-publishable-anon-key
GOOGLE_WEB_CLIENT_ID=your-google-web-oauth-client-id.apps.googleusercontent.com
# Optional audio runtime tuning (default 48000 bps until locked by AC-015)
AUDIO_BITRATE_BPS=48000
```
- **Offline-Only Dev / CI Mode:** Running `flutter test` or `flutter run` with NO `--dart-define-from-file` sets `OnlineConfig.isConfigured == false`, booting Samma3ly cleanly in Offline Teacher Mode with zero network/Firebase errors (`ADR-002`).

### 2.2 Local Backend Commands (`supabase/`)
```powershell
# Start full local stack (Postgres 15, Auth, Storage, Realtime, Edge Runtime)
supabase start

# Apply all migrations 0001..0007 cleanly from scratch
supabase db reset

# Run automated PostgreSQL RLS & Security Denial Suite (AC-027)
supabase test db

# Serve Edge Functions locally with local env secrets (untracked supabase/.env.local)
supabase functions serve --env-file supabase/.env.local
```

### 2.3 Local Flutter Codegen & Test Commands (Matching `.github/workflows/ci.yml`)
```powershell
# 1. Scoped build_runner (ALL generated directories in ONE invocation!)
dart run build_runner build --delete-conflicting-outputs `
  --build-filter="lib/data/local/database/**.g.dart" `
  --build-filter="lib/domain/entities/**.g.dart" `
  --build-filter="lib/domain/entities/**.freezed.dart" `
  --build-filter="lib/core/errors/**.freezed.dart"

# 2. Drift schema verification (after any schemaVersion change)
dart run drift_dev schema dump lib/data/local/database/app_database.dart drift_schemas/
dart run drift_dev schema generate drift_schemas/ test/generated_migrations/

# 3. Static analysis & full tests
flutter analyze
flutter test
```

---

## 3. Production Backend Provisioning & Deployment Sequence (`T-032`)

Executed only AFTER `MAN-004`–`MAN-010` are completed and Gate D is approved:

1. **Link Production Project:** `supabase link --project-ref <prod-ref>`
2. **Push Database Migrations (`0001`–`0007`):**
   - `supabase db push` (provisions 18 tables, `recitations` private bucket, 100% RLS policies, 11 RPCs, `pg_cron` daily retention job + weekly `cron.job_run_details` pruner).
3. **Set Edge Function Secrets (Never Committed):**
   - `supabase secrets set FIREBASE_SERVICE_ACCOUNT_JSON=... CRON_SHARED_SECRET=... INTERNAL_DISPATCH_SECRET=... --project-ref <prod-ref>`
   - Insert `cron_shared_secret`, `internal_dispatch_secret`, and `project_url` into Supabase Vault for `pg_cron` / notification trigger `pg_net` calls (`MAN-009`).
4. **Deploy All 6 Edge Functions:**
   - *(Supabase CLI enforces JWT verification by default when `--no-verify-jwt` is omitted; pass bare `--no-verify-jwt` only for functions using custom shared-secret headers)*:
   - `supabase functions deploy initiate-upload`
   - `supabase functions deploy finalize-submission`
   - `supabase functions deploy get-audio-url`
   - `supabase functions deploy lifecycle-action`
   - `supabase functions deploy dispatch-push --no-verify-jwt` *(verifies `X-Internal-Secret` against `INTERNAL_DISPATCH_SECRET` inside function)*
   - `supabase functions deploy retention-sweep --no-verify-jwt` *(verifies `X-Cron-Secret` against `CRON_SHARED_SECRET` inside function)*
5. **Set Owner Operator Flag:**
   - After owner signs in once via Google OAuth, run one-time SQL in Supabase SQL Editor: `UPDATE public.profiles SET is_operator = true WHERE id = '<owner-uuid>';` (`FR-064`).
6. **Verify Storage & Auth Posture:**
   - Confirm `recitations` bucket `public = false`, `file_size_limit = 10485760`.
   - Confirm Supabase Auth Google provider enabled and Email signup disabled (`DEC-001`).

---

## 4. Android Release Build, Signing & GitHub Releases Distribution (`T-034`)

1. **Verify Release Prerequisites:**
   - `android/key.properties` & `samma3ly-release.jks` exist locally and are **untracked** (`git status`).
   - `android/app/google-services.json` (from `MAN-007`) is placed locally.
   - `.env.prod` (untracked/gitignored) holds production `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `GOOGLE_WEB_CLIENT_ID`, and locked `AUDIO_BITRATE_BPS` (`AC-015`).
   - Bump `version:` in `pubspec.yaml` (e.g., `2.0.0+3`, strictly higher `versionCode` than `1.0.0+2`).
2. **Build Signed Release APK:**
   ```powershell
   flutter build apk --release --dart-define-from-file=.env.prod
   ```
3. **Mandatory Pre-Release Static Secret Scan (`AC-028`):**
   - Verify APK signature (`apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk`) matches release SHA-1.
   - Scan repository & unzipped APK strings confirming **zero** occurrences of `service_role`, `BEGIN PRIVATE KEY`, `FIREBASE_SERVICE_ACCOUNT`, `CRON_SHARED_SECRET`, or DB password strings.
4. **In-Place Upgrade Smoke Test (`E2E-10`):**
   - Install `app-release.apk` directly OVER an existing `1.0.0+2` installation populated with offline students, groups, sessions, and `JuzQuarterProgress` via `adb install -r`. Verify zero data loss and `v10 → v11` migration success.
5. **Publish to GitHub Releases (`MAN-013`):**
   - Owner tags release (e.g., `v2.0.0`) and uploads `samma3ly-v2.0.0-android.apk` + `SHA256SUMS.txt` + Arabic/English release notes on GitHub Releases (`$0`).

---

## 5. Post-Deployment Smoke Test Checklist

Run immediately after every production deployment:

| # | Smoke Check | Command / Action | Expected Result |
| :-: | :--- | :--- | :--- |
| 1 | Unauth Private Storage Block | `curl -I https://<ref>.supabase.co/storage/v1/object/public/recitations/test.m4a` | HTTP `400`/`401`/`404` (never `200`). |
| 2 | Unauth `retention-sweep` Block | `POST /functions/v1/retention-sweep` with bad `X-Cron-Secret` | HTTP `401`. |
| 3 | Authorized `retention-sweep` Run | Trigger `.github/workflows/ops-maintenance.yml` daily job | HTTP `200`, `ops_heartbeat.last_sweep_at` updated. |
| 4 | Google OAuth Sign-In | Sign in on physical Android device | JWT issued, `profiles` row created, survives app restart. |
| 5 | Full Audio Loop | Record → Submit → Teacher Inbox → Cached Play → Publish Eval → Local Session | End-to-end success + FCM push arrives. |
| 6 | Billing Zero Check | Check Supabase Billing & Firebase Usage consoles | Plan = `Free` / `Spark`, `$0.00`, no payment method attached. |

---

## 6. Operational Runbook (For Project Owner)

### 6.1 Recurring Maintenance Schedule

| Task | Frequency | Automated? | Mechanism | Owner Action Required |
| :--- | :--- | :---: | :--- | :--- |
| Audio Retention Purge (14d eval / 60d uneval / 24h orphan) & Day 7/14/45 Reminders | Daily (`03:00` & `03:30 UTC`) | **Yes** | `pg_cron` primary + GitHub Actions fallback | None unless workflow failure email arrives. |
| Supabase 7-Day Inactivity Keep-Alive | Daily (`03:30 UTC`) | **Yes** | GitHub Actions `ops-maintenance.yml` | None. |
| `pg_cron` Log Pruning (`cron.job_run_details > 7d`) | Weekly | **Yes** | `pg_cron` SQL job | None. |
| Off-Platform Encrypted Logical DB Backup (`pg_dump`) | Weekly (Sun `04:00 UTC`) | **Yes** | GitHub Actions → AES-256 artifact (30d retention) | Quarterly test-restore drill locally. |
| Storage & Egress Quota Review | Monthly (5 min) | Semi-auto (75% alert) | In-app Operator Health + Supabase Usage Dashboard | Monitor trend vs. 75% (750 MB) & 80% egress (4 GB). |

### 6.2 Incident Troubleshooting & Recovery Procedures

#### Incident A: Supabase Free Project Paused (7-Day Inactivity)
- **Symptoms:** Online screens show Arabic outage banner; Offline Teacher Mode continues normally.
- **Recovery (2 minutes):**
  1. Log in to `https://supabase.com/dashboard` → select `samma3ly-prod` → click **Restore Project** (unpauses in ~60–90s with zero data loss).
  2. Check GitHub Actions `ops-maintenance.yml` logs to see why the daily keep-alive didn't run (e.g., GitHub disables scheduled workflows after 60 days of repo commit inactivity — click **Enable workflow**).
  3. Trigger `workflow_dispatch` on `ops-maintenance.yml` to verify `ops_heartbeat` updates.

#### Incident B: Storage Approaches 75% Warning or Hits 90% Upload Circuit Breaker
- **Symptoms:** Operator receives `storage_quota_warning`; at 90% (`900 MB`) students receive Arabic notice and save drafts locally while reads/evaluations continue.
- **Immediate Zero-Cost Remediation:**
  1. Trigger `retention-sweep` manually to clear any overdue evaluated/orphan blobs immediately.
  2. Check `ops_heartbeat` & SQL query for unusually large pending/unevaluated queues (remind teachers to evaluate pending items so 14-day timer starts).
  3. Optional config tuning (`$0`): reduce `quota_config.evaluated_retention_days` from `14` to `7` (requires owner approval if departing from frozen `DEC-010`, via formal BRD change control) or lock bitrate to `32 kbps` if `AC-015` passed.
  4. Long-term growth (> ~91–136 sustained students): initiate explicit owner approval (`RULE-024`) to upgrade to **Supabase Pro (`$25/mo`)**.

#### Incident C: FCM Push Delivery Stops Working
- **Symptoms:** In-app notifications and Realtime still work, but background Android lock-screen notifications stop arriving.
- **Diagnosis & Fix:**
  1. Inspect `dispatch-push` logs in Supabase Dashboard → Edge Functions.
  2. Check if Firebase service-account key was revoked/expired → regenerate (`MAN-008`) and update `FIREBASE_SERVICE_ACCOUNT_JSON` secret.
  3. Verify Android OEM battery optimization isn't killing FCM on the specific test device (`RISK-011`).

#### Incident D: Database Corruption / Accidental Data Loss Recovery
- **Recovery (RPO ≤ 7 days):**
  1. Download latest encrypted `samma3ly-db-backup-*.dump.enc` artifact from GitHub Actions.
  2. Decrypt locally (matching `ops-maintenance.yml` encrypt command `openssl enc -aes-256-cbc -pbkdf2 -iter 600000 -salt`): `openssl enc -d -aes-256-cbc -pbkdf2 -iter 600000 -in backup.dump.enc -out backup.dump -pass env:BACKUP_ENCRYPTION_KEY`.
  3. Verify integrity on local Docker Postgres (`pg_restore --list backup.dump`) before restoring into staging/production.

#### Incident E: Bad Release / Rollback Strategy
- **Backend Rollback:** Edge Functions redeploy previous Git tag (`git checkout <prev-tag> && supabase functions deploy <fn>`). Additive DB migrations are rolled forward with a corrective migration (never destructive down-migrations on live data without snapshot).
- **APK Rollback:** Mark broken GitHub Release as superseded and publish a patched release with incremented `versionCode` (Android forbids downgrading `versionCode` in place). Local Drift `v11` schema runs inside a single SQLite transaction, so failed client upgrades roll back cleanly to `v10`.
