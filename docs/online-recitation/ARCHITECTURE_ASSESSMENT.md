# Samma3ly — Online Recitation Platform
# Architecture Assessment & Selection

- **Document ID:** AA-001
- **Status:** `APPROVED & FROZEN` (Gate C Approved `2026-12-09` — Owner verbatim: *"approve Gate C"*)
- **Date:** 2026-12-09
- **Provider & Package Revalidation Date:** 2026-12-09
- **Authoritative BRD Baseline:** `BUSINESS_REQUIREMENTS_DOCUMENT.md` (`v1.0.0-approved`, `FROZEN`)
- **Related ADRs:** `ARCHITECTURE_DECISION_RECORDS.md` (`ADR-001`–`ADR-012`)

---

## 1. Executive Summary & Architectural Selection

After revalidating current cloud provider restrictions, Flutter package ecosystems, and repository architecture against all approved business constraints (`BC-001`–`BC-005`), business decisions (`DEC-001`–`DEC-012`), functional requirements (`FR-001`–`FR-064`), and non-functional requirements (`NFR-001`–`NFR-028`), the selected architecture is:

> **Selected Architecture (Candidate A): Modular Monolith Flutter App (`Flutter + Riverpod + Drift/SQLite`) + `Supabase Free` (PostgreSQL + RLS + Supabase Auth w/ Google OAuth + Private Supabase Storage + Realtime + Edge Functions + `pg_cron`/`pg_net`) + `Firebase Cloud Messaging (Spark $0)` + `GitHub Releases` (Signed Android APK) + `GitHub Actions` (CI, Retention Fallback & Weekly Logical DB Backup).**

This is the **simplest, most secure, zero-budget-compliant architecture** that satisfies 100% of MVP `Must` requirements without credit-card activation, custom domains, paid VPS infrastructure, microservices, message brokers, or vendor-locked proprietary databases.

---

## 2. Candidate Architectures Evaluated

1. **Candidate A (SELECTED): Supabase Free + Google Sign-In OAuth + FCM (Spark `$0`) + GitHub Releases/Actions**
   - Relational PostgreSQL with native Row-Level Security (RLS), `SECURITY DEFINER` RPCs, private object storage with short-lived signed URLs & TUS resumable uploads, Realtime subscriptions, Deno Edge Functions, and `pg_cron`/`pg_net`.
2. **Candidate B (REJECTED for MVP): Firebase-Only (Firebase Auth + Cloud Firestore + Cloud Storage + Cloud Functions + FCM)**
   - Disqualified by **`BC-001` (Zero-Budget / No Billing Activation)**: Cloud Functions and new Cloud Storage buckets require upgrading to the **Blaze** pay-as-you-go plan with a credit card on file and uncapped overage risk. Firestore also lacks relational foreign keys, partial unique indexes (`DEC-003` single active teacher), and SQL joins needed for inbox filtering and quota checks.
3. **Candidate C (REJECTED): Appwrite Cloud Free**
   - Hard-capped at `$0` (2 GB storage, 5 GB bandwidth), but constrained to **2 functions per project** (insufficient for clean separation of upload validation, signed URLs, FCM push, account deletion, and retention cleanup), **250K DB writes/mo**, and document-oriented TablesDB lacking PostgreSQL relational constraints (`CHECK (teacher_id <> student_id)`, partial unique indexes, relational RLS joins).
4. **Candidate D (REJECTED for MVP): Custom ASP.NET Core / Node.js Backend + Self-Hosted PostgreSQL + Object Storage**
   - Disqualified by **`BC-001`** (reliable 24/7 hosting, managed Postgres, TLS domain, and object storage require paid VPS/cloud plans or credit-card-verified trials) and excessive operational complexity for a solo student operator (patching, uptime, auth/JWT hardening, signed URL signing, TLS renewal, backups).
5. **Candidate E (DEFERRED Post-MVP): Supabase Free + Cloudflare R2 Hybrid Storage**
   - Cloudflare R2 offers 10 GB-month storage and `$0` egress, **but strictly requires a credit card on file to enable R2 and enforces pay-as-you-go billable overages with no hard cap** — directly violating **`BC-001`** and **`RULE-024`**. It also requires custom S3 presigned-URL brokering and still leaves Supabase Free subject to the 7-day inactivity pause and no native DB backups. Evaluated as a deferred post-MVP option only (with Supabase Pro `$25/mo` preferred if billing is ever approved, per `CCA-001 §5.3`).

---

## 3. Revalidated Provider & Package Restrictions (Verified `2026-12-09`)

### 3.1 Cloud & Distribution Providers

| Provider | Verified Free-Tier Envelope (`2026-12-09`) | Credit Card / Billing | Key Restrictions Affecting Architecture | Official Verification URLs |
| :--- | :--- | :---: | :--- | :--- |
| **Supabase Free Plan** | 2 active projects; **500 MB** Postgres DB; **1 GB** Storage (50 MB max/file); **5 GB** uncached + **5 GB** cached egress/mo; **50K** Auth MAU; **200** peak Realtime conns / **2M** msgs/mo; **500K** Edge Function invocations/mo (256 MB RAM, 2s CPU, 150s wall-clock, 100 functions max); `pg_cron` + `pg_net` enabled | **None** (hard-capped, `$0` overage) | 1. **7-day inactivity pause** stops `pg_cron` if project pauses → mitigated by external GitHub Actions daily cron ping/fallback (`ADR-010`).<br>2. **No native DB backups** → mitigated by weekly GitHub Actions `pg_dump`.<br>3. **Built-in Auth SMTP** (2 emails/hr, team only) → bypassed via Google OAuth (`DEC-001`).<br>4. **Private signed-URL audio** draws from **5 GB uncached egress** → mitigated by 150 MB client LRU cache (`ADR-006`). | `https://supabase.com/pricing`<br>`https://supabase.com/docs/guides/platform/manage-your-usage`<br>`https://supabase.com/docs/guides/functions/limits`<br>`https://supabase.com/docs/guides/storage/uploads/resumable-uploads`<br>`https://supabase.com/docs/guides/database/extensions/pg_cron` |
| **Google Cloud Console (OAuth 2.0)** | Unlimited standard Android/Web Google Sign-In OAuth | **None** | Requires Web OAuth Client (for Supabase `signInWithIdToken` audience check) + Android OAuth Client (`com.samma3ly.app` + release/debug SHA-1). | `https://supabase.com/docs/guides/auth/social-login/auth-google` |
| **Firebase Spark Plan (FCM Only)** | Unlimited FCM push delivery on Android | **None** | **FCM only** on Spark (`$0`). Firebase Storage & Cloud Functions are **not used** (require Blaze). Push sent from Supabase Edge Functions via FCM HTTP v1 API using a service-account JSON stored solely in Supabase Secrets. | `https://firebase.google.com/pricing`<br>`https://firebase.google.com/docs/cloud-messaging/send-message` |
| **Cloudflare R2** | 10 GB storage, `$0` egress | **REQUIRED** (pay-as-you-go overages) | **Disqualified for MVP (`BC-001`).** | `https://developers.cloudflare.com/r2/pricing/` |
| **Appwrite Cloud Free** | 2 GB storage, 5 GB bandwidth, 2 functions, 250K DB writes | **None** | 2-function limit and non-relational TablesDB are inferior for Samma3ly's relational RLS and 6 server operations. | `https://appwrite.io/pricing` |
| **GitHub Releases & Actions** | Unlimited public release assets (2 GB/file); unlimited public-repo Actions minutes (2,000 mins/mo private) | **None** | Signed release APK (`com.samma3ly.app`) distributed via GitHub Releases; CI + scheduled retention fallback + weekly DB backup run on GitHub Actions. | `https://docs.github.com/en/billing/managing-billing-for-products/about-billing-for-github-actions` |

### 3.2 Flutter Packages Compatibility Assessment (Verified `2026-12-09`)

Baseline toolchain: Flutter `3.44.6`, Dart `3.12.2`, `drift: 2.34.0` (exact pin), `drift_dev: 2.34.0` (exact pin), `flutter_riverpod: ^2.5.1`, `go_router: ^14.2.0`, `freezed: ^3.2.5`, Android Java 17 + `desugar_jdk_libs: 2.1.4`.

| Package | Role | Verified Stable Line (`2026-12-09`) | Compatibility & Integration Notes |
| :--- | :--- | :--- | :--- |
| `supabase_flutter` | Auth, PostgREST, Storage, Realtime, Edge Functions | `^2.10.0`–`^2.18.3` (stay on stable `2.x`; avoid `3.0.0-dev`) | Pure Dart/Flutter SDK; isolated strictly in `lib/data/remote/`. Uses `flutter_secure_storage` / `shared_preferences` internally for PKCE/session persistence. Does not conflict with `drift: 2.34.0`. |
| `google_sign_in` | Native Android Google OAuth (ID token for Supabase) | Pin **`^6.3.0`** OR **`^7.x`** (recommend **`^6.3.0`** or explicitly adopt `^7.x` Credential Manager — see `ADR-003`) | **Critical API Breakage Found:** `v7.0+` switches to Android Credential Manager (`GoogleSignIn.instance.initialize(serverClientId: webClientId)` + `authenticate()`), requiring `minSdk >= 23` and `serverClientId = Web Client ID`. `ADR-003` standardizes on `google_sign_in ^7.x` (modern Android Credential Manager, avoids Google's deprecated legacy Sign-In SDK) with explicit `minSdk` verification. |
| `record` | Native Android AAC-LC mono `.m4a` recording + amplitude stream | `^6.x`–`^7.2.0` | Uses Android `MediaRecorder` / `AudioRecord` with `AudioEncoder.aacLc`, `numChannels: 1`, `bitRate: 48000` (configurable), `sampleRate: 44100` (validated in `AC-015`). Supports pause/resume on Android API 24+. |
| `just_audio` | Seekable `.m4a` playback, speed control (`0.75×`–`1.5×`), position stream | `^0.9.46` (or `^0.10.x` if stable) | Backed by Android ExoPlayer/Media3; accurate millisecond seeking (`±0.5s` per `NFR-019`) on local cached `.m4a` files. Pair with `audio_session` for phone-call / focus interruption handling (`FR-027`). |
| `audio_session` | Android audio focus & call-interruption lifecycle | `^0.1.25`+ | Required alongside `record` and `just_audio` so incoming phone calls or competing audio apps cleanly pause recording/playback without corrupting `.m4a` files (`FR-027`). |
| `firebase_core` + `firebase_messaging` | Android FCM push token registration & message delivery | `firebase_core ^3.x`/`^4.x`, `firebase_messaging ^15.x`/`^16.1.1` | Requires Google Services Gradle plugin (`com.google.gms.google-services`) + `android/app/google-services.json`. Initialized fail-safely in `bootstrap.dart` so offline mode and CI debug builds without Firebase config still pass (`FR-001`, `FR-059`). |
| `permission_handler` | Runtime Android `RECORD_AUDIO` permission + Settings deep-link | `^11.4.0`+ | Cleanly handles granted / denied / permanentlyDenied (`openAppSettings()`) required by `FR-023`. |
| `connectivity_plus` | Network reachability awareness for offline drafts & retry banners | `^6.1.0`+ | Lightweight trigger for auto-resuming UI banners and retry prompts (`FR-026`, `FR-030`). |
| `http` (or `dio` / TUS helper) | Upload progress streaming & TUS resumable upload (>6 MB) | `http` (already transitive) + lightweight Dart TUS client (`tus_client_dart` or ~120-line RFC-compliant TUS helper) | Standard `supabase_flutter` `uploadBinary` lacks granular byte-progress + mid-stream cancellation; a thin custom streaming/TUS uploader in `lib/data/remote/storage/resumable_audio_uploader.dart` gives deterministic progress, cancellation, and TUS resumability with zero heavy dependency bloat (`ADR-007`). |

> **Dependency Pin Guard:** Adding these packages MUST preserve `drift: 2.34.0` and `drift_dev: 2.34.0` exact pins and `.github/workflows/ci.yml` scoped `build_runner` execution (`NFR-024`).

---

## 4. 15-Dimension Comparative Architecture Matrix

Scoring scale: **5 = Optimal**, **4 = Strong**, **3 = Acceptable w/ mitigations**, **2 = Weak**, **1 = Disqualified / Fails constraint**.

| # | Evaluation Dimension | **Cand. A: Supabase Free + FCM (Selected)** | **Cand. B: Firebase-Only** | **Cand. C: Appwrite Free** | **Cand. D: Custom ASP.NET Core** | **Cand. E: Supabase + R2** |
| :-: | :--- | :---: | :---: | :---: | :---: | :---: |
| 1 | Functional Requirements Coverage (`FR-001`–`FR-064`) | **5** — Full relational SQL, Auth, private storage, Realtime, Edge Functions, `pg_cron` | **4** — Weak relational constraints & joins | **3** — 2-function limit forces awkward monolith | **5** — Full custom control | **5** — Covers all FRs |
| 2 | Non-Functional Requirements Coverage (`NFR-001`–`NFR-028`) | **5** — Native Postgres RLS, private signed URLs, TLS 1.2+, pagination | **4** — Good rules, harder cross-entity atomic invariants | **3** — Weaker multi-table permission rules | **4** — Depends on owner security execution | **4** — Added proxy hop for R2 URLs |
| 3 | Existing Repository Compatibility | **5** — Cleanly fits behind `lib/domain/repositories/` & Riverpod; leaves Drift offline DB untouched | **4** — Clean behind repos | **4** — Clean behind repos | **4** — Needs custom HTTP/JWT/WS client | **4** — Extra S3 signing layer |
| 4 | Current Free-Tier Limitations | **4** — 1 GB storage / 5 GB egress (~93–140 students w/ `DEC-010`); 7d pause & no native backup mitigated | **1** — Storage & Functions gated behind Blaze card | **3** — 2 GB storage, 5 GB egress, 250K writes, 2 functions | **1** — No reliable zero-cost 24/7 host + Postgres + S3 | **1** — R2 requires credit card |
| 5 | Authentication Feasibility (`DEC-001`) | **5** — Native Google OAuth ID-token exchange (`$0`, no domain/SMTP) | **5** — Native Google Auth | **4** — Google OAuth supported | **3** — Must implement OAuth token validation & JWT refresh | **5** — Same as Cand. A |
| 6 | Audio Storage & Bandwidth | **4** — Private bucket, TUS resumable, 15m signed URLs; 1 GB cap mitigated by 14d retention + 150 MB cache | **1** — Blaze required | **4** — 2 GB storage, 5 GB egress | **2** — Needs external object storage | **5** — 10 GB / `$0` egress (post-MVP) |
| 7 | Security (`NFR-001`–`NFR-008`) | **5** — Defense-in-depth: Postgres RLS + DB `CHECK`s + partial unique indexes + Storage RLS + Edge Functions | **4** — Firestore Rules strong; no DB-level `CHECK`/FK | **3** — Collection-level permissions less expressive | **3** — Solo developer bears full auth/TLS/OS attack surface | **4** — Extra R2 secret management |
| 8 | Implementation Complexity | **4** — Managed auth/DB/storage/realtime; SQL migrations + 6 small Edge Functions | **3** — NoSQL denormalization for inbox/filters | **3** — Function multiplexing workaround | **2** — High boilerplate (auth, WS, storage, cron, deploy) | **3** — Extra R2 presign + cleanup sync |
| 9 | Operational Complexity (Solo Student) | **4** — Managed platform; automated daily cron + weekly GH Actions `pg_dump` | **5** — Fully managed (if paid) | **4** — Managed | **1** — Full server/DB/TLS/backup ops burden | **3** — Two cloud providers to monitor |
| 10 | Scalability | **4** — Pilot (15) at 14.4% storage; up to ~93–140 free; seamless 1-click upgrade to Supabase Pro (`$25/mo` → 500+ students) | **5** — Scales on Blaze | **3** — Tighter free write/function ceilings | **5** — Scales with budget | **5** — Scales audio to 10 GB free |
| 11 | Vendor Lock-In | **4** — Standard PostgreSQL SQL + RLS + S3-like storage; easily portable to self-hosted Supabase or ASP.NET Core + Postgres | **2** — Proprietary Firestore data model & rules | **3** — Appwrite-specific TablesDB | **5** — Zero vendor lock-in | **4** — S3 API portable |
| 12 | Migration Feasibility | **5** — `pg_dump` exports entire DB; storage paths are clean UUID paths; client talks only to `lib/domain/repositories/` | **2** — NoSQL → SQL rewrite | **3** — Custom export needed | **5** — Self-owned | **4** — Clean storage abstraction |
| 13 | Reliability | **4** — Managed Postgres/Storage; 7d pause mitigated by daily GH Actions ping; offline-first client survives outages | **5** — High SLA (Blaze) | **4** — 7d pause also applies | **2** — Single-VPS failure risk | **3** — Two-vendor failure surface |
| 14 | Long-Term Maintainability | **5** — Declarative SQL migrations (`supabase/migrations/`), typed Dart repos, minimal moving parts | **3** — Denormalized Firestore fan-out maintenance | **3** — Smaller Flutter ecosystem | **3** — High maintenance surface | **4** — Dual storage/DB lifecycle sync |
| 15 | Financial Risk (`BC-001`) | **5** — **`$0` guaranteed** (no card, hard-capped, 90% app circuit breaker) | **1** — **FAIL** (Blaze card + uncapped overages) | **5** — Hard freeze (`$0`) | **1** — **FAIL** (recurring hosting cost) | **1** — **FAIL** (R2 card + uncapped overages) |
| — | **Verdict** | **SELECTED (68/75 — Passes ALL Mandatory Constraints)** | **REJECTED (`BC-001` violation)** | **REJECTED (Function/Relational limits)** | **REJECTED (`BC-001` & Ops burden)** | **DEFERRED Post-MVP (`BC-001` violation)** |

---

## 5. Key Architectural Principles Governing Gate C

1. **Zero-Budget Hard-Cap Invariant (`BC-001`, `RULE-024`):** Every selected cloud component requires `$0` and zero credit cards. Application-level quotas (`FR-062`) and the 75%/90% storage circuit breaker (`FR-063`) protect the 1 GB Supabase Free cap proactively.
2. **Offline-First Preservation (`BC-002`, `BC-004`):** Existing Drift SQLite tables, offline DAOs, services, and teacher screens remain 100% functional with zero network connectivity and zero Supabase/Firebase dependency. Cloud failures fail closed for cloud actions and never crash or block offline mode.
3. **Strict Domain Boundary Isolation (`NFR-023`):** `lib/domain/` MUST NEVER import `supabase_flutter`, `google_sign_in`, `firebase_messaging`, `record`, or `just_audio`. All external SDKs sit behind abstract repository/service contracts in `lib/domain/repositories/` and implementations in `lib/data/remote/` and `lib/data/audio/`.
4. **Simplest Trusted Execution Model (`ADR-008`):** No microservices, no Kubernetes, no Redis, no message brokers. Three clean backend execution tiers on Supabase:
   - **PostgREST + RLS** for straightforward authenticated reads and single-row user-scoped writes.
   - **PostgreSQL `SECURITY DEFINER` RPC functions** for atomic multi-table state transitions (`redeem_invite_code`, `approve_connection`, `terminate_relationship`, `withdraw_submission`, `publish_evaluation`, `edit_published_evaluation`, `upsert_device_token`, `mark_notifications_read`).
   - **Supabase Edge Functions (6 bounded TypeScript/Deno functions)** exclusively for operations requiring Storage admin access, magic-byte inspection, signed URL minting, external FCM HTTP v1 calls, Auth admin user deletion, or scheduled retention sweeps.
5. **Defense in Depth for Dual-Role Accounts (`DEC-002`):** Authorization never reads a client-side "current mode" flag. Every RLS policy and RPC checks `auth.uid()` against explicit relationship ownership (`teacher_id` vs. `student_id`) and DB-level `CHECK (teacher_id <> student_id)`.
