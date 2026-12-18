# SESSION_LOG

Newest entries first.

## 2026-12-18 06:56 UTC — P7: pulse-hypothesis test — END

**What changed and why** (`logs/prompts/2026-12-17_P7-hypothesis.md`):
- **Pre-registration:** `out/P7_hypothesis/README.md` sections 1-2 were committed in `4bb0c66`,
  before any P7 code or result. They hold the criteria verbatim and 15 operational definitions.
  R/22 writes only below "## Results". The final README's sections 1-2 are byte-identical to
  `4bb0c66` (checked with `diff`).
- **Code:**
  - `R/21_p7_metrics.R`:
    - reruns the P5 P-NP fold loop to collect fold parameters, which P5 did not save;
    - computes B, mean and summed residuals by class, season and year, D and season-weighted D;
    - runs the P5 year bootstrap and computes the criteria.
  - `R/22_p7_reports.R`: figures, the README results section, and a check of the annual
    residuals against P5.
- **No new packages. No network requests.** Nothing was refitted except the item 3 rerun.

**Commits** (all pushed):
- `e2f5a40`: start entry.
- `4bb0c66`: criteria stub.
- `2551b9a`: R/21 code.
- `add597f`: R/21 mode-label fix and failure entry.
- `14eb9c8`: R/21 outputs.
- `85745ba`, `8a175fe`, `37a11f4`: R/22 code and fixes.
- `ad2e015`: R/22 outputs.
- This entry, with `next_steps.md`.

**Scripts run:**
- `R/21_p7_metrics.R`, twice:
  - the first run, at `2551b9a`, failed (see the FIX entry);
  - the second, at `add597f`, completed in about 1 min.
- `R/22_p7_reports.R`, four times. The committed outputs come from the run at `37a11f4`.
  - One run used figure fixes that were committed only afterwards. That run's outputs were
    replaced.
  - The README stub line changed by an intermediate run was restored from `4bb0c66` before the
    final run.

**Outputs** (`out/P7_hypothesis/`, each file with a `.meta.json`):
- tables: `criteria.csv`, `contrast_D.csv`, `bias_by_class.csv` (aggregates by year, season and
  class only, no daily values), `params_PNP.csv`, `params_check.csv`, `report_check.csv`;
- 4 figures and `README.md`.

**Checks:**
- **P5 P-NP rerun vs P5:** max difference 5.6e-17 for fold RMSEs (Mean and P-NP, every fold, 4
  sites), 4.4e-16 for held-out predictions, and 1.4e-17 for full-period n. PASS (tolerance 1e-6).
- **Annual residuals of the P5 models** (held-out and in-sample) vs P5
  `site_year_metrics.csv`: PASS (max difference about 6e-14 g C m-2).
- **Hand recomputation** of one cell (US-Wkg 2015 Summer pulse, P5 Mean): B = -0.21696 in both.
- **R1:** the read-only repos were not read or written this session (the vendored code is in this
  repo).
- **D1:** `git ls-files data/` lists only `data/external/README.md`.

**Results** (counted rows; results only):
- P1, P2 and P3: not met at any of the 4 sites.
- P4: met for 24 of 64 site × form × anchor-set rows, at all 4 sites.
- P5: met for 6 of 64 rows, at 3 sites.
- No row was "not testable".
- The P2 parameter part (pulse n/(1+n) > non-pulse in the full-period fit and every fold) holds
  at all 4 sites.

**Parameters at a bound:** none in the P5 P-NP full-period or fold fits.

**Decisions for the PI** (`logs/unknown_log.csv`, script key `R/21_p7_metrics.R`; README section 2):
- **Season weights:** season-weighted D renormalises the weights over the seasons kept each year.
- **"Median |D|":** read as |median D|.
- **P1 non-pulse bias:** uses the whole-year B_nonpulse.
- **P2 parameter part:** requires the full-period fit and every fold.
- **Not testable:** fewer than 3 test years with the value defined.
- **Not counted:** A3 forms at US-Wkg and US-Whs, and the daily-driver variant.
- **Day sets:** P4 and P5 use the P6 days; P1 to P3 use the P5 days.

## 2026-12-18 06:50 UTC — P7: R/21 first run failed — FIX (heading time corrected at the END entry; first written as 07:20)

- **What happened:** the first run of `R/21_p7_metrics.R` (at `2551b9a`) stopped in the P4/P5
  criteria step. The P6 prediction files label the pulse mode `P-NP`, but the script looked for
  `PNP`. The steps before it completed, so no outputs were written. The P5 P-NP rerun took 0.1 to
  0.2 minutes per site, and its parameter check passed at all four sites.
- **Change:** the mode label in R/21 is corrected. No method changes. R/21 is rerun.

## 2026-12-18 06:45 UTC — P7: pulse-hypothesis test — START

- **Goal:** test predictions P1–P5 of the pulse hypothesis with criteria fixed before any
  result is computed (`logs/prompts/2026-12-17_P7-hypothesis.md`). Unattended run. Inputs are the
  P5 Part A and P6 daily predictions, read only; the only refit allowed is collecting P5 P-NP fold
  parameters, if P5 did not save them.
- **Branch:** `main`. **HEAD:** `85cf68a` (`git pull`: already up to date).
- **Plan:**
  1. Commit the README stub holding the pre-registered criteria.
  2. Write `R/21_p7_metrics.R` and `R/22_p7_reports.R`, committing the code before each run.
  3. Commit and push after each script completes.
- **Open items from `next_steps.md`:**
  - P3–P6 are awaiting PI review: the P3 bridge items, the P4 items, the AI version and the P5
    choices.
  - P6: the ReESH files, anchor sets below WP, Rb at a bound at US-Wkg A2, ambiguous definitions,
    and Part B (skipped).

## 2026-12-18 05:39 UTC — P6 continued: land-model respiration formulations — END

**What changed and why** (`logs/prompts/2026-12-17_P6-lsm-forms.md`, resumed under
`logs/prompts/2026-12-17_P6-continued.md`):
- **Code:**
  - `R/p6_engine.R`: soil anchors; 16 land-model forms taken from
    `docs/respiration_equations_by_model.md`; box-constrained least squares (exact active-set
    solution); profile fits for the DALEC theta and the CBALANCE Q10.
  - `R/18_p6_scalars.R`: anchor sets A1, A2 and A3; half-hourly scalars averaged to daily; the
    daily-driver version at US-Wkg (A1).
  - `R/19_p6_fits.R`: every form in both modes (single and P-NP), every anchor set, with
    full-period fits and leave-one-year-out folds.
  - `R/20_p6_reports.R`: metrics, the P5 bootstrap, the P5 reproduction check, figures and the
    README.
- **Config:** `config/soil_anchors.csv` holds the Scott et al. (2000) Table 1, 3 and 6 values from
  the prompt. The PDF was not downloaded.
- **No new packages. No network request** (ReESH was not downloaded).
- **Outputs** (`out/P6_lsm/`, each file with a `.meta.json`):
  - tables: `anchors.csv`, `forms.csv`, `scalar_inputs_check.csv`, `params.csv`,
    `fold_rmse.csv`, `fit_problems.csv`, `metrics.csv`, `site_year_metrics.csv`,
    `p5_reproduction_check.csv`;
  - 5 figures and `README.md`.
- **Gitignored data:** daily and half-hourly values in `data/processed/p6/`.

**Commits** (all pushed):
- `e87aea2`: start entry.
- `bf080c1`: engine, R/18 and the anchors config.
- `372bd72`: R/18 outputs.
- `27713e2`, `0abf2b0`: R/19.
- `bb20f7a`: R/19 outputs.
- `7561662`, `4220f69`: R/20.
- `8b1aebf`: R/20 outputs.
- This entry.

**Scripts run:**
- **R/18** at `bf080c1` (11 s).
- **R/19**, two runs:
  - at `27713e2` (4 min). Its fold-count text used a non-vectorised `sub()`. The counts were
    correct, because every flagged row is at US-Wkg with 17 folds.
  - at `0abf2b0` after the fix (8.7 min of site time), with the same results. These are the
    committed outputs.
- **R/20**, two runs: at `7561662`, then at `4220f69` after two figure and order fixes. The second
  run's outputs are committed.
- `tracked_files_modified_at_run` is true in the R/18 and R/19 `.meta.json` files. Only
  `logs/unknown_log.csv` was modified, by the same scripts. No code file differed from the
  recorded commit.

**Checks:**
- **Half-hourly SWC against P2:** at every site, the day mean of the QC = 0 half-hourly SWC
  (including the US-Wkg Rule 11 correction) equals the P2 daily SWC to within 4e-16.
- **Fits:** the box-constrained solution equals `lm()` where no bound is active (US-Wkg LPJ, A1).
- **Fold RMSEs:** the values recomputed in R/20 equal the R/19 values to within 1e-12.
- **P5 reproduction:** P5 Mean, P-NP and threshold were recomputed on the P6 days.
  - At US-Wkg, US-SRG and US-SRM the pulse-share medians, CIs and VA equal P5 `site_summary.csv`
    to within 1.8e-15: **PASS**.
  - At US-Whs there is no comparison. P6 drops the 99 P5 days of 2016 that have the LHMet probe
    but no tower SWC.
- **R1:** both repositories unchanged.
  - `Fsoil_aridlands`: HEAD `e7e92845…`, porcelain sha256 `3e739b6f…`.
  - `fluxnet-annual-2026`: HEAD `b9895555…`, sha256 `f8f06e7a…`.
- **D1:** `git ls-files data/` lists only `data/external/README.md`.

**Results** (CV RMSE in umol m-2 s-1; anchor set A1 at US-Wkg and US-Whs, A3 at US-SRG and
US-SRM; half-hourly scalars). Lowest three per site:
- **US-Wkg:** DALEC P-NP 0.2902; P5 P-NP 0.2930; LPJmL4 P-NP 0.2960.
- **US-Whs:** P5 P-NP 0.1594; P5 threshold 0.1656; P5 Mean 0.1714.
- **US-SRG:** LPJ P-NP 0.3824; LPJmL4 P-NP 0.3901; JULES RothC P-NP 0.4029. P5 P-NP is 0.4079.
- **US-SRM:** LPJmL4 P-NP 0.3263; LPJ P-NP 0.3263. P5 P-NP is 0.3402.

The full metrics are in the README.

**Parameters at a bound:**
- **Full-period fits:** P-NP NonPulse Rb = 0 at US-Wkg A2 for CLM5, GISS Ent and ORCHIDEE
  (paper).
- **Folds:** the same three forms in 17 of 17 folds, and CLM4.5 in 1 of 17.
- Shapes were not refitted.

**Choices and changes from the prompt:**
- **ReESH:** not used (PI change). US-SRM is treated as US-SRG: A3 only, with no CLM5, CLM4.5 or
  CLASSIC there.
- **A3:** has no retention curve, so no matric-potential forms run under it.
- **Fitted days:** the P5 Part A days that also have a measured tower SWC day.
- **Half-hours:** SWC uses QC = 0 half-hours only. T comes from F_MDS at the same half-hours.
  DALEC uses every half-hour with TA_F.
- **Fitted shape parameters:**
  - the JSBACH CBALANCE Q10 is fitted, because the md file does not document it;
  - the DALEC theta is fitted, as in DALEC itself.

  The bounds are the vendored b4 range.
- **Part B (Rsoil):** skipped. The adapter has no reader and no accepted checksum for the chamber
  series.
- **Other readings:** listed in the README and logged.

**Decisions left for the PI:** see `next_steps.md` (P6 section) and `logs/unknown_log.csv`:
- ReESH files;
- the anchor sets with > 25% of days below WP (A1 at US-Wkg and US-Whs; A2 at US-Wkg and US-Whs);
- the bound cases;
- the readings of the ambiguous definitions;
- Part B.

## 2026-12-18 05:20 UTC — P6 continued: resume after the first P6 session stopped — START

**What happened:** the first P6 session (`logs/prompts/2026-12-17_P6-lsm-forms.md`) stopped
after its start entry and the copy of the equation compilation (commit `76a93d7`). No P6 code,
anchors or outputs were written. This session resumes P6 exactly as in that prompt, with one
change from the PI (`logs/prompts/2026-12-17_P6-continued.md`):

- **ReESH not used.** No ReESH download and no network request. US-SRM is treated like US-SRG:
  anchor set A3 only, no matric-potential forms (CLM5, CLM4.5, CLASSIC) there. Logged in
  `logs/unknown_log.csv`.

**Branch:** `main`. **HEAD:** `76a93d7`. `git pull`: already up to date.

**R1 at start (unchanged from the first P6 start entry):**
- `Fsoil_aridlands`: HEAD `e7e928457890c190fe351f8a2b468c7d27c99031`, 3 porcelain lines, sha256
  `3e739b6f…`.
- `fluxnet-annual-2026`: HEAD `b9895555f20f69febe0ee30f7c7430bd39b4ce01`, 90 lines, sha256
  `f8f06e7a…`.

**Open items from `next_steps.md`:** as in the first P6 start entry (P3, P4, P5 PI decisions).

## 2026-12-17 20:49 UTC — P6: land-model respiration formulations — START

**Goal** (`logs/prompts/2026-12-17_P6-lsm-forms.md`): implement published land-model
respiration formulations (`f(T) x f(W)` from `docs/respiration_equations_by_model.md`), fit
`Reco = a x GPP + Rb x S` on the P5 Part A fitted days at the four core sites, and compare them
with the P5 Mean, P-NP and threshold models on the same held-out years. Anchor sets A1 (Scott et
al. 2000 Table 3; ReESH fit at US-SRM), A2 (Table 6), A3 (observed percentiles). Optional Part B:
Rsoil at US-Wkg 2017–2020 if the frozen chamber series can be read through the adapter.

**Branch:** `main`. **HEAD:** `7bd21f5`. `git pull`: already up to date.

**Equation source:** found at `~/Downloads/respiration_equations_by_model.md` (only copy in the
three folders searched), sha256 `ce5f6c2789f8c13ef1dab427dc797444e176107e777c9d9da4d59876223e03e0`,
147,751 bytes, 1,660 lines; copied unchanged to `docs/respiration_equations_by_model.md`.

**R1 at start:**
- `Fsoil_aridlands`: HEAD `e7e928457890c190fe351f8a2b468c7d27c99031`, `git status --porcelain`
  3 lines, sha256 `3e739b6f…`.
- `fluxnet-annual-2026`: HEAD `b9895555f20f69febe0ee30f7c7430bd39b4ce01`, 90 lines, sha256
  `f8f06e7a…`.

**Open items from `next_steps.md`:** P3, P4 and P5 PI decisions (bridge choices; the P4
required check; parameters at a bound; zero-fitted-day site-years; Rule 4 ERA5; the P4 and P5
choices). P5 aridity index v3.1 accepted by the PI with this prompt.

## 2026-12-17 15:51 UTC — P5: out-of-sample residuals, bootstrap, pulsiness — END

**What changed and why** (`logs/prompts/2026-12-17_P5-oos-pulsiness.md`):
- **Code:**
  - `R/p5_engine.R`: Part B input (TA_F, a fixed at 0); held-out loops; fold check.
  - `R/15_p5_heldout.R <part>`: vendored run as in P4, then the held-out loops.
  - `R/16_p5_pulsiness.R`: pulsiness by site-year and site; CGIAR aridity index.
  - `R/17_p5_reports.R <part>`: site-year metrics, bootstrap, relationships, figures, README.

  The vendored code is unchanged (integrity test **PASS**, 6 of 6). The vendored CV loops return
  fold RMSEs only, so `R/p5_engine.R` reruns the same loops with the vendored run's own functions
  (`fit_reco`, `select_cutoff`, `reco_predict`, `rmse`, `coef`) and keeps the predictions.
- **Package added:** `terra` 1.9-67 (in `renv.lock`), to read the aridity rasters (prompt item 4).
- **Data (gitignored):**
  - daily held-out and in-sample predictions in `data/processed/p5/`;
  - aridity rasters, zips and readmes in `data/external/aridity/`.
- **Outputs:**
  - `out/P5_oos/`: `pulsiness_site_year.csv`, `pulsiness_site.csv`, `aridity_index.csv`;
  - `out/P5_oos/partA/` and `partB/`: `fold_check.csv`, `site_year_metrics.csv`,
    `site_summary.csv`, `relationships.csv`, `params_full_period.csv`, `fit_problems.csv`,
    6 figures, `README.md`.

  Every file has a `.meta.json`.

**Commits:**
- `b67fce1`: start.
- `7ed0f49`, `69e004f`, `abeb72e`: code.
- `cc5dba9`: pulsiness, AI and the unknown-log entry.
- `5dd67bf`: Part A.
- `472f7ce`: Part B.
- This entry.

All pushed.

**Scripts run:**
- **R/15:** `partA` then `partB` at `7ed0f49`.
- **R/16:** at `69e004f`.
- **R/17:** `partA` and `partB` at `abeb72e`.
- **Trial runs, overwritten:** R/16 and R/17 ran once each before they were committed. Their
  outputs were overwritten by the runs above.
- **`tracked_files_modified_at_run` is true in every P5 `.meta.json`.** The only modified tracked
  file was `logs/unknown_log.csv`: the trial R/16 run added the AI-version row while R/15 ran. No
  code file differed from the recorded commit.

**Checks:**
- **Held-out check: PASS** at every site, both parts.
  - **Part A:** 204 rows; every fold equals the vendored rerun exactly. Against P4: every fold
    RMSE and fold cutoff (threshold), and the CV and full-period values (all models), within
    2.8e-17.
  - **Part B:** 480 rows. The 7 secondary sites match P4 within 2.8e-17. Core and sensitivity
    sites: no P4 precip-only run, so there is no P4 comparison (recorded in `fold_check.csv`).
    They match the vendored rerun exactly.
- **Parameters at a bound** in the P5 full-period fits: none.
- **Other checks: all PASS.**
  - `git ls-files data/` lists only `data/external/README.md`.
  - No date column in any `out/P5_oos` CSV.
  - The only DuckDB mention is the guard in `config/pipeline_config.R`.
  - Every `out/P5_oos` file has a `.meta.json`.
- **R1:** both repos unchanged. Fsoil_aridlands is at `e7e9284` (listing `3e739b6f…`) and
  fluxnet-annual-2026 at `b989555` (`f8f06e7a…`), as at the start.

**Results** (held-out, median over test years, 95% bootstrap CI; READMEs have all values):
- **Value added (VA)** is |Mean residual| − |model residual|.
- **Part A, P-NP:** VA in pulse share is 2.6 [0.9, 5.2] pp at Wkg, 6.4 [−2.2, 8.2] at Whs,
  1.9 [−3.6, 7.2] at SRG and 1.0 [0.2, 3.4] at SRM. VA in annual Reco is 0.3 to 6.1 g C m⁻²; every
  CI includes 0.
- **Part B:** P-NP VA in pulse share is 0.5 to 10.7 pp; the CI excludes 0 at 12 of 13 sites, the
  exception being US-Vcp. VA in annual Reco is −19.2 to 2.8 g C m⁻².
- **In-sample vs held-out medians:** differ by at most 2.3 g C m⁻² and 0.5 pp in Part A. In
  Part B the gaps are of similar size, except the VA in annual Reco at US-LS1 (−5.0 in sample,
  −19.2 held out).

**Choices taken under the unattended rule** (each README, section 9):
- **Aridity index version:** v3.1 (what the DOI resolves to; v3.0 deprecated by the authors) is
  used in the relationships, with v3.0 reported beside it. Site ranks are the same in both.
  Logged in the unknown log.
- **Fold check:** P4 stored per-fold RMSEs only for the threshold model. Mean and P-NP folds were
  therefore checked against the vendored rerun, plus the P4 CV means and full-period RMSE.
- **Bootstrap:** seed 20261217, set before each site's draws; CIs for held-out quantities only.
- **Pulsiness:** site means are over the complete calendar years of each period.
- **Metric definitions:** events > 5 mm are `rain_event` days; dry spells are within the calendar
  year; skewness is the moment form.
- **Part A across sites (n = 4):** values only, no statistic.
- **Part B:**
  - TA_F at the core and sensitivity sites is built as R/06 builds it at the secondary sites.
  - The fitted days there therefore include days with no moisture index, e.g. US-SRM 2017–2018.
  - The pooled lm is also given without US-LS1 and US-LS2.

**Decisions left for the PI:**
- **AI version:** v3.1 or v3.0.
- **Annual totals:** they are over fitted days only (no gap filling).
- **Open items from P3 and P4** (next_steps.md).

**Not started:** anything after P5.

## 2026-12-17 15:34 UTC — P5: out-of-sample residuals, bootstrap, pulsiness — START

- **Goal** (`logs/prompts/2026-12-17_P5-oos-pulsiness.md`): leave-one-year-out held-out
  predictions for the primary analysis (Part A, core sites, three models) and a precip-only form
  at all 13 sites (Part B, Mean and P-NP); per site-year annual Reco and pulse-day share
  residuals, in and out of sample; bootstrap CIs; rainfall pulsiness metrics and the CGIAR
  aridity index; relationships. Scripts `R/15_p5_heldout.R`, `R/16_p5_pulsiness.R`,
  `R/17_p5_reports.R`.
- **Branch / HEAD:** `main`, `640d977` (git pull: already up to date).
- **R1 state at start:** Fsoil_aridlands HEAD `e7e9284`, `git status --porcelain` 3 lines
  (sha256 of the listing `3e739b6f…`); fluxnet-annual-2026 HEAD `b989555`, 90 lines (`f8f06e7a…`).
- **Open items from `next_steps.md`:** PI review of P3 and P4 (the required P4 check, parameters
  at a bound, site-years with no fitted days, Rule 4 ERA5 decision, the six P4 choices). The
  prompt says P4 was reviewed; no unknown-log item is marked answered by it, so they stay open.

## 2026-12-17 03:49 UTC — P4: model fits per site, primary then variants — END

**What changed and why** (`logs/prompts/2026-12-16_P4-fits.md`):
- **Code:**
  - `R/p4_engine.R`: per-site input in the vendored layout; run and collection.
  - `R/12_p4_fits.R <analysis>`: runs every site in parallel.
  - `R/13_p4_reports.R`: figures and READMEs.
  - `R/14_p4_check_wkg.R`: the required check.
  - Adapter hook `after_setup` in `R/fsoil_adapter.R`.

  The vendored code is unchanged (integrity test **PASS**, 6 of 6).
- **Primary and the four variants** were run for 13 sites (12 in variant (b): no DT at US-Vcm) and
  committed separately, primary first: `out/P4_fits/<analysis>/`, each with `README.md`,
  `metrics.csv`, `cutoffs.csv`, `params.csv`, `pulse_share.csv`, `pulse_share_seasons_pooled.csv`,
  `fit_days_by_year.csv`, `inputs.csv`, `fit_problems.csv`, 13 site figures and a summary figure.
  Variants (c) and (d) add `pulse_days_vs_primary.csv`.
- **`out/P4_fits/README.md`:** each variant minus the primary, by site (CV RMSE, cutoff, pulse share),
  plus the check and the choices.

**Commits:**
- `e21cb28`: start.
- `0632472`, `8187e7a`, `64ac79b`, `66c6427`, `02d5def`, `773d193`: code.
- `643c6c5`: check outputs and problem entry.
- `3c6fb87`: primary.
- `8bb5421`, `3260c01`: variant a. `c11f83c`, `a798b87`: variant b. `d6341b0`, `c54f81f`: variant c.
  `91bb6da`, `d06cf6d`: variant d.
- `fc6649c`, `9590882`: comparison README.
- This entry.

All pushed.

**Scripts run:**
- **Primary:** `R/12 primary` was run three times. The first two runs are superseded and their
  outputs were deleted before the final run (at `66c6427`):
  - run 1 (started at `0632472`): its `.meta.json` named a later HEAD, because I committed `R/13`
    and `R/14` while it ran (the R/12 code was identical);
  - run 2: added the reporting of years with no fitted days, and moved the unknown-log write after
    the `.meta.json` files;
  - run 3: added the per-year coverage table.
- **Variants:** `R/12` and `R/13` for `a_cut`, `b_dt`, `c_measured` and `d_era`, in order, from
  one shell loop.
  - Each variant's tables were committed before its figures.
  - Slip in the loop: the figure commits' messages name "R/13 at" one commit off (`HEAD~1`). Each
    `.meta.json` records the true commit, and the R/13 code is the same at all of them.
- **Other:** `R/13 compare`; `R/14` at `8187e7a`; `tests/test_vendor_integrity.R`.

**Primary results** (CV RMSE in µmol m⁻² s⁻¹; folds = test years with ≥ 90 fitted days):

| Site | Fitted days | Mean | P-NP | Threshold (nested) | Cutoff (index) |
|---|---|---|---|---|---|
| US-Wkg | 6183 | 0.3132 | 0.2930 | 0.3046 | 0.53 |
| US-Whs | 3626 | 0.1716 | 0.1593 | 0.1654 | 0.34 |
| US-SRG | 2895 | 0.4416 | 0.4079 | 0.4251 | 0.16 |
| US-SRM | 7224 | 0.3577 | 0.3402 | 0.3469 | 0.44 |
| US-LS1 | 1635 | 0.5397 | 0.5512 | 0.6175 | 0.75 |
| US-LS2 | 1637 | 0.4144 | 0.4172 | 0.4332 | 0.53 |
| US-CMW | 7406 | 0.8759 | 0.7760 | – | – |
| US-Mpj | 6395 | 0.4067 | 0.3643 | – | – |
| US-Seg | 6629 | 0.2001 | 0.1801 | – | – |
| US-Ses | 6348 | 0.2023 | 0.1824 | – | – |
| US-Vcm | 6227 | 0.6062 | 0.5883 | – | – |
| US-Vcp | 6391 | 0.9029 | 0.8984 | – | – |
| US-Wjs | 6425 | 0.3368 | 0.3023 | – | – |

- **Parameters at a bound:**
  - **Primary:** US-LS1, the threshold "Above" fit (H ≥ 0.75): a = 0.
  - **Variant (b) instead has** (`b_dt/fit_problems.csv`):
    - US-SRM: P-NP NonPulse, a;
    - US-Whs: P-NP NonPulse, a, and threshold Below (H < 0.17), a;
    - US-LS1: threshold Above (H ≥ 0.83), a.
  - **Variants (a), (c), (d):** as the primary.
  - All are in the unknown log, with bounds unchanged.
- **Site-years with no fitted days** (not CV test folds):
  - US-SRM 2017–2018 (no index, Rule 6);
  - US-Whs 2007, 2008 and 2017 (no `RECO_NT_CUT` / `GPP_NT_CUT` in FLUXNET);
  - US-Ses 2022 (no RECO or GPP);
  - variant (a) adds a US-Vcp year.
- **Non-convergence:** none (13 of 13 sites in every analysis; no site error).

**Checks:**
- **Primary US-Wkg 2013–2020 with H_frozen vs P3 step 3: FAIL as specified.** RMSE 4.3e-5,
  Fref 3.0e-4; cutoffs identical. The inputs differ: 2020-12-31 is added, and H_frozen differs from
  the frozen meanH on 3 days. The same code path on the exact step 3 inputs reproduces step 3
  within 3e-17 (see the PROBLEM entry). Logged for the PI.
- `git ls-files data/`: only README. **PASS.**
- No daily values in `out/`. **PASS.**
- Fsoil_aridlands (`e7e9284`, 3 untracked) and fluxnet-annual-2026 (`b989555`, 90 untracked):
  unchanged. **PASS.**
- No DuckDB path. **PASS.**
- Every `out/` output has a `.meta.json`. **PASS.**

**Choices made without the PI** (`out/P4_fits/README.md`, "Choices"):
1. X_ref = P2 `sm_index_ref`.
2. Pulses computed on the whole driver record, then restricted.
3. Pulse share on fitted days, with R/19's functions re-run per site (replication exact).
4. CV = vendored folds with ≥ 90 test days; years with no fitted days listed as skipped.
5. a = 0 supplied as a data constant (k = 3 and 6 at secondary sites).
6. % VWC cutoffs only at single-sensor sites (US-SRG, US-SRM, US-LS1, US-LS2).

**Decisions left for the PI:**
- 23 P4 unknown-log entries: the check; the at-bound fits; site-years with no fitted days.
- The choices above.
- The open P1, P2 and P3 items.

STOPPED after P4 for PI review.

## 2026-12-17 03:09 UTC — P4: required check fails as specified (US-Wkg 2013–2020 vs P3 step 3) — PROBLEM

- **Check (`R/14_p4_check_wkg.R` at `8187e7a`):** the P4 primary US-Wkg run restricted to
  2013-01-01..2020-12-31 with P2 `H_frozen` (and its frozen `H_ref`) **does not** reproduce P3 step 3
  within 1e-8.
  - **Largest differences:** RMSE 4.3e-5; Fref 3.0e-4; AIC 4.0; N +1.
  - **Unchanged:** the full-data and fold cutoffs are identical.
- **Why (`out/P4_fits/checks/input_differences.csv`):** the inputs differ from step 3's.
  - 2020-12-31 is included; it is not in the frozen rows that step 3 used.
  - `H_frozen` differs from the frozen `meanH` on 3 days (2013-09-08, 2013-09-20, 2020-12-30;
    at most 2.5e-4).
  - The pulse labels are identical.
- **Diagnostic run (2):** the same P4 code path fed the exact step 3 inputs (frozen rows, frozen
  `meanH`) reproduces step 3 to within 3e-17 for every metric, parameter, SE, cutoff and fold. The R/19
  replication is exact.
- **What changes:** nothing in the fits. The check is reported as FAILED as specified, with this
  decomposition, and the acceptance question goes to the unknown log. The primary run continues.

## 2026-12-17 02:59 UTC — P4: model fits per site, primary then variants — START

- **Goal:** P4 (`logs/prompts/2026-12-16_P4-fits.md`):
  - Mean, P-NP and threshold fits with the vendored code at every core and sensitivity site;
  - Mean and P-NP at the secondary sites (a = 0, TA_F);
  - the primary analysis first, then variants (a) CUT, (b) DT, (c) measured-only rain pulses and
    (d) P_ERA pulses;
  - reports in `out/P4_fits/`.

  STOP after P4.
- **Branch:** `main`. **HEAD:** `b12dfc0`. P3 was accepted by the PI on 16 Dec 2026.
- **Open items** (`next_steps.md`): the P3 choices for review; the open P2 and P1 unknown-log
  items.
- **R1:** Fsoil_aridlands `e7e9284` (3 untracked) and fluxnet-annual-2026 `b989555`
  (90 untracked), both the same as at P3.

## 2026-12-17 02:45 UTC — P3 continued: steps 1–5 after the PI provenance decision — END

**What changed and why** (`logs/prompts/2026-12-16_P3-continued.md`; P3 steps 1–5, step 0 already done):
- **Gate replaced by the PI decision:**
  - `years_sum1_DM.csv` sha256 verified (match), and checked again by every script that reads it.
  - The R/08 unknown-log entry is ANSWERED.
  - The two earlier P3 heading times are corrected to their commit times (02:07, 02:09).
- **Step 1, vendoring (Rule 13):**
  - `R/09_vendor_fsoil.R` copied, through `git show` at the tag, Fsoil `R/00_setup.R`, `02`, `07`,
    `07b`, `19` (whole files) and `R/116` lines 27–72 (pulse fractions) into `R/vendor/`.
  - Each file has a header (tag, commit, path, blob, lines); the bodies are byte-identical.
  - Adapter `R/fsoil_adapter.R` (separate file): redirects `source`, `read_csv`, `write_csv`,
    `writeLines`, `ggsave` and `dir.create`. No logic changed.
  - `minpack.lm` 1.2-4 (Fsoil's locked version) added to `renv.lock`: the vendored `fit_nlsLM()`
    needs it.
- **Step 2:** `tests/test_bridge_step1.R`. **PASS**: 13 of 13 required outputs equal the frozen
  files (largest difference 0); the per-day predictions (extra) are also identical.
- **Step 3:** `R/10_wkg_driver_checks.R`.
  - Every compared day is within tolerance. Rain is identical, and the `P_F` pulse labels equal
    the frozen labels on all days.
  - Difference types explained in the report: the 2020-12-30 47 vs 48 half-hours; last-digit HH
    differences for TS; SWC15 daily-minimum convention; days missing in both.
  - RECO and GPP (FLUXNET NT VUT vs site): ratio of sums 1.023 and 0.901.
- **Step 4:** `R/11_bridge_steps.R`, steps 1, 2a, 2b and 3, run on the frozen rows in 2013–2020
  (plan-change entry above). Step 1 on those rows reproduces the frozen outputs (2.3e-13).
- **Step 5:** `out/P3_bridge/README.md` updated in place.

**Commits:**
- `e3f1849`: start entry, prompt, unknown-log ANSWERED.
- `399c23f`: vendored code, adapter, tests, renv.
- `27200dd`: step 1 outputs.
- `18eed67`: R/10. `24556eb`: R/10 outputs.
- `9048528`: plan change.
- `6bd87c9`: R/11. `7616cca`: R/11 outputs.
- `efb8280`: report.
- This entry and `next_steps.md`.

All pushed.

**Scripts run:**
- `R/09_vendor_fsoil.R`. Its files were committed in `399c23f`; the integrity test confirms them
  against the tag.
- `tests/test_vendor_integrity.R`.
- `tests/test_bridge_step1.R` at `399c23f`. Earlier uncommitted runs were overwritten.
- `R/10` at `18eed67`.
- `R/11` at `6bd87c9`. One earlier trial run used all frozen rows; its outputs were discarded.

**Incident:** a stray background copy of `tests/test_bridge_step1.R`, started by a mistyped `&`,
was killed within seconds. It wrote nothing (output timestamps checked), and the test was rerun
at `399c23f`.

**Results** (report sections 2–5). Against step 1, CV RMSE (Mean / P-NP / threshold nested):

| Step | Mean | P-NP | Threshold | Threshold cutoff |
|---|---|---|---|---|
| 1 | 0.3138 | 0.3080 | 0.3180 | 0.47 |
| 2a | 0.3426 | 0.3286 | 0.3498 | 0.57 |
| 2b | 0.3128 | 0.2959 | 0.3082 | 0.53 |
| 3 | 0.3128 | 0.2959 | 0.3082 | 0.53 |

- **Observed pulse share of Reco** (mean of years): 62.9% in step 1, 65.1% from step 2a.
- **Parameters at a bound:** none, in any step.

**Checks:**
- Step 1: **PASS** (0).
- Vendor integrity: **PASS** (6 of 6).
- `git ls-files data/`: only `data/external/README.md`. **PASS.**
- Fsoil_aridlands (`e7e9284`, 3 untracked) and fluxnet-annual-2026 (`b989555`, 90 untracked):
  unchanged from the start of this run. **PASS.**
- No DuckDB path. **PASS.**
- Every `out/` output has a `.meta.json`. **PASS.**
- No daily values in `out/`. **PASS.**

**Choices made without the PI** (report section 8):
1. Bridge rows restricted to 2013–2020; the 2012-12-31 row dropped.
2. H is the frozen `meanH` in every step.
3. Switch AICs by the Fsoil R/14 convention (k = 8 and 9).
4. SWC15 built for the check from FLUXNET HH with Rule 12 and the P2 daily rule.
5. H tolerance 0.001.
6. Whole scripts vendored, plus one excerpt.

**Decisions left for the PI:**
- Review of the bridge results.
- The choices above.
- The open P2 and P1 unknown-log items.

STOPPED after P3 for PI review. P4 not started.

## 2026-12-17 02:38 UTC — P3 continued: bridge period restricted to 2013–2020 — PLAN CHANGE

- **Done so far:**
  - Vendored code and integrity test (`399c23f`).
  - Step 1 **PASSED**: 13 of 13 frozen outputs reproduced, largest difference 0 (`27200dd`).
  - Driver checks (`18eed67`, `24556eb`).
- **What happened:** a trial run of `R/11_bridge_steps.R` (uncommitted, outputs discarded) used every row of the
  frozen file. That file has one row before 2013 (2012-12-31). On it `meanST5` and `meanGPP` are missing
  (Fsoil's site file starts with that day's last half-hour), but `meanH` is present.
  - In step 3, FLUXNET soil temperature exists for 2012-12-31, so the day entered the fit as a one-day
    2012 CV fold.
  - That fold alone changed the CV RMSE: Mean 0.3128 → 0.2951, P-NP 0.2959 → 0.2754, threshold
    0.3082 → 0.2932. The in-sample RMSE changed in the fourth decimal.
- **Change (conservative):** every bridge step uses only the frozen rows inside 2013-01-01 to
  2020-12-31, the bridge-test period (Rule 8, prompt step 4). In step 1 the 2012-12-31 row enters no fit,
  CV fold, pulse window or pulse share, so step 1 must still equal the frozen outputs. `R/11` now checks
  that itself (metrics, parameters, folds and pooled pulse share within 1e-8) before reporting.
- **Noted, not changed:** the frozen rows end 2020-12-30, so 2020-12-31 is in no step.

## 2026-12-17 02:18 UTC — P3 continued: steps 1–5 after the PI provenance decision — START

- **Goal:** `logs/prompts/2026-12-16_P3-continued.md`. The PI accepts the Fsoil `out/derived`
  files (and the on-disk `years_sum1_DM.csv`) as the frozen outputs of tag
  `analysis-freeze-2026-12-16`. Run P3 steps 1–5 of `logs/prompts/2026-12-16_P3-bridge.md`
  (skip step 0) and update `out/P3_bridge/README.md` in place. STOP after P3.
- **Branch:** `main`. **HEAD:** `7efb494`.
- **Open items** (`next_steps.md`): the R/08 provenance question (answered by this prompt); the
  19 P2 entries; the P1 carry-overs.
- **R1:** Fsoil_aridlands `e7e9284` (3 untracked) and fluxnet-annual-2026 `b989555`
  (90 untracked), both the same as at the P3 start.
- **sha256 check:** `years_sum1_DM.csv` on disk is `7d47365aa407fd65252aa007598acfcb0b80f5cef3545fe0d8d8261173c553d6`,
  the same as `fsoil_provenance_check.csv`. **PASS**, so it may be read.
- **Correction:** the two earlier P3 headings (plan change and end) gave times I had not read
  from a clock (02:30 and 02:50). They are corrected to their commit times, 02:07 (`fc5c9d0`)
  and 02:09 (`7efb494`).

## 2026-12-17 02:09 UTC — P3: rule updates, vendored model code, driver checks, US-Wkg bridge — END (STOPPED at step 1)

**What changed and why:**
- **Step 0, rules** (`c080216`, CLAUDE.md alone):
  - Rule 3 amended: the 50% rule is suspended for RECO, GPP and rain.
  - Rule 10 amended: bridge steps 1, 2a, 2b, 3.
  - New Rules 16 (US-SRG 2008–2016) and 17 (US-Whs ends 2019).
- **Step 0, rebuild** (`0c702d4`):
  - `R/03` and `R/07` rename the RECO, GPP and rain flags to informational `_qc50` (QA tables and
    driver files).
  - `measured_days_by_site_year.csv` gains `rule3_status`.
  - No daily value changed: means and sums were already over all half-hours, and the soil rule
    is unchanged.
- **Step 0, report:** P2 README note (`a81aa72`).
- **Step 1 gate failed.** The tag is `e7e9284`, but the `out/derived` `.meta.json` files name
  `96834a4` (R/19: `70688e6`), and `years_sum1_DM.csv` is gitignored in Fsoil (no meta, not in the
  tag's tree).
  - `R/08_fsoil_provenance.R` records this (`out/P3_bridge/fsoil_provenance_check.csv`,
    `fsoil_reco_code_diff.csv`), with the evidence of equivalence: Fsoil's 70-of-70 reproduction
    check at `847ead4`, and the Reco chain unchanged since `96834a4` apart from comments.
  - Logged to the unknown log. **STOPPED as the prompt directs.** Steps 1–4 were not run (no
    vendoring, no step-1 test, no driver checks, no bridge steps).

**Commits:**
- `643e24c`: start entry and prompt.
- `c080216`: CLAUDE.md.
- `0c702d4`: Rule 3 code.
- `a81aa72`: P2 outputs and note.
- `fc5c9d0`: plan-change entry.
- `57920df`, `ba4f554`: R/08.
- `7f6a3b9`: P3 report and tables.
- This entry and `next_steps.md`.

All pushed.

**Scripts run:**
- `R/03_hh_qa.R` and `R/07_drivers.R` at `0c702d4`.
- `R/08_fsoil_provenance.R` at `57920df`, then at `ba4f554` (unknown-log wording; outputs
  overwritten).

**Checks:**
- **Step 1 reproduction:** not run (gate).
- **`git ls-files data/`:** only `data/external/README.md`. **PASS.**
- **Read-only repos:** Fsoil_aridlands (`e7e9284`, 3 untracked) and fluxnet-annual-2026
  (`b989555`, 90 untracked) are unchanged from session start. **PASS.**
  - The P2 log recorded 96 untracked entries for fluxnet-annual-2026; this session's start
    snapshot had 90. The comparison here is against this session's start.
- **DuckDB:** no path in any config or script. **PASS.**
- **`.meta.json`:** every `out/` output has one (`.gitkeep` excepted). **PASS.**

**Parameters at a bound:** none (no models fitted).

**Choices made without the PI:**
1. **Rule 3 flags:** renamed rather than deleted, so a later 50% sensitivity test can use them.
2. **Rules 16 and 17:** applied at fitting time, not by truncating the driver files.
3. **The step 1 gate:** read literally, as the producing commit in each `.meta.json` must equal
   the tag commit. The equivalence evidence is reported but not acted on.

**Decisions left for the PI:**
- The R/08 unknown-log row: accept the Fsoil `out/derived` files (and the on-disk
  `years_sum1_DM.csv`, sha256 `7d47365a…`) as the tag's outputs, and rerun P3 steps 1–4?
- Plus the 19 open P2 entries.

STOPPED in P3 at step 1 for PI review. P4 not started.

## 2026-12-17 02:07 UTC — P3: STOP at step 1 (Fsoil out/derived provenance) — PLAN CHANGE

- **Step 0 done:** CLAUDE.md rule updates (`c080216`, CLAUDE.md alone); Rule 3 code change
  (`0c702d4`); R/03 and R/07 rerun and P2 tables and README note committed (`a81aa72`).
- **What failed:** the step 1 provenance gate. Tag `analysis-freeze-2026-12-16` is commit
  `e7e9284`, but every tracked `out/derived/*.meta.json` at the tag names commit `96834a4`
  (the 2026-12-15 production run). R/19's pulse-share files name `70688e6`. None names `e7e9284`.
  The daily input `out/derived/years_sum1_DM.csv` is gitignored in Fsoil: it is not in the tag's
  tree and has no `.meta.json`.
- **Evidence of equivalence (for the PI; not acted on):**
  - Fsoil `review/reproduction_check_2026-12-16.csv` (at the tag) reran `run_all.R` at `847ead4`
    and found 70 of 70 outputs byte-identical, including `years_sum1_DM.csv` and the 07 and 07b
    metrics, parameters and folds.
  - From `847ead4` to the tag, only `R/31` (a diagnostic plot title) changed under `R/`.
  - From `96834a4` to the tag, the Reco chain (`R/00`, `01`, `02`, `07`, `07b`, `19`) is
    unchanged, and `run_all.R` changed in comments only.
- **What changes:** per the prompt ("if not, log it and STOP after writing the report"):
  - Logged in `logs/unknown_log.csv`.
  - `out/P3_bridge/README.md` written with the provenance table.
  - Steps 1–4 (vendoring, step-1 test, driver checks, bridge steps 2a/2b/3) are **not run**.

## 2026-12-17 02:04 UTC — P3: rule updates, vendored model code, driver checks, US-Wkg bridge — START

- **Goal:** P3 (`logs/prompts/2026-12-16_P3-bridge.md`):
  - rule updates (Rule 3 amended, Rule 10 amended, new Rules 16 and 17), CLAUDE.md committed alone;
  - rebuild the driver files and P2 tables affected by the Rule 3 change;
  - vendor the Fsoil Reco model code (Rule 13) and a step-1 reproduction test;
  - US-Wkg 2013–2020 daily driver checks;
  - bridge steps 2a, 2b and 3; report in `out/P3_bridge/`.

  STOP after P3.
- **Branch:** `main`. **HEAD:** `9fc75ef`.
- **Open items** (`next_steps.md`): 19 P2 unknown-log entries (floor steps, US-SRG temperature,
  DD vs HH), the P1 carry-overs (Litvak soil, US-CMW SWC, US-LS2 ONEFlux, Rule 6 vs Rule 11),
  and the shuttle pin.
- **Step 0, read-only repos (R1):**
  - Fsoil_aridlands: HEAD `e7e9284`; porcelain the 3 untracked renv entries. Tag
    `analysis-freeze-2026-12-16` is an annotated tag on commit `e7e928457890c190fe351f8a2b468c7d27c99031`.
  - fluxnet-annual-2026: HEAD `b989555`; porcelain 90 untracked entries.

## 2026-12-16 20:55 UTC — P2: half-hourly QA/QC, data rules, per-site drivers — END

**What changed and why** (P2 prompt; no model fitting):
- **Scripts:** `R/03_hh_qa.R`, `R/04_rules_wkg_identity.R`, `R/05_soil_moisture.R`,
  `R/06_temperature.R` and `R/07_drivers.R`, with helpers `R/helpers_p2.R` and `R/units.R`.
- **Test:** `tests/test_unit_conversion.R`.
- **Config:** `config/exclusions.csv`, the single list of the Rule 6 and Rule 12 exclusions.
- **renv:** `readxl` added, to read the Kendall met-station xlsx as Fsoil does.
- **Daily files** (gitignored): `data/processed/qa_daily_`, `soil_moisture_`, `temperature_` and
  `drivers_<SITE>.csv`.
- **New external data** (gitignored): SWRC Lucky Hills met station `ls0107.out`–`ls19.out` and
  `MetandSoil_ColumnHeaders.pdf`, in `data/external/swrc/`.
- **Report:** `out/P2_qaqc/README.md`, plus 13 summary tables and session-info files, each with
  a `.meta.json`.

**Commits:**
- `5c9e4a1`: start entry and prompt.
- `74552a7`: code.
- `44818e4`: R/06 wording of its unknown-log entry.
- `163d352`: outputs.
- `d93f3c3`: exclusion and unknown logs.
- This entry and `next_steps.md`.

All pushed.

**Scripts run:**
- R/03–R/07, in order, at `74552a7`; R/06 again at `44818e4`.
- The unit test.
- Earlier debugging runs, before the code commit, were overwritten.

**Results:**
- **Rule 3 measured days:**
  - NEE: 16–71% of days, by site.
  - Meteorological and soil variables: mostly 90–100%.
  - US-SRG TS_F_MDS_1: none after 2016-04-04.
- **Rain:** `P_F_QC = 1` never occurs. ERA5 shares by site and year are in the report.
- **US-Wkg sensor identity:** FLUXNET equals Fsoil raw on 100% of matched QC = 0 half-hours,
  both outside and inside the windows. It is +8.00 against both corrected Fsoil and RG82 5 cm
  inside the Rule 11 window. **Corrections applied.**
- **Soil moisture:**
  - 5 cm tower probe at the 6 core and sensitivity sites.
  - US-Whs adds LHMet, which passed the screens; it ends in 2019.
  - US-Wkg H (2008–2024) built; `H_frozen` matches Fsoil `meanH` on all 2,921 days of
    2013–2020 (maximum difference 0.00025).
- **Temperature:** TS_F_MDS_1 at core and sensitivity sites, TA_F at secondary sites. US-SRG has
  none for 2017–2024 and nothing was substituted.
- **u\* method:** Analysis A uses VUT, except CUT at US-Whs; Analysis B uses CUT. US-Vcm has NT
  only.

**Choices made without the PI** (also in the report):
1. **Rule 6 "soil moisture"** means every SWC depth at the site.
2. **The identity test required both +8.00 checks:** against the corrected Fsoil series and
   against SWRC RG82 5 cm, read only from the Fsoil side project. The SWC15 checks are reported
   but not required.
3. **LHMet** was the independent sensor chosen at US-Whs. SWRC Table 1 puts it 2–5 m from the
   tower. It enters the index if it overlaps the tower record and shows no floor step of 3
   points or more and no value outside 0–60%. Runs of identical values and whole-percent
   resolution do not exclude a sensor (the Kendall MET sensor in the frozen H is whole-percent).
4. **Daily values without QC:** for the MET and LHMet series a day counts when at least half its
   expected readings are present. LHMet logs at 20 minutes before about 2008 and at 30 minutes
   after.
5. **Daily means:** TS uses QC = 0 half-hours only; TA_F and the fluxes use all half-hours, with
   Rule 3 flags.
6. **Scaling periods:**
   - US-Wkg full-record H uses percentiles over 2008–2024 (after the Rule 6 exclusion; Rule 12
     end).
   - The MET series 2004–2007 is not used in H.
   - The LHMet percentiles use its whole usable record, 2001–2019.
7. **Coverage tables** in the report are computed before exclusions.
8. **US-Wkg 2025** rows are dropped from the driver file (Rule 12).

**Checks:**
- `git ls-files data/` lists only `data/external/README.md`, and no `out/` CSV has a date column
  or half-hourly stamps. **PASS.**
- Fsoil_aridlands and fluxnet-annual-2026 are unchanged from step 0. **PASS.**
- No DuckDB path appears in any config or script; the only match is the guard in
  `config/pipeline_config.R`. **PASS.**
- The unit-conversion test passes (7 checks). **PASS.**
- All 19 P2 outputs have a `.meta.json`. **PASS.**

**Parameters at a bound:** none (no models).

**Decisions left for the PI:** 19 unknown-log entries from P2 (listed in section 6 of the report).
- **Floor steps:** US-Wkg tower 2016→2017 (the RG82 break), US-Wkg MET 2006→2007, and US-Whs
  tower 2019→2020.
- **US-SRG temperature:** what to substitute for 2016–2025.
- **DD vs HH:** the FLUXNET DD and HH-mean values differ for GPP at most sites and for RECO at
  US-CMW, US-Mpj, US-Wjs and US-LS1. That is 15 entries.
- **Carried over from P1:** Litvak soil, US-CMW SWC, US-LS2 ONEFlux, Rule 6 vs Rule 11, and the
  shuttle pin.

STOPPED after P2; P3 not started.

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
