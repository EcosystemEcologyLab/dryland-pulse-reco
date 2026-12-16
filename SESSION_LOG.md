# SESSION_LOG

Newest entries first.

## 2026-12-16 20:25 UTC — P2: half-hourly QA/QC, data rules, per-site drivers — START

- **Goal:** P2 (`logs/prompts/2026-12-16_P2-qaqc-drivers.md`):
  - the HH QA table;
  - Rule 3 measured-day flags;
  - the Rule 6 exclusions and the Rule 12 end;
  - the US-Wkg sensor-identity test and conditional corrections;
  - soil-moisture and temperature driver choices;
  - daily driver files;
  - the report.

  No model fitting. STOP after P2.
- **Branch:** `main`. **HEAD:** `f6d4af0`.
- **Open items** (`next_steps.md`):
  - unknown-log items: Litvak soil, US-CMW SWC, US-LS2 ONEFlux, Rule 6 vs Rule 11;
  - the shuttle version pin.
- **Step 0, read-only repos:**
  - Fsoil_aridlands: HEAD `e7e9284`; porcelain the 3 untracked renv entries.
  - fluxnet-annual-2026: HEAD `b989555`; porcelain 96 untracked entries.

  Both are the same as at P1.

## 2026-12-16 20:11 UTC — P1 addendum: plan file — END

**What changed:**
- `docs/plan.md` is a byte-identical copy of `~/Downloads/fluxnet_pulse_sites_plan_20261215.md`.
  The addendum's path `~/Research/R/…` does not exist; see the start entry.
- CLAUDE.md:
  - **Scientific Rules 1–9** are the nine "PI decisions, 16 December 2026", plus the stated
    primary analysis: NT RECO, VUT with the US-Whs CUT fallback, `P_F` pulses.
  - The plan is marked as reference material; its "Next action" and "Execution order" are
    ignored.
  - One place where the plan body differs from the rules is noted: model code "not copied" vs
    Rule 13 "vendored". The rule wins.
- Unknown log:
  - resolved: the plan file;
  - answered: US-Whs (Rule 7), US-Vcm (Rule 9), US-Wkg 2025 (Rules 8 and 12);
  - one new question: Rule 6's Fsoil SWC corrections at US-Wkg vs Rule 11's no regime splits.
- The P1 report (`out/P1_retrieval/README.md`, new `.meta.json`) and `next_steps.md` are updated.
  No numbers changed.

**Commits:**
- `97cde7c`: start entry and prompt.
- `464e3e5`: plan.
- `b94c5c6`: rules, log, report, next_steps.
- This entry (it also removes `docs/.gitkeep`).

All pushed.

**Scripts run:** none (`R/helpers_meta.R` only, to rewrite the report's `.meta.json`).

**Checks:**
- `git ls-files data/` lists only `data/external/README.md`. **PASS.**
- Fsoil_aridlands and fluxnet-annual-2026 are unchanged from P1 step 0. **PASS.**
- No DuckDB path was added. **PASS.**
- Every output in `out/` has a `.meta.json`. **PASS.**

**Decisions for the PI:**
- open unknown-log items: Litvak soil, US-CMW SWC, US-LS2 ONEFlux, Rule 6 vs 11;
- the shuttle version pin.

STOPPED after P1; P2 not started.

## 2026-12-16 20:05 UTC — P1 addendum: plan file — START / PLAN CHANGE

- **Goal:** the PI addendum (`logs/prompts/2026-12-16_P1-plan-addendum.md`):
  - copy the plan to `docs/plan.md`;
  - take Scientific Rules 1–9 from its section "PI decisions, 16 December 2026";
  - ignore its "Next action" and "Execution order" sections;
  - stop after P1.
- **Branch:** `main`, HEAD `648dd4f`.
- **Open items** (from `next_steps.md`): plan and Rules 1–9; 6 unknown-log items; the
  shuttle-version pin.
- **Plan change:** the addendum names `~/Research/R/fluxnet_pulse_sites_plan_20261215.md`, which
  does not exist. A search of the mini finds the file only in `~/Downloads/`, as two
  byte-identical copies (sha1 `df96ec09…`): `fluxnet_pulse_sites_plan_20261215.md` and
  `fluxnet_pulse_sites_plan_20261215 1.md`. The PI confirmed the file name in conversation, so
  `~/Downloads/fluxnet_pulse_sites_plan_20261215.md` is copied (not moved). The Downloads copies
  are left in place.

## 2026-12-16 19:54 UTC — P1: repository setup and FLUXNET retrieval — END

**What changed and why.**
- **Repository set up** per P1, using the lab-principles templates (commit `e5d5095`):
  - CLAUDE.md, README.md, `.gitignore`;
  - SCIENCE_PRINCIPLES v2.0 and PIPELINES v1.0;
  - the folders, and the empty `logs/` files.
- **Rules in CLAUDE.md:**
  - The "Session record and push (mandatory)" section is copied from Fsoil, with the branch set
    to `main`.
  - Scientific Rules 10–15 are the six prompt rules.
  - **Rules 1–9 are reserved:** `~/Research/R/dryland-pulse-reco-plan.md` does not exist, so
    `docs/plan.md` is missing (logged in the unknown log).
  - Read-only rules R1–R2 and data rules D1–D3.
  - Template conflicts are listed in CLAUDE.md. The prompt wins: GitHub and Python packages,
    `out/` tracked, logs in `logs/`, prompts saved.
- **Kendall met-station file** copied to `data/external/met_station/` (identical to Fsoil's copy;
  sha256 `0cae9349…`, gitignored). Fsoil's `data/external/README.md` copied too, with a 3-line
  provenance note added.
- **renv:**
  - fluxnet 0.3.2.9000 @ `d824d13`, the pin in fluxnet-annual-2026's macOS lockfile;
  - its dependencies, and jsonlite;
  - 60 packages locked.
- **fluxnet-shuttle 0.3.7** (git tag) installed in the repo's own virtualenv `.venv-fluxnet-shuttle/`.
- **Config and manifest:**
  - `config/pipeline_config.R`: all paths inside the repo, resolutions `h d`.
  - `config/site_manifest.csv`: 13 rows from the annual snapshot `20260920T102211` @ `b989555`.
- **Retrieval:** `R/01_retrieve.R` downloaded and extracted all 13 sites, each on the first
  attempt.
- **Inventory and report:** `R/02_inventory.R` wrote the metadata tables;
  `out/P1_retrieval/README.md` is the report.

**Commits:**
- `4b9d0b1`: start entry and prompt.
- `69bf3f5`: docs.
- `fba7aa6`: code (renv, config, manifest, R/00, R/01).
- `91b415b`: R/02.
- `a5bdb5a`, `709427f`: R/02 fixes (DD timestamp column; a site with no soil entries).
- `9bbfdfd`: outputs.
- `565b93e`: unknown log.
- This entry and `next_steps.md`.

All pushed.

**Scripts run:**
- `R/00` logic, through `flux_install_shuttle()` into the repo virtualenv.
- `R/01_retrieve.R`, once, at `fba7aa6`.
- `R/02_inventory.R`, at `709427f` (two earlier runs stopped on the bugs fixed above).

**Results.**
- **All sites:** 13 of 13 retrieved, all HH (no HR), FLUXNET-1F v1.3_r1. Of 91 extracted files,
  6.3 GB; the ZIPs are 2.2 GB and kept.
- **Live listing:** the live `flux_listall()` matches the pinned manifest for all 13 sites.
- **Unexpected** (unknown log, uncorrected):
  - US-Whs has no NEE_VUT_* (RECO/GPP VUT present);
  - US-Vcm has no DT partitioning;
  - the six Litvak sites have no TS/SWC;
  - US-CMW has SWC at 0.65 m only;
  - US-LS2 was processed with ONEFlux 1.3.6-rc (the others 1.3.5-rc);
  - US-Wkg runs to 2025, past Rule 12's 2024 end;
  - no raw SWC_/TS_ columns at any site.

**Checks:**
- **1.** `git ls-files data/` lists only `data/external/README.md`. **PASS.**
- **2.** Fsoil_aridlands (HEAD `e7e9284`, 3 untracked renv entries) and fluxnet-annual-2026 (HEAD
  `b989555`, 96 untracked entries): `git status --porcelain` and HEAD are identical to step 0.
  **PASS.**
- **3.** No DuckDB was opened. "duckdb" appears in tracked files only as rule text, an
  ignore pattern and the config guard; there is no path to a DuckDB file, and no duckdb
  package is in the R library or the shuttle virtualenv. **PASS.**
- **4.** All 23 outputs in `out/` have a `.meta.json`. **PASS.**
- **Credentials:** the AmeriFlux e-mail appears in no tracked file, output or run log. The
  AmeriFlux user name equals the public GitHub login, which appears only in this log's repository
  path (`davidjpmoore/dryland-pulse-reco`), not from the environment.

**Choices made without the PI** (conservative; also in the report):
- **fluxnet pin:** the annual repo has no top-level renv.lock, so the fluxnet version was taken
  from its macOS profile lockfile. The codespace profile pins v0.3.1.
- **Shuttle environment:**
  - The shuttle has its own in-repo virtualenv, because `~/.Renviron` points `RETICULATE_PYTHON`
    at the shared `~/.virtualenvs/fluxnet` (shuttle 0.3.8). The config overrides it; no other
    virtualenv was used or changed.
  - `FLUXNET_SHUTTLE_VERSION` is pinned to `0.3.7.post0+dirty` as instructed. The tag build
    reports `0.3.7`, so every run warns.
- **Retrieval:**
  - Downloads use the pinned manifest's links, not the live listing.
  - ZIPs are kept.
  - The listall cache is inside the repo.
  - `FLUXNET_DATA_ROOT` is ignored.
- **Native resolution** comes from BIFVARINFO `PRODUCT_TIME_RESOLUTION` and the file names; the
  manifest has no resolution column.
- **Repository location:** the first two P1 attempts stopped at step 0, because the repo was
  under `davidjpmoore`. The PI transferred it to EcosystemEcologyLab.

**Parameters at a bound:** none (no models).

**Decisions left for the PI:**
- Add `docs/plan.md` and Rules 1–9.
- Answer the 6 unknown-log items.
- Keep the shuttle version pin or change it.

STOPPED after P1; P2 not started.

## 2026-12-16 — P1: repository setup and FLUXNET retrieval — START

- **Goal:** P1 (prompt `logs/prompts/2026-12-16_P1-setup-retrieval.md`): create the repository,
  record its rules (CLAUDE.md), set up renv with the fluxnet package, and download and extract HH
  and DD FLUXNET data for 13 sites. No analysis or model code. STOP after P1.
- **Branch:** `main`. **HEAD:** none (empty repository; this is the first commit).
- **Open items:** none (new repository; no `next_steps.md` yet).
- **Step 0 records (read-only repos):**
  - `Fsoil_aridlands`: HEAD `e7e928457890c190fe351f8a2b468c7d27c99031` (bug-fixes);
    `git status --porcelain`: `?? .Rprofile`, `?? renv/activate.R`, `?? renv/profiles/macos/renv/`.
  - `fluxnet-annual-2026`: HEAD `b9895555f20f69febe0ee30f7c7430bd39b4ce01` (main);
    `git status --porcelain`: 96 untracked entries (logs/*.log, Rplots.pdf, data/external/*,
    figures_duckdb_compare/, renv profiles), no modified tracked files.
- **Earlier attempts:** the first two runs stopped at step 0, because
  `EcosystemEcologyLab/dryland-pulse-reco` did not exist (it had been created as
  `davidjpmoore/dryland-pulse-reco`). The PI transferred it to EcosystemEcologyLab and said to
  continue; the clone then succeeded. The record is in `~/Research/R/dryland-pulse-reco-P1-failure.txt`
  (outside the repo, left in place).
- **Already known:** `~/Research/R/dryland-pulse-reco-plan.md` does not exist. It will be logged in
  `logs/unknown_log.csv`, and the nine PI decisions cannot be copied into CLAUDE.md.
