# Samma3ly — Online Recitation Platform
# Implementation Handoff (Cross-Session Entry Briefing)

- **Document ID:** IHND-001
- **Status:** `APPROVED & READY FOR IMPLEMENTATION` (Gate D Approved `2026-12-09` — Owner verbatim: *"approve Gate D"*)
- **Date:** 2026-12-09
- **Repository:** `https://github.com/Abd-Alrahman-Saed/Samma3ly`
- **Purpose:** Self-contained cross-session briefing enabling a brand-new coding agent to execute the approved Master Implementation Plan (`T-001`–`T-034`) cleanly from start to finish without relying on prior conversation history.

---

## 1. Frozen Baselines & Approval Status

| Baseline / Gate | Version / Identifier | Status | Approval Date & Evidence |
| :--- | :--- | :---: | :--- |
| **Gate A — Discovery & Decisions (`DEC-001`–`DEC-012`)** | `DR-001` | `APPROVED` | `2026-12-09` — Owner verbatim approval in `DECISION_REGISTER.md:9` |
| **Gate B — Business Requirements Document** | `BRD-001` (`v1.0.0-approved`) | `APPROVED & FROZEN` | `2026-12-09` — Owner verbatim: *"approve Gate B and authorize freezing BRD"* |
| **Gate C — Target Architecture & Technical Spec** | `TA-001`, `TS-001`, `DD-001`, `STM-001`, `DMS-001`, `CCR-001`, `ADR-001`–`ADR-012` (+ `v1.0.1` review errata) | `APPROVED & FROZEN` | `2026-12-09` — Owner verbatim: *"approve Gate C"* |
| **Gate D — Master Implementation Plan & Ops Package** | `MIP-001` (`v1.0.0-approved`), `TDG-001`, `TST-001`, `ITM-001`, `MSG-001`, `DOG-001`, `IET-001`, `PCR-001` | **`APPROVED & FROZEN`** | `2026-12-09` — Owner verbatim: *"approve Gate D"* |
| **Gate E — Final Implementation Acceptance** | Hosted Prod + Two-Device `E2E-01`–`E2E-14` + Signed APK | `NOT_STARTED` | *Future implementation assignment after `T-034`.* |

---

## 2. Authoritative Documentation Paths (`docs/online-recitation/`)

Every type of information has a single authoritative home:

### Frozen Business Requirements (Gate A / Gate B)
1. `docs/online-recitation/BUSINESS_REQUIREMENTS_DOCUMENT.md` (`BRD-001`, `v1.0.0-approved`)
2. `docs/online-recitation/DECISION_REGISTER.md` (`DR-001`, `DEC-001`–`DEC-012`)
3. `docs/online-recitation/REQUIREMENTS_TRACEABILITY_MATRIX.md` (`RTM-001`)
4. `docs/online-recitation/CURRENT_STATE_ASSESSMENT.md` (`CSA-001`)
5. `docs/online-recitation/FEASIBILITY_ASSESSMENT.md` (`FA-001`)
6. `docs/online-recitation/COST_AND_CAPACITY_ANALYSIS.md` (`CCA-001`)
7. `docs/online-recitation/BRD_HANDOFF.md` (`HND-001`)

### Frozen Architecture & Technical Specification (Gate C + `v1.0.1` Review Errata)
8. `docs/online-recitation/BRD_READINESS_REVIEW.md` (`BRR-001`)
9. `docs/online-recitation/ARCHITECTURE_ASSESSMENT.md` (`AA-001`)
10. `docs/online-recitation/ARCHITECTURE_DECISION_RECORDS.md` (`ADR-001`–`ADR-012`)
11. `docs/online-recitation/TARGET_ARCHITECTURE.md` (`TA-001`)
12. `docs/online-recitation/TECHNICAL_SPECIFICATION.md` (`TS-001`)
13. `docs/online-recitation/DATABASE_DESIGN.md` (`DD-001`)
14. `docs/online-recitation/DATA_MIGRATION_STRATEGY.md` (`DMS-001`)
15. `docs/online-recitation/SECURITY_AND_THREAT_MODEL.md` (`STM-001`)
16. `docs/online-recitation/COST_AND_CAPACITY_REVALIDATION.md` (`CCR-001`)

### Master Implementation Plan, Testing, Ops & Tracking (Gate D)
17. `docs/online-recitation/MASTER_IMPLEMENTATION_PLAN.md` (`MIP-001`, Tasks `T-001`–`T-034`)
18. `docs/online-recitation/TASK_DEPENDENCY_GRAPH.md` (`TDG-001`, Critical Path & Checkpoints)
19. `docs/online-recitation/TEST_STRATEGY.md` (`TST-001`, `TS-001`–`TS-034` + `E2E-01`–`E2E-14`)
20. `docs/online-recitation/IMPLEMENTATION_TRACEABILITY_MATRIX.md` (`ITM-001`, 100% coverage)
21. `docs/online-recitation/MANUAL_SETUP_GUIDE.md` (`MSG-001`, `MAN-001`–`MAN-013`)
22. `docs/online-recitation/DEPLOYMENT_AND_OPERATIONS_GUIDE.md` (`DOG-001`)
23. `docs/online-recitation/IMPLEMENTATION_EXECUTION_TRACKER.md` (`IET-001`, **live status board**)
24. `docs/online-recitation/PLAN_COMPLETENESS_REVIEW.md` (`PCR-001`, independent separate-agent review `18/18` resolved)
25. `docs/online-recitation/IMPLEMENTATION_HANDOFF.md` (`IHND-001`, this document)

### Pre-Existing Repository Authorities (Still Binding)
- `docs/DESIGN_SPEC.md` — Sole authoritative visual design specification (Arabic `ar_SA` RTL, light mode only, `Cairo` + `Reem Kufi`, custom SVG stroke icons, `#FAF8F3` / `#1B5E4A` / `#FFFFFF` / `#EEE8DA`, `elevation: 0`, `min-height: 44px`).
- `.github/workflows/ci.yml` — Scoped `build_runner` invocation rule (ALL generated directories in ONE command), `flutter analyze`, `flutter test`, `flutter build apk --debug`.

---

## 3. Current Repository Baseline

- **Application Code Base (`main`):** `7cc6c68` (`إصلاح فشل إنشاء/استعادة النسخة الاحتياطية`) — zero application source code modified during Prompt 01 or Prompt 02.
- **Documentation Branch:** `docs-online-recitation-brd` (local, unpushed).
- **Pre-Existing Unstaged Files (DO NOT MODIFY OR STAGE):** 7 desktop generated plugin registrant files (`linux/flutter/*`, `macos/Flutter/GeneratedPluginRegistrant.swift`, `windows/flutter/*`).
- **Toolchain & Pins:** Flutter `3.44.6`, Dart `3.12.2`, **`drift: 2.34.0` + `drift_dev: 2.34.0` exact pins**, `flutter_riverpod: ^2.5.1`, `go_router: ^14.2.0`, `freezed: ^3.2.5`, Android `applicationId = "com.samma3ly.app"` (`1.0.0+2`).
- **Build & Test Baseline:** `flutter analyze` PASS (exit 0, 2 pre-existing `info` notices); `flutter test` 189 PASS / 8 pre-existing golden pixel-diff FAIL (`test/widgets/shared_widgets_golden_test.dart`, first task `T-001`).

---

## 4. Mandatory Coding-Agent Execution Instructions

1. **Gate Check First:** Verify in `IMPLEMENTATION_EXECUTION_TRACKER.md §1` that **Gate D** is `APPROVED` (with verbatim owner approval recorded) before editing any application code.
2. **Required Agent Skills:**
   - Use **`eng-implement-task`** for executing individual tasks (`T-001`–`T-034`).
   - Use **`eng-code-review-task`** at every phase checkpoint (`CP-0`–`CP-6` + `Gate E`).
   - Use **`eng-groom-task`** only if a single task needs sub-splitting inside its approved scope.
3. **Session Startup Sequence:**
   - Read `IMPLEMENTATION_EXECUTION_TRACKER.md` to pick the next eligible `PENDING` task whose `Dependencies` are all `DONE` and whose `Manual Prereqs` (`MAN-*`) are all `COMPLETED`.
   - Read that task's exact specification in `MASTER_IMPLEMENTATION_PLAN.md` plus ONLY the referenced sections of `TS-001`, `DD-001`, `STM-001`, `DMS-001`, and `docs/DESIGN_SPEC.md`.
   - Mark the task `IN_PROGRESS` in `IMPLEMENTATION_EXECUTION_TRACKER.md`.
4. **Strict Non-Negotiable Constraints:**
   - **Zero-Budget (`BC-001`):** Never enable billing, credit cards, paid services, Cloudflare R2, or Firebase Blaze.
   - **Offline Preservation (`BC-002`, `BC-004`):** Never break offline teacher workflows or lose local SQLite data.
   - **Pure Domain (`NFR-023`):** Never import `supabase_flutter`, `google_sign_in`, `firebase_*`, `record`, or `just_audio` in `lib/domain/`.
   - **Drift Pin & Scoped Codegen (`NFR-024`):** Preserve `drift: 2.34.0` / `drift_dev: 2.34.0`; always run scoped `build_runner` with ALL `--build-filter` globs in one invocation.
   - **Secret Hygiene (`NFR-007`):** Never commit `.env.local`, `.env.prod`, `android/key.properties`, `*.jks`, `google-services.json`, or any backend secret. Stage files strictly by explicit path (`git add <file>`). Never push or open a PR without explicit owner authorization.
5. **Session Completion:**
   - Run ALL verification commands listed in the task specification.
   - Record objective `PASS`/`FAIL`/`BLOCKED` evidence + commit SHA in `IMPLEMENTATION_EXECUTION_TRACKER.md` and append a row to §5 Session Log.

---

## 5. Manual Setup Prerequisites & Known Blockers

| Blocker / Prerequisite | Needed Before | Owner Guide Ref |
| :--- | :---: | :--- |
| `MAN-001` (Docker Desktop, Supabase CLI, Deno) | `T-006` (Phase 1 backend) | `MANUAL_SETUP_GUIDE.md §3` |
| `MAN-011` (Owner approves Arabic privacy/guardian consent copy) | `T-015` / `T-021` | `MANUAL_SETUP_GUIDE.md §3` |
| `MAN-002` & `MAN-003` (≥2 real Android devices + `AC-015` 32 vs 48 kbps Tajweed sign-off) | `T-019` final sign-off | `MANUAL_SETUP_GUIDE.md §3` |
| `MAN-007` (Firebase Spark project & `google-services.json`) | `T-030` live push test / `T-032` | `MANUAL_SETUP_GUIDE.md §3` |
| `MAN-004`–`MAN-010` (Hosted Supabase Free, Google OAuth, FCM secret, Vault secrets, GH Secrets) | `T-032` (Hosted deployment) | `MANUAL_SETUP_GUIDE.md §3` |
| `MAN-012` & `MAN-013` (Untracked release keystore + Two-device hosted UAT `E2E-01`–`E2E-14` + GitHub Release) | `T-033`, `T-034` (**Gate E**) | `MANUAL_SETUP_GUIDE.md §3` |

---

## 6. Next Eligible Implementation Task

- **First Task (Immediately Eligible Now):** **`T-001` — Reconcile Pre-Existing Golden Test Baseline & CI Hygiene** (0.5 day, zero external/manual prerequisites, unlocks parallel Phase 0 tasks `T-002`, `T-003`, and `T-004`).
- **Parallel Tip:** While coding agents execute Phases 0–3 locally, the project owner can proactively complete `MAN-001`, `MAN-002`, and `MAN-011` (and optionally `MAN-004`–`MAN-007`) to eliminate any wait at Phase 4 and Phase 7.
