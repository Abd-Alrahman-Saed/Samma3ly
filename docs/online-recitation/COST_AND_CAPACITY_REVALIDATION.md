# Samma3ly — Online Recitation Platform
# Cost & Capacity Revalidation (Target Architecture)

- **Document ID:** CCR-001
- **Status:** `APPROVED & FROZEN` (Gate C Approved `2026-12-09` — Owner verbatim: *"approve Gate C"*)
- **Date:** 2026-12-09
- **Provider Limits Revalidated On:** 2026-12-09 (sources in `ARCHITECTURE_ASSESSMENT.md §3.1`)
- **Baseline Reference:** `COST_AND_CAPACITY_ANALYSIS.md` (`CCA-001`)
- **Governing Constraint:** **BC-001 (Zero-Budget Operation)** — `$0.00/month`, zero credit card, zero billable overages.

---

## 1. Revalidation Verdict

**ZERO-BUDGET FEASIBILITY CONFIRMED (`$0.00/month` Verified Against Final Gate C Architecture)**

Recalculating all resource dimensions against the concrete Gate C design (18 cloud tables + 11 Postgres RPCs + 6 Edge Functions + 150 MB client LRU cache + student local self-replay + dual `pg_cron`/GitHub Actions retention sweep + weekly encrypted `pg_dump`) **improves egress efficiency** over the conservative BRD baseline while keeping database, Edge Function, Realtime, Auth, and FCM consumption at **< 5% of free-tier limits** in the Pilot (15 students) and **< 50%** at 50 active students.

---

## 2. Final Architecture Parameter Adjustments vs. `CCA-001`

| Dimension | `CCA-001` BRD Estimate | Gate C Concrete Architecture Value | Impact on Capacity |
| :--- | :--- | :--- | :--- |
| **Audio Format & Bitrate** | AAC-LC mono `.m4a` @ `48 kbps` target (`32 kbps` sensitivity) | Identical: `48 kbps` target (`44.1 kHz` mono) → `~1.50 MB / 4 min` (`~1.00 MB / 4 min` if `32 kbps` passes `AC-015`). Max 15 min = `5.62 MB` (`<= 10 MB` cap). | Unchanged (`1.50 MB` avg). |
| **Effective Audio Residency** | 16 days (~2d review wait + 14d post-eval) | Identical (`audio_expires_at = published_at + 14d`, swept daily at `03:00` & `03:30 UTC`, max lag ≤ 24h → `16.5 days` worst-case avg). | Negligible (+0.3 MB/student; conservatively modeled at `16.5d`). |
| **Remote Audio Downloads (`K_dl`)** | `2.0×` uncached / `1.25×` cached | **Gate C Concrete Value: `1.10×` realistic cached** (Student replays local `.m4a` from `AudioCacheEntries` = `0×` cloud download; Teacher downloads once into 150 MB LRU cache = `1.0×`; `+0.10×` margin for multi-device or cache eviction). We still report **`2.0×` worst-case uncached** alongside **`1.10×` cached**. | **12% better** egress headroom than `CCA-001`'s `1.25×` estimate. |
| **Edge Function Invocations / Recitation** | `6` / recitation + `60` crons/mo | Exact Gate C count: `initiate-upload` (1) + `finalize-submission` (1) + `dispatch-push` (2: on submit & publish) + `get-audio-url` (1.1 avg) + `0.2` misc (edit/withdraw/assignment push) = **`5.3` avg (`~6` conservative)** + `60` daily `retention-sweep` calls/mo (`pg_cron` + GH Actions fallback). | Matches `CCA-001` (~1,140/mo in pilot = **0.23%** of 500K cap). |
| **Static DB Seed Overhead** | `0.5 MB` | Exact Gate C seed: `surahs` (114 rows) + `mushaf_pages` (~720 segment rows) + `juz_quarters` (~340 segment rows) + indexes ≈ **`0.65 MB`** total. | Negligible (0.13% of 500 MB DB cap). |
| **Per-Recitation DB Footprint** | `8 KB` / submission lifecycle | Exact Gate C tables (`upload_intents` pruned after 7d, `recitation_submissions`, `segments`, `evaluations`, `~4 timestamp_notes`, `~4 notifications`, B-tree indexes) ≈ **`8.5 KB`** / lifecycle. | Negligible (+6%; still 3.8% of 500 MB in pilot over 1 full year). |
| **Realtime Connections & Messages** | ~3–5 peak conns / ~2K msgs in pilot | Subscribed ONLY while app is foregrounded (`notifications` INSERT filtered by `recipient_id=eq.<uid>`). 1 connection/active foreground user; ~4 messages/submission lifecycle. | Pilot: ~3–5 peak conns (**2.5%** of 200), ~720–1,500 msgs/mo (**<0.1%** of 2M). |
| **GitHub Actions Ops Usage** | Mentioned qualitatively | Daily keep-alive/retention fallback (`30 runs × ~20s = 10 min/mo`) + weekly `pg_dump` (`4 runs × ~45s = 3 min/mo`) + CI builds ≈ **`< 60 min/mo`** (`$0` on public repo; **3%** of 2,000 min/mo if private). Encrypted weekly dumps (~2–20 MB × 4 retained = `< 80 MB` vs. 500 MB free artifact storage). | Strictly `$0/month`. |

---

## 3. Recalculated Scale Projections (Gate C Final Architecture)

Assumptions: 12 recordings/student/month, 4-minute average duration, `48 kbps` target (`1.50 MB/rec`), `16.5 days` effective residency (`9.90 MB/student` steady-state storage), `2.0 MB/student/mo` API/JSON egress, `8.5 KB/rec` DB growth + `0.65 MB` static seed.

| Active Students | Teachers (~1:15) | Rec / mo | Steady-State Audio Storage (% of 1 GB) | Cached Egress `1.10×` (% of 5 GB) | Worst-Case Uncached Egress `2.0×` (% of 5 GB) | 1-Year Postgres DB (% of 500 MB) | Edge Functions / mo (% of 500K) | Peak Realtime Conns (% of 200) | Operational Status (`$0/mo`) |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :--- |
| **15 (Pilot)** | 1 | 180 | **148.5 MB** (14.9%) | **327 MB** (6.5%) | **570 MB** (11.4%) | **19.0 MB** (3.8%) | **1,140** (0.2%) | ~3–5 (2.5%) | **HIGH-MARGIN PASS** (**6.7×** storage headroom) |
| **50** | 4 | 600 | **495.0 MB** (49.5%) | **1.09 GB** (21.8%) | **1.90 GB** (38.0%) | **61.9 MB** (12.4%) | **3,660** (0.7%) | ~8–12 (6.0%) | **PASS** (**2.0×** storage headroom) |
| **75** *(Warning)* | 5 | 900 | **742.5 MB** (**74.3%**) | **1.64 GB** (32.7%) | **2.85 GB** (57.0%) | **92.5 MB** (18.5%) | **5,460** (1.1%) | ~12–16 (8.0%) | **75% OPERATOR ALERT ZONE** |
| **90** *(Breaker)* | 6 | 1,080 | **891.0 MB** (**89.1%**) | **1.96 GB** (39.2%) | **3.42 GB** (68.4%) | **110.8 MB** (22.2%) | **6,540** (1.3%) | ~15–20 (10%) | **90% CIRCUIT BREAKER AT 91 STUDENTS** |
| **100** | 7 | 1,200 | **990.0 MB** (**99.0%**) | **2.18 GB** (43.6%) | **3.80 GB** (76.0%) | **123.1 MB** (24.6%) | **7,260** (1.5%) | ~16–22 (11%) | **BLOCKED AT 90% BREAKER** (safe `$0` pause on new uploads) |
| **200** | 14 | 2,400 | **1.98 GB** (**198%**) | **4.36 GB** (87.2%) | **7.60 GB** (**152%**) | **245.5 MB** (49.1%) | **14,460** (2.9%) | ~30–40 (20%) | **EXCEEDS FREE STORAGE** → Upgrade to Supabase Pro (`$25/mo`) |
| **500** | 34 | 6,000 | **4.95 GB** (**495%**) | **10.90 GB** (**218%**) | **19.00 GB** (**380%**) | **612.7 MB** (**123%**) | **36,060** (7.2%) | ~60–80 (40%) | **FITS INSIDE SUPABASE PRO `$25/mo` BASE** (100 GB stg / 250 GB egr / 8 GB DB) |

> **32 kbps Sensitivity (If `32 kbps` Passes Real-Device Tajweed Listening Gate `AC-015`):**
> Steady-state storage drops to **`6.60 MB/student`** (`1.00 MB/rec × 16.5d`). That expands `$0/month` Supabase Free capacity to:
> - **Pilot (15):** **99 MB** (9.9% of 1 GB — **10× headroom**)
> - **75% Warning:** **~113 active students**
> - **90% Circuit Breaker:** **~136 active students**
> - **Cached Egress (`1.10×`) Ceiling (5 GB):** **~328 active students**

---

## 4. Safe Operational Limits, Thresholds & Exhaustion Behavior

| Metric | Free Hard Cap | Warning Threshold | Hard App Limit / Circuit Breaker | Controlled Behavior When Triggered |
| :--- | :---: | :---: | :---: | :--- |
| **Aggregate Audio Storage** | `1,000 MB` | **`75%` (`750 MB`)** | **`90%` (`900 MB`)** | `75%`: Daily `storage_quota_warning` notification to operator + highlighted banner in `rpc_get_operator_health`.<br>`90%`: `initiate-upload` & `finalize-submission` return HTTP `503 STORAGE_CIRCUIT_BREAKER` with clear Arabic notice. Students keep recording offline drafts; teachers keep evaluating, playing cached/existing audio, and using 100% of offline mode (`FR-063`). |
| **Per-Student Daily Uploads** | N/A | N/A | **`3 / rolling 24h`** | HTTP `429 QUOTA_DAILY` with localized Arabic retry guidance (`FR-062`). |
| **Per-Student Monthly Uploads** | N/A | N/A | **`25 / rolling 30d`** | HTTP `429 QUOTA_MONTHLY`. |
| **Per-Student Pending Uploads** | N/A | N/A | **Unlimited *(cap removed in `0026_remove_pending_submissions_limit.sql`)*** | No `QUOTA_PENDING` restriction; bounded by daily/30-day quotas and global storage circuit breaker. |
| **Single Audio File** | `50 MB` (Supabase) | Warning at `14:00` | **`10 MB` / `15 min` (`900s`)** | Client pre-flight + bucket limit + Edge Function hard reject (`422`). |
| **Uncached Monthly Egress** | `5,000 MB` | **`75%` (`3.75 GB`)** *(monitored in Supabase Dashboard)* | Client 150 MB LRU cache + self-replay local-first (`0` egress) | Operator checks Supabase Usage dashboard monthly; if approaching 80%, tighten `evaluated_retention_days` (e.g., 14d → 7d) or evaluate expansion trigger. |
| **PostgreSQL DB Size** | `500 MB` | **`70%` (`350 MB`)** | Weekly `cron.job_run_details` (>7d) + `upload_intents` (>7d) + read `notifications` (>180d) pruning | Keeps DB overhead flat; DB will not hit 50% until >200 active students sustained for >12 months. |

---

## 5. Technical Capacity vs. Service Availability Disclaimer

- **Technical Capacity (`90–136` active students on Free Tier)** is **NOT** a commercial uptime SLA:
  - Supabase Free runs on shared compute (`~500 MB–1 GB RAM`) with **no SLA**, **no automated Point-in-Time Recovery**, and a **7-day inactivity auto-pause policy**.
  - **Architectural Mitigations in Place:**
    1. Daily external GitHub Actions cron (`retention-sweep`) prevents 7-day inactivity pauses (`RISK-002`).
    2. Weekly encrypted `pg_dump` via GitHub Actions mitigates missing native backups (`RISK-003`; RPO ≤ 7 days).
    3. Offline-first Flutter app (`BC-004`) ensures teachers continue offline circles and students continue recording local drafts during any transient Supabase outage or pause.

---

## 6. Cost-Related Release Blockers & Expansion Triggers

### 6.1 Cost Release Blockers (Must Pass Before Production Launch)
1. Verified Supabase project is on **Free Plan** with **zero payment method attached** (`BC-001`, `AC-032`).
2. Verified Firebase project is on **Spark Plan** (FCM only; Storage & Cloud Functions disabled) with **zero payment method attached**.
3. Verified `90%` global upload circuit breaker and per-student quotas (`4/d`, `125/30d`, `5 pending`, `10 MB`) pass automated negative tests (`AC-032`).
4. Verified `retention-sweep` runs cleanly on both `pg_cron` and GitHub Actions without `cron.job_run_details` bloat (`AC-031`).
5. Verified real-device `AC-015` audio file size is `<= 1.6 MB / 4 min` (`NFR-022`).

### 6.2 Future Expansion Triggers (Require Explicit Owner Billing Approval — `RULE-024`)
Trigger a formal owner billing review ONLY when any of the following occurs:
1. Sustained storage usage exceeds **75% (750 MB)** (~75–113 active students) even after optional retention tuning (e.g. `14d → 7d` post-evaluation).
2. Monthly uncached egress approaches **80% (4 GB)**.
3. Commercial/institutional requirements demand a contractual SLA, zero inactivity pause risk, or daily PITR backups.
- **Recommended First Paid Step (When Approved):** **Supabase Pro (`$25/month`)** — unlocks 100 GB storage, 250 GB egress, 8 GB DB, daily backups, and no inactivity pause in a single step, scaling cleanly past **500 active students** without re-architecting for Cloudflare R2.
