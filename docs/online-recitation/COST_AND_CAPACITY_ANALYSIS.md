# Samma3ly — Online Recitation Cost & Capacity Analysis

- **Document ID:** CCA-001
- **Status:** `APPROVED & FROZEN` (`BRD v1.0.0-approved` — `2026-12-09`)
- **Date:** 2026-12-09
- **Provider Limits Verified On:** 2026-12-09 (sources documented in `FEASIBILITY_ASSESSMENT.md`)
- **Governing Constraint:** **BC-001 (Zero-Budget Operation)** — `$0/month` recurring cost, no credit card activation, no automatic billable overages.

---

## 1. Purpose & Modeling Scope

This document provides a transparent, formula-driven capacity and cost model for the candidate zero-budget stack (**Supabase Free + Google OAuth + Firebase Cloud Messaging on Spark Free + GitHub Releases**).

Because approved business decisions (`DEC-006` and `DEC-010`) refined the initial planning assumptions, **two explicit models** are analyzed side by side across **15 (Pilot), 50, 100, 200, and 500 active students**:

1. **Model A — Initial Planning Baseline:** `32 kbps` AAC/M4A mono, 4 min average duration, 12 recordings/student/month, **30-day rolling cloud retention**, **2.0× remote downloads** per recording (no client caching assumed).
2. **Model B — Approved Operating Target (`DEC-006` + `DEC-010`):** `48 kbps` AAC-LC mono `.m4a` target (gated by real-device 32 vs. 48 kbps Tajweed listening test), 4 min average duration, 12 recordings/student/month, **hybrid retention** (14 days post-evaluation + ~2 days average teacher review wait = **16 days effective cloud residency**), evaluated under both **2.0× remote downloads** (conservative uncached) and **1.25× remote downloads** (realistic with approved bounded local playback cache, where the submitting student replays their own local file/cache and the teacher downloads once and caches locally).

---

## 2. Verified Free-Tier Resource Envelope (Hard Caps)

| Resource | Provider | Verified Free Allowance | Overage / Limit Behavior |
| :--- | :--- | :--- | :--- |
| PostgreSQL Database Storage | Supabase Free | **500 MB** | Hard-capped (grace warning → read-only/restriction; **$0** overage) |
| Private File Storage | Supabase Free | **1 GB** (1,000 MB; 50 MB max/file) | Hard-capped (app enforces **90% = 900 MB** circuit breaker per `DEC-010`) |
| Monthly Data Egress | Supabase Free | **5 GB** uncached + **5 GB** cached | Hard-capped (audio via private signed URLs counts as **uncached egress**) |
| Auth Monthly Active Users | Supabase Free | **50,000 MAU** | Hard-capped |
| Realtime | Supabase Free | **200** peak concurrent connections, **2,000,000** msgs/mo | Throttled/capped at limit |
| Edge Functions | Supabase Free | **500,000** invocations/mo | Capped at limit |
| Push Notifications | Firebase Spark (FCM) | **Unlimited** (`$0`, no credit card) | Free on Spark plan |
| APK Distribution | GitHub Releases | **Unlimited** public releases (2 GB/file) | Free |
| Inactivity Policy | Supabase Free | Auto-pause after **7 days** of zero DB activity | No data loss; manual unpause (mitigated by daily scheduled retention job) |
| Native Automated Backups | Supabase Free | **None** (Pro plan only) | Requires scheduled external logical backup (e.g., GitHub Actions `pg_dump`) |

> **Important Egress Note:** Private storage downloads via short-lived signed URLs generally bypass CDN cache and draw from the **5 GB uncached egress** bucket. This analysis conservatively budgets all remote audio downloads against the **5 GB uncached egress** quota.

---

## 3. Calculation Formulas

All storage and egress tables use decimal megabytes (`1 MB = 1,000,000 bytes`, `1 GB = 1,000 MB`) with binary MiB noted for reference.

1. **Audio File Size per Recording (`S_rec`):**
   $$S_{\text{raw, MB}} = \frac{B_{\text{kbps}} \times 1000 \times D_{\text{sec}}}{8 \times 1{,}000{,}000}, \qquad S_{\text{rec, MB}} = S_{\text{raw, MB}} \times (1 + \alpha)$$
   where $\alpha \approx 0.04$ accounts for `.m4a` (MP4 container) framing and `moov` seek metadata:
   - At `32 kbps`, `D = 240 s` (4 min): $S_{\text{raw}} = 0.96 \text{ MB}$ (`0.916 MiB`) → **$S_{\text{rec}} \approx 1.00 \text{ MB}$**.
   - At `48 kbps`, `D = 240 s` (4 min): $S_{\text{raw}} = 1.44 \text{ MB}$ (`1.373 MiB`) → **$S_{\text{rec}} \approx 1.50 \text{ MB}$**.
   - At `48 kbps`, `D = 900 s` (15-min max cap per `DEC-006`): **$S_{\text{max}} \approx 5.62 \text{ MB}$** (cleanly inside the `10 MB` server-enforced ceiling even if a device hardware encoder records at `64 kbps` → `7.49 MB`).

2. **Monthly Recordings (`R_mo`):**
   $$R_{\text{mo}} = N_{\text{students}} \times 12$$

3. **Steady-State Cloud Audio Storage (`Storage_MB`):**
   $$\text{Storage}_{\text{MB}} = R_{\text{mo}} \times \left(\frac{T_{\text{residency, days}}}{30}\right) \times S_{\text{rec, MB}}$$
   - Model A (`32 kbps`, $T = 30\text{ d}$): $12.0 \text{ MB/student}$.
   - Model B (`48 kbps`, $T = 16\text{ d}$ = ~2d review + 14d post-eval): $12 \times (16/30) \times 1.50 = 9.60 \text{ MB/student}$.
   - Sensitivity — Model B if `32 kbps` passes the real-device Tajweed listening test (`DEC-006`, $T = 16\text{ d}$): $12 \times (16/30) \times 1.00 = 6.40 \text{ MB/student}$.

4. **Monthly Total Egress (`Egress_MB`):**
   $$\text{Egress}_{\text{MB}} = (R_{\text{mo}} \times K_{\text{dl}} \times S_{\text{rec, MB}}) + (N_{\text{students}} \times E_{\text{api, MB}})$$
   where $K_{\text{dl}}$ is the average number of full remote downloads per recording (`2.0` conservative uncached; `1.25` realistic cached because the submitting student replays their own local file/cache and the teacher caches after 1 download) and $E_{\text{api, MB}} \approx 2.0 \text{ MB/student/mo}$ covers JSON API queries, assignments, evaluations, and Realtime payloads.

5. **Database Storage Growth (`DB_year_MB`):**
   $$\text{DB}_{\text{year, MB}} \approx 0.5\text{ MB (static Quran seed)} + (R_{\text{mo}} \times 12 \times 8\text{ KB / submission lifecycle})$$
   (`8 KB` conservatively covers 1 assignment + 1 submission + 1–2 Quran segments + 1 evaluation + ~5 timestamped notes + ~4 notification rows + B-tree indexes).

6. **Edge Function Invocations (`EF_mo`):**
   $$\text{EF}_{\text{mo}} \approx (R_{\text{mo}} \times 6) + 60\text{ (daily retention/reminder crons)}$$
   (`6` invocations per recitation lifecycle: upload validation/sign, submission push, evaluation push, signed URLs/edits/assignment push).

---

## 4. Scenario Analysis Across Scale Tiers

### 4.1 Model A — Initial Planning Baseline (`32 kbps`, 30-Day Retention, 2.0× Uncached Downloads)

| Active Students | Teachers (~1:15) | Rec / mo | Steady-State Audio Storage (% of 1 GB) | Monthly Total Egress (% of 5 GB) | 1-Year DB Size (% of 500 MB) | Edge Functions / mo (% of 500K) | Supabase Free Status |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | :--- |
| **15 (Pilot)** | 1 | 180 | **180 MB** (18.0%) | **390 MB** (7.8%) | **17.8 MB** (3.6%) | **1,140** (0.2%) | **PASS** (5.6× storage headroom) |
| **50** | 4 | 600 | **600 MB** (60.0%) | **1.30 GB** (26.0%) | **58.1 MB** (11.6%) | **3,660** (0.7%) | **PASS** (1.7× storage headroom) |
| **100** | 7 | 1,200 | **1.20 GB** (**120%**) | **2.60 GB** (52.0%) | **115.7 MB** (23.1%) | **7,260** (1.5%) | **EXCEEDS STORAGE** (threshold: 83 students) |
| **200** | 14 | 2,400 | **2.40 GB** (**240%**) | **5.20 GB** (**104%**) | **230.9 MB** (46.2%) | **14,460** (2.9%) | **EXCEEDS STORAGE & EGRESS** |
| **500** | 34 | 6,000 | **6.00 GB** (**600%**) | **13.00 GB** (**260%**) | **576.5 MB** (**115%**) | **36,060** (7.2%) | **EXCEEDS STORAGE, EGRESS & 1-YR DB** |

### 4.2 Model B — Approved Operating Target (`DEC-006` `48 kbps` + `DEC-010` 14-Day Post-Eval Retention ≈ 16d Avg Residency)

| Active Students | Rec / mo | Steady-State Audio Storage (% of 1 GB) | Egress @ 2.0× Uncached (% of 5 GB) | Egress @ 1.25× Cached (% of 5 GB) | 1-Year DB Size (% of 500 MB) | Edge Functions / mo (% of 500K) | Supabase Free Status (with `DEC-010` Guardrails) |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | :--- |
| **15 (Pilot)** | 180 | **144 MB** (14.4%) | **570 MB** (11.4%) | **368 MB** (7.4%) | **17.8 MB** (3.6%) | **1,140** (0.2%) | **PASS** (**6.9×** storage headroom) |
| **50** | 600 | **480 MB** (48.0%) | **1.90 GB** (38.0%) | **1.23 GB** (24.5%) | **58.1 MB** (11.6%) | **3,660** (0.7%) | **PASS** (**2.1×** storage headroom) |
| **100** | 1,200 | **960 MB** (**96.0%**) | **3.80 GB** (76.0%) | **2.45 GB** (49.0%) | **115.7 MB** (23.1%) | **7,260** (1.5%) | **AT CIRCUIT BREAKER** (90% hit at **93 students**) |
| **200** | 2,400 | **1.92 GB** (**192%**) | **7.60 GB** (**152%**) | **4.90 GB** (98.0%) | **230.9 MB** (46.2%) | **14,460** (2.9%) | **EXCEEDS STORAGE** (and uncached egress) |
| **500** | 6,000 | **4.80 GB** (**480%**) | **19.00 GB** (**380%**) | **12.25 GB** (**245%**) | **576.5 MB** (**115%**) | **36,060** (7.2%) | **REQUIRES PAID TIER** |

> **Sensitivity Note (If `32 kbps` Passes Tajweed Listening Test in `DEC-006`):** Under the same 14-day post-eval retention (`DEC-010`), per-student storage drops to **6.40 MB** and cached egress drops to **17.0 MB/mo**, expanding Supabase Free headroom to **~140 students** at the 90% circuit breaker (**~156 students** at 100% storage) and **~294 students** on cached egress!

### 4.3 Non-Storage Quota Check Across All Scenarios

| Quota | Free Cap | Pilot (15) | 100 Students | 500 Students | Bottleneck? |
| :--- | :--- | ---: | ---: | ---: | :--- |
| Auth MAU | 50,000 | 16 (0.03%) | 107 (0.21%) | 535 (1.07%) | **No** |
| Realtime Concurrent Connections | 200 peak | ~3–5 (2%) | ~10–15 (7%) | ~35–55 (25%) | **No** |
| Realtime Messages / mo | 2,000,000 | ~2,000 (0.1%) | ~15,000 (0.8%) | ~80,000 (4.0%) | **No** |
| Edge Function Invocations / mo | 500,000 | 1,140 (0.2%) | 7,260 (1.5%) | 36,060 (7.2%) | **No** |
| FCM Push Messages | Unlimited (`$0`) | ~720 | ~4,800 | ~24,000 | **No** |

---

## 5. Bottlenecks, Expansion Thresholds & Projected Post-Free Costs

### 5.1 Ordered Bottlenecks
1. **Bottleneck #1 — Private Audio Storage (1 GB):**
   - Model B (`48 kbps`, 16d avg residency): Operator warning (`75%` = 750 MB) at **~78 students**; Upload circuit breaker (`90%` = 900 MB) at **~93 students**; Hard platform limit (`1 GB`) at **~104 students**.
   - Model A (`32 kbps`, 30d flat): Hard platform limit at **~83 students**.
   - If `32 kbps` + 16d residency: Upload circuit breaker at **~140 students**; Hard platform limit at **~156 students**.
2. **Bottleneck #2 — Monthly Uncached Egress (5 GB):**
   - Model B (`48 kbps`): **~131 students** uncached (`2.0×`) or **~204 students** with client-side caching (`1.25×`).
3. **Bottleneck #3 — PostgreSQL Database Storage (500 MB):**
   - Becomes relevant only around **~430+ active students sustained for >12 months** (assuming `cron.job_run_details` and old notification rows are periodically pruned).

### 5.2 Conditions Under Which Billing Becomes Necessary
Under **BC-001**, **no billing may be activated without explicit owner approval**. Billing becomes necessary only when one of the following thresholds is crossed and further retention tightening (e.g., shortening post-evaluation retention from 14 days to 7 days) is no longer acceptable:
- Sustained active student count exceeds **~90–140 students** (1 GB storage ceiling), OR
- Monthly audio egress approaches **~4.5 GB** (>130–200 active students), OR
- Operational SLA requires **zero inactivity pauses** and **managed daily PITR backups**.

### 5.3 Indicative Post-Free Expansion Options (Requires Explicit Owner Approval)

| Scale | Option 1: Supabase Pro (`$25/mo` base) | Option 2: Supabase Free + Cloudflare R2 *(Requires card & R2 integration)* |
| :--- | :--- | :--- |
| **100–200 students** | **`$25/mo`** (includes 8 GB DB, 100 GB Storage, 250 GB Egress, daily backups, no inactivity pause — zero overages at 200 students) | **`$0/mo`** within R2 free tier (10 GB storage, `$0` egress), *but requires credit card on file & custom signed-URL proxy; still subject to Supabase Free 7-day pause & no DB backups* |
| **500 students** | **`$25/mo`** (4.8 GB storage / 19 GB egress / 577 MB DB all fit well inside Supabase Pro included quotas) | **`$0/mo`** on R2 storage/egress, *but 1-year DB size (~577 MB) exceeds Supabase Free 500 MB DB cap → still requires DB upgrade* |

> **Architect's Conclusion:** Up to ~90–140 active students, **Supabase Free (`$0/mo`)** is optimal. Beyond that threshold, upgrading directly to **Supabase Pro (`$25/mo`)** solves storage (100 GB), egress (250 GB), DB (8 GB), backups, and availability in a single step without maintaining a split R2 architecture — and cleanly supports **500+ active students** within the `$25/mo` base price.

---

## 6. Zero-Budget Operating Strategy & Quota Enforcement Policy (`DEC-010`)

To guarantee `$0/month` operation with zero uncontrolled growth or unexpected platform freezes:

1. **Configurable Server-Enforced Per-Student Quotas:**
   - Max **3** submissions per day.
   - Max **25** submissions per rolling 30 days.
   - Max **5** concurrent unevaluated (`submitted` / `in_review`) submissions.
   - Max **15 minutes** duration and **10 MB** file size per upload (`DEC-006`).
2. **Automated Hybrid Cloud Audio Retention (Independent of App Opens):**
   - Scheduled daily server job (`pg_cron` + Edge Function, with GitHub Actions backup trigger) purges evaluated cloud audio **14 days after evaluation publication** while preserving textual scores, notes, and timestamps permanently.
   - Unevaluated audio is protected up to **60 days** (teacher alerts at day 7 & 14; both-party warning at day 45; purge at day 60).
   - Withdrawn submissions, cancelled links, and deleted accounts purge associated cloud audio **immediately**.
   - Orphaned storage objects (uploaded without finalized submission metadata within 24 hours) are purged daily.
3. **Global Storage Circuit Breaker:**
   - Track aggregate bucket usage continuously.
   - At **75% (750 MB):** send operator alert / warning banner.
   - At **90% (900 MB):** gracefully pause new audio uploads with a clear Arabic status message while keeping all reads, evaluations, notifications, and offline teacher workflows 100% operational.
4. **Client-Side Egress Minimization:**
   - Submitting student replays their own local recording/cache without re-downloading from cloud.
   - Teacher caches played `.m4a` files in bounded local app cache (LRU eviction, e.g., 150 MB cap) so repeated seeks and replays consume **0 additional cloud egress**.
5. **Free-Tier Maintenance Hygiene:**
   - Daily retention job naturally prevents the 7-day Supabase inactivity pause; the job must prune `cron.job_run_details` older than 7 days to keep DB overhead near zero.
   - Periodic automated logical DB export (e.g., weekly encrypted GitHub Actions backup or manual admin export) mitigates the absence of native Supabase Free daily backups.
