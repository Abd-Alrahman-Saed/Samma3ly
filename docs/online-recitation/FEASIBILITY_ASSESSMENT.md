# Samma3ly — Technical & Financial Feasibility Assessment

- **Document ID:** FA-001
- **Status:** `APPROVED & FROZEN` (`BRD v1.0.0-approved` — `2026-12-09`; Cross-Checked Against `DEC-001`..`DEC-012`)
- **Date:** 2026-12-09
- **Verification Date for Provider Limits:** 2026-12-09
- **Governing Constraint:** **BC-001 (Zero-Budget Operation)** — `$0/mo` recurring cost, no credit card / billing activation, no mandatory paid domain, no mandatory paid VPS, no automatic billable overages.

---

## 1. Feasibility Verdict

**CONDITIONALLY FEASIBLE (HIGH CONFIDENCE FOR PILOT & SMALL SCALE)**

Transforming Samma3ly into an asynchronous online Quran recitation and evaluation platform is **technically and financially feasible at `$0/month`** using the primary candidate stack (**Flutter + Drift/SQLite + Supabase Free + Google Sign-In OAuth + optional Firebase Cloud Messaging on Spark plan + GitHub Releases**), **provided that four non-negotiable operational constraints are designed into the requirements from day one:**

1. **Zero-Domain Authentication (`DEC-001` — Approved):** Rely on **Google Sign-In (OAuth)** rather than Supabase's built-in email service (which is capped at 2 emails/hour and restricted to project team members) or third-party SMTP relays (which require a paid custom domain for DMARC compliance).
2. **Strict Audio Storage & Retention Discipline (`DEC-006`, `DEC-010`):** Supabase Free provides **1 GB file storage** and **5 GB uncached egress/month**. Storage is the first ceiling (~83 active students under 32 kbps / 4-min / 12 rec/mo / 30-day retention, or ~41–55 students if Tajweed quality requires 48–64 kbps). Server-enforced quotas, duration/file-size caps, local playback caching, and automated retention cleanup are mandatory.
3. **Inactivity-Pause & No-Native-Backup Mitigation:** Supabase Free pauses after **7 days of complete database inactivity** and offers **no built-in daily DB backups**. Scheduled retention/keep-alive maintenance (`pg_cron` with log pruning, or GitHub Actions) and periodic logical backups must be planned.
4. **No Billing-Gated Services in MVP:** Services requiring a credit card or pay-as-you-go billing activation (Cloudflare R2, Firebase Cloud Storage, Firebase Cloud Functions) are **disqualified for MVP** under BC-001 and deferred to post-MVP expansion only with explicit owner billing approval.

---

## 2. Official Provider & Technology Verification Matrix (Verified `2026-12-09`)

| Provider / Component | Verified Free-Tier Allowances | Billing / Credit Card | Overage Behavior | Key Restrictions & Gotchas | Official Source URLs |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Supabase Free Plan** | • 2 active projects/org<br>• **500 MB** Postgres DB<br>• **1 GB** File Storage (50 MB max/file)<br>• **5 GB** uncached + **5 GB** cached egress/mo<br>• **50,000** Auth MAU<br>• **200** peak Realtime connections, **2M** msgs/mo<br>• **500,000** Edge Function invocations/mo<br>• `pg_cron` & `pg_net` supported | **None required** | **Hard-capped (no overage charges).** Grace warning followed by API/write restriction or project pause. | • **Auth built-in SMTP:** 2 emails/hr, team members only; template edits blocked without custom SMTP.<br>• **Inactivity:** Auto-pauses after 7 days of zero DB activity (no data loss; manual unpause).<br>• **Backups:** No native daily backups or PITR on Free tier. | `https://supabase.com/pricing`<br>`https://supabase.com/docs/guides/platform/manage-your-usage`<br>`https://supabase.com/docs/guides/auth/auth-smtp`<br>`https://supabase.com/docs/guides/auth/rate-limits`<br>`https://supabase.com/docs/guides/database/extensions/pg_cron` |
| **Google Sign-In (OAuth) via Google Cloud Console** | Unlimited standard OAuth sign-ins for external Android/Web clients | **None required** (skip billing prompt) | N/A (`$0`) | Requires Web OAuth Client (for Supabase) + Android OAuth Client (package `com.samma3ly.app` + release/debug SHA-1). Users must have a Google account. | `https://supabase.com/docs/guides/auth/social-login/auth-google` |
| **Firebase Cloud Messaging (FCM — Spark Plan)** | Unlimited push notifications across Android/iOS | **None required** (Spark plan) | N/A (`$0`) | FCM itself is `$0` on Spark. However, **Firebase Cloud Storage and Cloud Functions require Blaze (credit card)**. Supabase Edge Functions can send FCM messages via HTTP v1 API at `$0`. | `https://firebase.google.com/pricing`<br>`https://firebase.google.com/docs/cloud-messaging` |
| **Cloudflare R2** | 10 GB-month storage, `$0` egress, 1M Class A / 10M Class B ops | **Credit card REQUIRED** to enable R2 | **Pay-as-you-go billable overages** (no hard cap) | **Violates BC-001** for MVP due to mandatory payment method and non-capped overage billing. Strong post-MVP storage migration candidate if billing is approved. | `https://developers.cloudflare.com/r2/pricing/` |
| **Appwrite Cloud Free** | 2 projects (shared limits), **2 GB** storage (1 bucket/project), **5 GB** bandwidth/mo, **75K** MAU, 500K DB reads / 250K writes, 2 functions (750K execs), 250 Realtime conns / 2M msgs | **None required** | **Hard freeze** on limit (no overage billing) | 7-day inactivity pause; only 2 functions/project; 250K DB writes/mo; lacks PostgreSQL relational SQL + RLS expressiveness. | `https://appwrite.io/pricing` |
| **Custom SMTP Relays (Brevo / Resend Free)** | Brevo: 300 emails/day (branded). Resend: 100/day, 3,000/mo (up to 3 domains). | None required for free tier | Hard daily/monthly cap | **DMARC blocker:** Sending from `@gmail.com` fails DMARC (`p=reject`/`quarantine`) and lands in spam/rejects. Requires owning a **custom domain** (conflicts with BC-001). | `https://www.brevo.com/pricing/`<br>`https://resend.com/pricing` |
| **GitHub Releases (APK Distribution)** | Unlimited public release assets (2 GB max per file) | None required | N/A (`$0`) | Already used by Samma3ly (`README.md`). Users sideload signed `.apk` (`com.samma3ly.app`). Avoids Google Play `$25` registration fee. | `https://github.com/Abd-Alrahman-Saed/Samma3ly/releases` |
| **Flutter Audio Stack (`record` + `just_audio`)** | Open-source pub.dev packages; native Android MediaRecorder / ExoPlayer | `$0` | N/A | Must record AAC-LC inside **`.m4a`** container (`AudioEncoder.aacLc`, `numChannels: 1`), not raw `.aac`, for accurate seeking on Android. Low bitrates (`32 kbps`) must be validated on physical Android hardware for Tajweed clarity and encoder compatibility (`48–64 kbps` safer fallback). | `https://pub.dev/packages/record`<br>`https://pub.dev/packages/just_audio`<br>`https://pub.dev/packages/supabase_flutter`<br>`https://pub.dev/packages/firebase_messaging` |

---

## 3. High-Level Backend Alternatives Comparison

| Criterion | **Candidate A: Supabase Free + FCM (Spark)** *(Recommended)* | **Candidate B: Appwrite Cloud Free** | **Candidate C: Firebase-Only (Auth + Firestore + Storage + Functions)** | **Candidate D: Custom Backend (ASP.NET Core / Node + Postgres + Object Storage)** |
| :--- | :--- | :--- | :--- | :--- |
| **Zero-Budget (BC-001)** | **PASS** (`$0`, no card, hard-capped) | **PASS** (`$0`, no card, hard freeze) | **FAIL** (Cloud Storage & Functions require Blaze credit card) | **FAIL / FRAGILE** (Reliable 24/7 VPS + managed DB + storage require paid hosting or card-verified cloud trials) |
| **Security & Authorization** | **Excellent** — PostgreSQL RLS enforces teacher–student ownership & private signed-URL storage policies at DB layer | Good — document/bucket permissions, less expressive for relational multi-table checks | Good — Firestore Rules, but backend triggers require Blaze | Full control, but owner must build and maintain auth, JWTs, signed URLs, TLS, OS patching |
| **Flutter / Repo Compatibility** | High — `supabase_flutter` fits behind repository interfaces in `lib/domain/repositories/` | High — `appwrite` SDK available | High — official FlutterFire | Moderate — requires custom REST/WS client + auth token refresh logic |
| **Implementation & Maintenance Effort** | **Low–Moderate** — managed Postgres, Auth, Storage, Realtime, Edge Functions, `pg_cron` | Low–Moderate, but constrained to 2 functions/project | N/A (disqualified by BC-001) | **High** — full DevOps, CI/CD, server security, backups, and uptime burden for a solo student |
| **Scalability & Audio Limits** | 1 GB storage / 5 GB egress (~83 students @ 32 kbps / 30d; ~160–200 with shorter post-review retention + caching) | 2 GB storage / 5 GB bandwidth (~166 students storage, same 5 GB egress cap) | Pay-as-you-go | Scales with paid infrastructure |
| **Vendor Lock-In & Migration** | **Low–Moderate** — standard PostgreSQL schema/SQL/RLS + S3-compatible storage semantics; portable to self-hosted Supabase or custom API + R2 later | Moderate — Appwrite-specific TablesDB and permission model | High — proprietary Firestore NoSQL model | Lowest lock-in |
| **Availability & Ops Risks** | 7-day inactivity pause; no native free backups | 7-day inactivity pause; 250K DB write cap | High SLA on Blaze | Depends on hosting budget |

---

## 4. Deep-Dive on Specific Feasibility Risks

### 4.1 Authentication Without a Paid Domain (Resolved by `DEC-001`)
- Supabase's built-in email service cannot be used in production (2 emails/hr, team members only).
- Custom SMTP providers (Brevo, Resend) cannot deliver reliably without a custom domain (DKIM/DMARC).
- **Resolution:** `DEC-001` (Approved Option A) adopts **Google Sign-In (OAuth)** exclusively for MVP. This satisfies BC-001 completely (zero domain, zero credit card, zero SMTP maintenance) and aligns with Android-first users (BC-005).

### 4.2 Dual-Role Security Under `DEC-002` (Approved Option B)
- Because a single cloud account can act as both `teacher` and `student` via an in-app mode switcher, RLS policies **must** authorize every query and storage object by **explicit relationship and record ownership** (`teacher_id = auth.uid()` vs `student_id = auth.uid()`) plus database invariants preventing self-linking (`teacher_id <> student_id`), rather than relying on a single role claim or client-side mode state.

### 4.3 Audio Quality vs. Free-Tier Storage Trade-Off (`DEC-006`, `DEC-010`)
- Under the initial planning baseline (`32 kbps` mono AAC-LC, 4-minute average = `~1.0 MB`), 15 students × 12 recordings/mo = **180 MB/mo** (18% of Supabase's 1 GB storage limit) and **360 MB/mo** egress at 2 remote downloads (7.2% of 5 GB).
- Under owner-approved **`DEC-006`** (`48 kbps` target, gated by real-device 32 vs. 48 kbps Tajweed listening test; max 15 min / 10 MB) and **`DEC-010`** (hybrid retention: delete evaluated cloud audio 14 days post-publication; protect unevaluated audio up to 60 days; bounded local playback cache + per-student & 90% global upload circuit breaker):
  - Pilot (15 students, 48 kbps, ~16 days effective cloud residency) consumes only **~144 MB** steady-state storage (**14.4%** of 1 GB — **~6.9× headroom**) and **~270–540 MB/mo** egress (**5.4–10.8%** of 5 GB).
  - Even under flat 30-day residency at 48 kbps, the pilot consumes **~270 MB** (27% of 1 GB). See `COST_AND_CAPACITY_ANALYSIS.md` for full formulas and 15/50/100/200/500-student projections.
- **Technical Caveat:** Quran Tajweed evaluation requires crisp sibilants, *ghunnah*, *qalqalah*, and *makharij*. Some Android hardware encoders also perform poorly or reject `32 kbps` AAC-LC. Real-device Arabic Quran recitation listening tests at `32 kbps` vs `48 kbps` are a mandatory acceptance gate (`AC-015`).

### 4.4 Scheduled Retention, Teacher Assignments & FCM Push (`DEC-005`, `DEC-010`, `DEC-011`)
- **Scheduled Retention:** Requirement 5.11 prohibits relying exclusively on users opening the app to enforce audio retention. Supabase Free supports `pg_cron` + `pg_net` (to invoke a cleanup Edge Function that deletes expired storage objects via Storage API and updates DB metadata) **and** GitHub Actions scheduled workflows (free for public repos / 2,000 mins/mo private) can trigger the same secured endpoint as a fallback and prevent 7-day inactivity pauses. Caution: `pg_cron` logs to `cron.job_run_details`; the scheduled job must prune old run logs so they never bloat the 500 MB database limit.
- **Mushaf 604-Page / 240-Quarter Datasets (`DEC-005` A2) & Assignments (`DEC-005` B2):** Static Hafs Madinah Mushaf lookup tables add <100 KB to local SQLite and cloud Postgres (`$0`), and teacher-assigned recitation task rows are negligible in Postgres (<1 KB/row), keeping BC-001 fully intact while requiring programmatic cross-verification of page/quarter boundaries against two independent authoritative sources.
- **FCM Background Push (`DEC-011` Option A):** Firebase Cloud Messaging is verified `$0` on the Spark plan (no credit card / no Blaze upgrade) and invoked via FCM HTTP v1 from Supabase Edge Functions (within 500K free invocations/month). Core workflows never depend exclusively on FCM delivery.

---

## 5. Candidate Architectural Recommendations (Inputs for Technical Planning Phase)

> These are **feasibility-backed recommendations** for the subsequent technical planning phase, not finalized architecture decisions.

1. **Primary Candidate Backend:** Supabase Free (PostgreSQL + RLS + Supabase Auth with Google OAuth + Private Supabase Storage with short-lived signed URLs + Realtime + Edge Functions + `pg_cron`).
2. **Push Notifications (If Selected in `DEC-011`):** Firebase Cloud Messaging (Spark free tier) triggered from Supabase Edge Functions via FCM HTTP v1 API, strictly as an enhancement over persistent in-app notifications + Realtime.
3. **Clean Boundary Isolation:** Keep all cloud dependencies behind domain repository interfaces (`lib/domain/repositories/`) and a dedicated `lib/data/remote/` layer so existing offline repositories (`lib/data/repositories/`) and local SQLite DB remain 100% functional without network connectivity, and future migration (e.g., to Cloudflare R2 or a custom ASP.NET Core backend) remains feasible.
4. **Client-Side Audio Caching:** Cache downloaded recitation `.m4a` files locally in app cache storage with bounded eviction so repeated teacher replays and timestamp jumps consume **zero additional cloud egress**.
5. **Post-MVP Expansion Path:** When active usage approaches ~70% of Supabase Free storage (1 GB) or egress (5 GB), evaluate either (a) Supabase Pro (`$25/mo` — 8 GB DB, 100 GB storage, 250 GB egress, automated daily backups, no inactivity pause) or (b) decoupling audio blobs to Cloudflare R2 (requires owner approval to attach a payment method).
