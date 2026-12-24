# Samma3ly — Online Recitation Platform
# Manual Setup & External Dependencies Guide

- **Document ID:** MSG-001
- **Status:** `APPROVED & FROZEN` (Gate D Approved `2026-12-09` — Owner verbatim: *"approve Gate D"*)
- **Date:** 2026-12-09
- **Approved Architecture Baseline:** `TARGET_ARCHITECTURE.md` (`TA-001`, Gate C Frozen)
- **Financial Compliance:** **0 `BILLING_APPROVAL_REQUIRED` actions for MVP** (`$0.00/month`, zero credit card required — `BC-001`).

---

## 1. Classification Legend & Secret Hygiene Rules

| Classification | Meaning |
| :--- | :--- |
| **`OWNER_REQUIRED`** | Requires the human project owner to log in to a third-party web console or perform physical-device / legal sign-off. |
| **`CREDENTIAL_REQUIRED`** | Involves generating or placing private secrets/keystores into a secure secret vault (Supabase Secrets, GitHub Encrypted Secrets, or untracked local file). |
| **`EXTERNAL_APPROVAL_REQUIRED`** | Requires third-party console review/verification (e.g., Google OAuth consent screen publishing). |
| **`AGENT_EXECUTABLE`** | Can be executed autonomously by an authorized coding agent once prerequisites exist (e.g., local CLI installs check, running migrations against local Docker). |
| **`BILLING_APPROVAL_REQUIRED`** | Requires attaching a payment method or upgrading to a paid tier (**NONE required for MVP**; reserved strictly for post-MVP expansion > ~91–136 students). |

> **MANDATORY SECRET HYGIENE RULE (`NFR-007`):** NEVER paste private keys (`SUPABASE_SERVICE_ROLE_KEY`, `FIREBASE_SERVICE_ACCOUNT_JSON`, DB passwords, `CRON_SHARED_SECRET`, `BACKUP_ENCRYPTION_KEY`, or Android keystore passwords) into agent chat conversations or commit them to Git. Place them directly into the designated secret store (Supabase Secrets, GitHub Secrets, or untracked local files listed in `.gitignore`).

---

## 2. Manual Setup Master Index (Ordered by Earliest Need)

| Action ID | Title | Classification | Earliest Needed | Blocks Tasks | Cost |
| :--- | :--- | :--- | :---: | :--- | :---: |
| **MAN-001** | Install Local Backend Dev Tools (Docker Desktop, Supabase CLI, Deno) | `OWNER_REQUIRED` / `AGENT_EXECUTABLE` | Phase 1 | `T-006`..`T-013` | `$0` |
| **MAN-002** | Provide ≥2 Physical Android Devices (Mid-Range + Budget) | `OWNER_REQUIRED` | Phase 4 | `T-019` (`AC-015`), `T-033` | `$0` |
| **MAN-003** | Conduct Real-Device Arabic Tajweed Listening Sign-Off (`32 vs 48 kbps`) | `OWNER_REQUIRED` | Phase 4 | `T-019` (`AC-015`), `T-021` | `$0` |
| **MAN-004** | Create Supabase Organization & Free-Plan Project (`samma3ly-prod`) | `OWNER_REQUIRED` | Phase 7 (or Phase 3 for early OAuth test) | `T-015` (real OAuth), `T-032` | `$0` |
| **MAN-005** | Configure Google Cloud Console OAuth Consent Screen & Clients (Web + Android) | `OWNER_REQUIRED`, `EXTERNAL_APPROVAL_REQUIRED` | Phase 3 (for real device OAuth) / Phase 7 | `T-015` (device test), `T-032`, `T-033` | `$0` |
| **MAN-006** | Enable Google Provider in Supabase Auth (Web Client ID + Secret) | `OWNER_REQUIRED`, `CREDENTIAL_REQUIRED` | Phase 3 / Phase 7 | `T-015` (device test), `T-032`, `T-033` | `$0` |
| **MAN-007** | Create Firebase Spark Project (`$0`, No Blaze) & Register Android App (`com.samma3ly.app`) | `OWNER_REQUIRED` | Phase 6 | `T-030`, `T-032`, `T-033` | `$0` |
| **MAN-008** | Generate Firebase Admin Service Account JSON & Set Supabase Edge Secrets | `OWNER_REQUIRED`, `CREDENTIAL_REQUIRED` | Phase 6 / Phase 7 | `T-012` (live test), `T-030`, `T-032` | `$0` |
| **MAN-009** | Generate `CRON_SHARED_SECRET`, `INTERNAL_DISPATCH_SECRET` & Set Supabase Vault (`project_url` + Secrets) | `OWNER_REQUIRED`, `CREDENTIAL_REQUIRED` | Phase 7 | `T-032` | `$0` |
| **MAN-010** | Configure GitHub Repository Encrypted Secrets for Daily Ops & Weekly Backup | `OWNER_REQUIRED`, `CREDENTIAL_REQUIRED` | Phase 7 | `T-013` (live run), `T-032` | `$0` |
| **MAN-011** | Review & Approve Final Arabic Privacy, Minor Consent & Retention Notice Copy | `OWNER_REQUIRED` | Phase 3 / Phase 4 | `T-015`, `T-021`, `T-033` | `$0` |
| **MAN-012** | Verify Local Untracked Android Release Signing Credentials (`android/key.properties`) | `OWNER_REQUIRED`, `CREDENTIAL_REQUIRED` | Phase 7 | `T-034` | `$0` |
| **MAN-013** | Execute Hosted Two-Device UAT (`E2E-01`–`E2E-14`) & Publish GitHub Release | `OWNER_REQUIRED` | Phase 7 (Gate E) | `T-033`, `T-034` | `$0` |

---

## 3. Detailed Manual Action Specifications

### MAN-001 — Local Backend Dev Tools (Docker Desktop, Supabase CLI, Deno)
- **Responsible Actor:** Owner (install elevated binaries if absent) / Agent (verify via CLI).
- **Classification:** `OWNER_REQUIRED` (install) / `AGENT_EXECUTABLE` (verify).
- **Purpose:** Enables 100% local offline execution of Postgres 15, RLS `pgTAP`/SQL security tests (`T-009`), Storage, Auth, and Edge Functions (`T-010`–`T-013`) before touching any cloud account.
- **Official URLs:** `https://www.docker.com/products/docker-desktop/`, `https://supabase.com/docs/guides/local-development/cli/getting-started`, `https://deno.com/`.
- **Prerequisites:** Windows 10/11 with WSL2 enabled.
- **Configuration Instructions:** Install Docker Desktop (start daemon), install Supabase CLI (`winget install Supabase.CLI` or Scoop), and install Deno (`winget install DenoLand.Deno`).
- **Required Permissions:** Local Windows workstation admin (one-time install).
- **Public / Secret Values:** None.
- **Expected Result & Verification:** `docker info`, `supabase --version`, and `deno --version` all exit `0`.
- **Financial Implications:** `$0`.
- **Dependent Tasks:** `T-006`, `T-007`, `T-008`, `T-009`, `T-010`, `T-011`, `T-012`, `T-013`.
- **Earliest Point Needed:** Start of Phase 1 (`T-006`).

### MAN-002 — Provide ≥2 Physical Android Devices
- **Responsible Actor:** Project Owner.
- **Classification:** `OWNER_REQUIRED`.
- **Purpose:** Required for real Android hardware AAC-LC encoder Tajweed listening verification (`AC-015`) and cross-device Student-to-Teacher-to-Student E2E verification (`E2E-01`–`E2E-14`, `AC-001`).
- **Prerequisites:** Two Android phones (API 23+, ideally 1 mid-range + 1 budget/older OEM) with Google Play Services, working microphones, USB debugging enabled, and two distinct Google test accounts.
- **Expected Result & Verification:** `adb devices` lists both devices (or both can install the debug/release APK and connect to Wi-Fi/cellular).
- **Financial Implications:** `$0` (existing owner/family test devices).
- **Dependent Tasks:** `T-019`, `T-033`, `T-034`.
- **Earliest Point Needed:** Phase 4 (`T-019`).

### MAN-003 — Real-Device Arabic Tajweed Listening Sign-Off (`AC-015`)
- **Responsible Actor:** Project Owner (and/or qualified Quran teacher).
- **Classification:** `OWNER_REQUIRED`.
- **Purpose:** Locks the runtime AAC-LC bitrate (`48 kbps` vs. `32 kbps`) and sample rate (`44.1 kHz` vs. `24 kHz`) based on actual Arabic Quran pronunciation clarity (*ghunnah*, *qalqalah*, *madd*, `س/ص`, `ت/ط`, `ح/ه`).
- **Prerequisites:** `T-019` test harness built on `MAN-002` devices.
- **Configuration Instructions:** Record the standardized 2-minute Tajweed test passage on both devices at `32 kbps` and `48 kbps`, listen blindly via headphones & phone speaker, verify seeking accuracy (`±0.5s`) and file size (`<= 1.6 MB / 4 min`), and record sign-off in `IMPLEMENTATION_EXECUTION_TRACKER.md`.
- **Expected Result & Verification:** Written bitrate verdict (`48000` or `32000` bps) recorded.
- **Financial Implications:** `$0` (selecting `32 kbps` if clear expands `$0` free ceiling from ~91 to ~136 students).
- **Dependent Tasks:** `T-019`, `T-021`, `T-033`.
- **Earliest Point Needed:** End of `T-019` (Phase 4).

### MAN-004 — Create Supabase Organization & Free-Plan Project
- **Responsible Actor:** Project Owner.
- **Classification:** `OWNER_REQUIRED`.
- **Purpose:** Provisions the hosted `$0` backend (PostgreSQL, Auth, Private Storage, Realtime, Edge Functions).
- **Official URL:** `https://supabase.com/dashboard`
- **Prerequisites:** GitHub or email account for Supabase login.
- **Configuration Instructions:**
  1. Create Organization (`Samma3ly`) on **Free Plan** (**skip/do NOT add any credit card**).
  2. Create Project `samma3ly-prod` (select nearest region to Egypt/MENA, e.g., `eu-central-1` Frankfurt or `eu-west-1` Ireland).
  3. Generate a strong 24+ char Postgres password and save it in your password manager (never in Git/chat).
  4. *(Optional 2nd Free Project)* Create `samma3ly-staging` if you want an isolated staging target before production.
- **Public Configuration Values Produced:** `SUPABASE_URL` (`https://<ref>.supabase.co`), `SUPABASE_ANON_KEY` (publishable key from Settings → API).
- **Secret Categories Produced:** `SUPABASE_SERVICE_ROLE_KEY`, Postgres DB password / Session-pooler connection string (`SUPABASE_DB_BACKUP_URL`).
- **Secure Storage Location:** Owner password manager + GitHub Encrypted Secrets (`MAN-010`); `SUPABASE_URL`/`ANON_KEY` passed via local `--dart-define` / `.env.local` (gitignored).
- **Expected Result & Verification:** Project status = `Healthy`, Plan = `Free`, Billing = `No payment method attached`.
- **Financial Implications:** `$0.00/month` (hard-capped).
- **Dependent Tasks:** `T-015` (hosted OAuth verification), `T-032`, `T-033`.
- **Earliest Point Needed:** Phase 7 (`T-032`) — or Phase 3 if testing real hosted Google Sign-In early.

### MAN-005 — Google Cloud Console OAuth Consent Screen & Clients
- **Responsible Actor:** Project Owner.
- **Classification:** `OWNER_REQUIRED`, `EXTERNAL_APPROVAL_REQUIRED` (for switching Consent Screen from Testing to Production so external students can sign in).
- **Purpose:** Enables native Android Google Sign-In (`DEC-001`, `ADR-003`) at `$0` with zero custom domain.
- **Official URL:** `https://console.cloud.google.com/apis/credentials`
- **Prerequisites:** Google account; Android Debug SHA-1 (`keytool -list -v -keystore ~/.android/debug.keystore`) and Release SHA-1 (from `samma3ly-release.jks`).
- **Configuration Instructions:**
  1. Create GCP Project `samma3ly-auth` (**do NOT enable billing**).
  2. Configure **OAuth Consent Screen** → User Type: `External`, App Name: `سمَّعلي (Samma3ly)`, scopes: strictly `openid`, `email`, `profile` (non-sensitive scopes — requires **no** paid security assessment!). Add test users during dev; publish to Production before pilot launch.
  3. Create **OAuth Client #1 — Web Application** (`Samma3ly Supabase Web Client`): Authorized redirect URI = `https://<supabase-ref>.supabase.co/auth/v1/callback`. Record `GOOGLE_WEB_CLIENT_ID` (public) and `GOOGLE_WEB_CLIENT_SECRET` (secret).
  4. Create **OAuth Client #2 — Android (Debug)**: Package name = `com.samma3ly.app`, SHA-1 = local debug keystore SHA-1.
  5. Create **OAuth Client #3 — Android (Release)**: Package name = `com.samma3ly.app`, SHA-1 = release keystore SHA-1 (`MAN-012`).
- **Public / Secret Values:** Public: `GOOGLE_WEB_CLIENT_ID`. Secret: `GOOGLE_WEB_CLIENT_SECRET` (entered directly into Supabase Auth Dashboard in `MAN-006`).
- **Verification:** OAuth clients visible under Google Cloud Credentials; Consent screen shows only non-sensitive scopes (`openid`, `email`, `profile`).
- **Financial Implications:** `$0`.
- **Dependent Tasks:** `T-015` (device auth test), `T-032`, `T-033`, `T-034`.
- **Earliest Point Needed:** Phase 3/7 (`T-015` live verification / `T-032`).

### MAN-006 — Enable Google Auth Provider in Supabase
- **Responsible Actor:** Project Owner.
- **Classification:** `OWNER_REQUIRED`, `CREDENTIAL_REQUIRED`.
- **Purpose:** Allows Supabase Auth to verify Google ID tokens minted by `google_sign_in` v7.
- **Official URL:** `https://supabase.com/dashboard/project/_/auth/providers`
- **Prerequisites:** `MAN-004`, `MAN-005`.
- **Configuration Instructions:** In Supabase Dashboard → Authentication → Providers → Google: toggle Enabled, paste `GOOGLE_WEB_CLIENT_ID` and `GOOGLE_WEB_CLIENT_SECRET`, enable **"Skip nonce checks"** if required by Android Credential Manager ID tokens (verify during `T-015`/`T-032`), save. Ensure Email provider signup is disabled for MVP (`DEC-001`).
- **Verification:** Test login on physical Android device returns valid Supabase JWT and auto-creates `public.profiles` row.
- **Financial Implications:** `$0`.
- **Dependent Tasks:** `T-032`, `T-033`.
- **Earliest Point Needed:** Before hosted auth test (`T-032`).

### MAN-007 — Create Firebase Spark Project (FCM Only) & Register Android App
- **Responsible Actor:** Project Owner.
- **Classification:** `OWNER_REQUIRED`.
- **Purpose:** Enables `$0` Android background push notifications via FCM (`DEC-011`).
- **Official URL:** `https://console.firebase.google.com/`
- **Prerequisites:** Google account; Android package `com.samma3ly.app`.
- **Configuration Instructions:**
  1. Create project `samma3ly-fcm` (or link GCP project) strictly on **Spark Plan (`$0`)** — **do NOT upgrade to Blaze, do NOT enable Cloud Storage or Cloud Functions**.
  2. Add Android App: package name `com.samma3ly.app`, app nickname `Samma3ly`, release & debug SHA-1.
  3. Download `google-services.json` and place locally at `android/app/google-services.json` (ensure CI debug builds do not fail if absent, per `ADR-009`).
- **Public Config Values:** `android/app/google-services.json` (Android client app config).
- **Verification:** Firebase Console shows Spark Plan (`$0`), Cloud Messaging enabled, Android app `com.samma3ly.app` registered.
- **Financial Implications:** `$0` permanently.
- **Dependent Tasks:** `T-030`, `T-032`, `T-033`, `T-034`.
- **Earliest Point Needed:** Phase 6 (`T-030`).

### MAN-008 — Generate Firebase Service Account JSON & Set Supabase Secret
- **Responsible Actor:** Project Owner.
- **Classification:** `OWNER_REQUIRED`, `CREDENTIAL_REQUIRED`.
- **Purpose:** Allows Supabase Edge Function `dispatch-push` to authenticate with FCM HTTP v1 API without embedding credentials in the APK (`NFR-007`).
- **Official URL:** `https://console.firebase.google.com/` (Project Settings → Service Accounts).
- **Prerequisites:** `MAN-004`, `MAN-007`.
- **Configuration Instructions:**
  1. In Firebase Console → Project Settings → Service Accounts → **Generate new private key** (downloads JSON file locally outside repo).
  2. Set secret via CLI (never commit JSON): `supabase secrets set FIREBASE_SERVICE_ACCOUNT_JSON='<minified-json>' --project-ref <ref>`.
  3. Securely delete the temporary downloaded JSON file from your Downloads folder after storing a backup in your password manager.
- **Secure Storage Location:** Supabase Edge Function Secrets only.
- **Verification:** `supabase secrets list --project-ref <ref>` shows `FIREBASE_SERVICE_ACCOUNT_JSON` (hashed digest); test invocation of `dispatch-push` delivers push to test Android device.
- **Financial Implications:** `$0`.
- **Dependent Tasks:** `T-030` (live test), `T-032`, `T-033`.
- **Earliest Point Needed:** Phase 7 (`T-032`).

### MAN-009 — Generate & Store `CRON_SHARED_SECRET`, `INTERNAL_DISPATCH_SECRET` & Vault `project_url`
- **Responsible Actor:** Project Owner.
- **Classification:** `OWNER_REQUIRED`, `CREDENTIAL_REQUIRED`.
- **Purpose:** Authenticates daily `retention-sweep` triggers (`THREAT-014`) and `AFTER INSERT ON public.notifications` → `dispatch-push` calls (`ADR-009`, `F-006`) via Supabase Vault & Edge Function Secrets.
- **Official URL:** `https://supabase.com/dashboard` (SQL Editor / Vault).
- **Prerequisites:** `MAN-004`.
- **Configuration Instructions:**
  1. Generate two 32-byte random hex tokens locally (`openssl rand -hex 32`): one for `CRON_SHARED_SECRET` and one for `INTERNAL_DISPATCH_SECRET`.
  2. Set both in Supabase Edge Function Secrets: `supabase secrets set CRON_SHARED_SECRET=<cron_tok> INTERNAL_DISPATCH_SECRET=<push_tok> --project-ref <ref>`.
  3. Store all three entries in Supabase Vault via SQL Editor:
     - `SELECT vault.create_secret('<cron_tok>', 'cron_shared_secret');`
     - `SELECT vault.create_secret('<push_tok>', 'internal_dispatch_secret');`
     - `SELECT vault.create_secret('https://<ref>.supabase.co', 'project_url');`
  4. Store `CRON_SHARED_SECRET` in GitHub Actions Secrets (`MAN-010`).
- **Verification:** `retention-sweep` and `dispatch-push` reject missing/wrong headers with `401` and accept matching headers with `200`.
- **Financial Implications:** `$0`.
- **Dependent Tasks:** `T-032`.
- **Earliest Point Needed:** Phase 7 (`T-032`).

### MAN-010 — Configure GitHub Repository Encrypted Secrets
- **Responsible Actor:** Project Owner.
- **Classification:** `OWNER_REQUIRED`, `CREDENTIAL_REQUIRED`.
- **Purpose:** Enables automated daily retention fallback/keep-alive and weekly AES-256 encrypted `pg_dump` backups via GitHub Actions (`ADR-010`).
- **Official URL:** `https://github.com/Abd-Alrahman-Saed/Samma3ly/settings/secrets/actions`
- **Prerequisites:** `MAN-004`, `MAN-009`.
- **Secret Categories Stored in GitHub Actions Secrets:**
  - `SUPABASE_PROJECT_URL` (`https://<ref>.supabase.co`)
  - `CRON_SHARED_SECRET` (same 32-byte token from `MAN-009`)
  - `SUPABASE_DB_BACKUP_URL` (Supabase Postgres Session Pooler / Direct SSL URI with read-only or postgres backup credentials)
  - `BACKUP_ENCRYPTION_KEY` (32-byte random OpenSSL passphrase stored in owner's password manager)
- **Verification:** Manually trigger `.github/workflows/ops-maintenance.yml` (`workflow_dispatch`) → daily keep-alive returns `200`, weekly backup produces encrypted `.dump.enc` artifact, and decrypting + `pg_restore --list` succeeds locally.
- **Financial Implications:** `$0`.
- **Dependent Tasks:** `T-032`.
- **Earliest Point Needed:** Phase 7 (`T-032`).

### MAN-011 — Approve Final Arabic Privacy, Guardian Consent & Retention Notice Copy
- **Responsible Actor:** Project Owner.
- **Classification:** `OWNER_REQUIRED`.
- **Purpose:** Ensures minor/parent consent wording, first-recording retention notice, "Save copy to device" notice, and `"حذف حسابي السحابي"` warning accurately reflect owner's legal/community commitments (`DEC-010`, `DEC-012`).
- **Prerequisites:** Copy drafted in `T-015` / `T-021`.
- **Verification:** Owner review sign-off recorded in `IMPLEMENTATION_EXECUTION_TRACKER.md`.
- **Financial Implications:** `$0`.
- **Dependent Tasks:** `T-015`, `T-021`, `T-033`.
- **Earliest Point Needed:** Phase 3 (`T-015`).

### MAN-012 — Verify Untracked Android Release Keystore (`android/key.properties`)
- **Responsible Actor:** Project Owner.
- **Classification:** `OWNER_REQUIRED`, `CREDENTIAL_REQUIRED`.
- **Purpose:** Guarantees the online-enabled release APK is signed with the exact same key as existing Samma3ly `1.0.0+2` so existing offline users upgrade in-place with zero local SQLite data loss (`BC-002`, `DATA_MIGRATION_STRATEGY.md §5`).
- **Prerequisites:** Owner's existing untracked `android/key.properties` and `samma3ly-release.jks`.
- **Verification:** `keytool -list -v -keystore <jks>` matches SHA-1 registered in `MAN-005` & `MAN-007`, and `git status` confirms both files remain untracked/ignored.
- **Financial Implications:** `$0`.
- **Dependent Tasks:** `T-034` (and SHA-1 needed earlier in `MAN-005`/`MAN-007`).
- **Earliest Point Needed:** `MAN-005` (SHA-1) & `T-034` (Release APK build).

### MAN-013 — Execute Hosted Two-Device UAT & Publish GitHub Release
- **Responsible Actor:** Project Owner.
- **Classification:** `OWNER_REQUIRED`.
- **Purpose:** Final real-world acceptance verification across two physical Android devices (`E2E-01`–`E2E-14`, `AC-001`) and explicit publication of the signed APK on GitHub Releases (`BC-005`).
- **Official URL:** `https://github.com/Abd-Alrahman-Saed/Samma3ly/releases`
- **Prerequisites:** `T-032`, `T-033`, `T-034` release APK built and audited (`AC-028`).
- **Verification:** Signed APK installed over existing `1.0.0+2` on Device A & fresh install on Device B; all 14 E2E scenarios recorded `PASS`; GitHub Release published by owner with SHA-256 checksum.
- **Financial Implications:** `$0`.
- **Dependent Tasks:** Gate E Acceptance (`T-033`, `T-034`).
- **Earliest Point Needed:** End of Phase 7 (Gate E).
