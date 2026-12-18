# next_steps.md

Updated 2026-12-18 UTC (end of P7). Read this and the newest SESSION_LOG entry at the start of every
session.

## Before P2 (PI)

1. **Plan.** Done in the P1 addendum: `docs/plan.md`, with Rules 1–9 in CLAUDE.md.
2. **Answer the open unknown-log items** (`logs/unknown_log.csv`). US-Whs, US-Vcm and the US-Wkg
   2025 end are answered by Rules 7, 9, 8 and 12. Still open:
   - The Litvak sites have no soil data.
   - US-CMW has deep SWC only.
   - US-LS2 was processed with ONEFlux 1.3.6-rc.
   - Rule 6 vs Rule 11: are the Fsoil SWC corrections at US-Wkg approved corrections or regime
     splits?
3. **Shuttle version pin.** `FLUXNET_SHUTTLE_VERSION` is `0.3.7.post0+dirty` (the annual repo's value),
   but the tag-0.3.7 build reports `0.3.7`, so every run warns. Keep the pin or change it to `0.3.7`.

## P2 (QA/QC), done 2026-12-16

- Report: `out/P2_qaqc/README.md`. Daily driver files: `data/processed/drivers_<SITE>.csv`
  (gitignored; rebuild with `Rscript R/03_hh_qa.R` … `R/07_drivers.R`).
- PI questions from P2 (`logs/unknown_log.csv`):
  - floor steps at US-Wkg (tower 2016→2017, MET 2006→2007) and US-Whs (tower 2019→2020);
  - the US-SRG temperature driver for 2016–2025 (no measured 4 or 8 cm days);
  - DD vs HH differences for GPP at most sites, and for RECO at US-CMW, US-Mpj, US-Wjs and
    US-LS1.

## P3 (Kendall bridge test): done 2026-12-17 UTC; awaiting PI review

- **Report:** `out/P3_bridge/README.md`.
- **Gate:** the PI accepted the Fsoil `out/derived` files and the on-disk `years_sum1_DM.csv` by
  its sha256; the unknown-log entry is ANSWERED.
- **Vendored code:** `R/vendor/` (6 files, byte-identical to tag `analysis-freeze-2026-12-16`),
  adapter `R/fsoil_adapter.R`, tests `tests/test_vendor_integrity.R` and
  `tests/test_bridge_step1.R`.
- **Step 1:** PASS, largest difference 0.
- **Driver checks, US-Wkg 2013–2020:** every compared day within tolerance; rain identical; `P_F`
  pulse labels identical to the frozen ones.
- **RECO and GPP:** FLUXNET NT VUT RECO is +2.3% overall against the site values (summer +8.6%,
  winter −10%). GPP is −9.9% (winter −38%).
- **Bridge, all against step 1:**
  - **2a (FLUXNET RECO):** every model worse, RMSE +0.02 to +0.03. The threshold fold cutoffs
    become unstable (0.10, 0.12, 0.23 in three folds).
  - **2b (plus FLUXNET GPP):** every model better than step 1. P-NP CV RMSE 0.2959 (step 1
    0.3080); threshold 0.3082 (0.3180); Mean 0.3128 (0.3138).
  - **3 (plus FLUXNET temperature and rain):** equal to 2b to within 1e-7 in RMSE.
  - **Parameters:** none at a bound.
- **For the PI:**
  - review the bridge results;
  - the choices in section 8 of the report (H frozen `meanH`; the 2012-12-31 row dropped; the
    switch AIC convention; SWC15 built for the check; the H tolerance).

## P4 (model fits): done 2026-12-17 UTC; awaiting PI review

- **Reports:** `out/P4_fits/README.md` (each variant vs the primary, the checks, the choices) and
  `out/P4_fits/<analysis>/README.md` for `primary`, `a_cut`, `b_dt`, `c_measured` and `d_era`.
- **Rerun:**
  - `Rscript R/12_p4_fits.R <analysis>` then `Rscript R/13_p4_reports.R <analysis>`;
  - `Rscript R/13_p4_reports.R compare`;
  - `Rscript R/14_p4_check_wkg.R`.
- **PI decisions:**
  - **The required check:** it fails as specified, because the inputs differ from P3 step 3; the
    diagnostic run on the step 3 inputs is exact. Accept the diagnostic, or define the check
    differently.
  - **Parameters at a bound:** US-LS1 threshold Above, a = 0 (every analysis). Variant (b) adds US-SRM P-NP NonPulse a and US-Whs P-NP NonPulse and threshold Below a.
  - **Site-years with no fitted days:** US-Whs 2007, 2008, 2017 (no `RECO_NT_CUT`); US-Ses 2022;
    US-SRM 2017–2018.
  - **Rule 4:** whether ERA5-filled rain can be kept. Variant (c) is in `c_measured/`: Vcm and Vcp
    lose 1,308 and 853 pulse days.
  - **The six P4 choices** (README).
- **Not started:** P5.

## P5 (held-out residuals, bootstrap, pulsiness): done 2026-12-17 UTC; awaiting PI review

- **Reports:** `out/P5_oos/partA/README.md` (core sites, moisture form) and
  `out/P5_oos/partB/README.md` (precip-only, all 13 sites). Pulsiness and AI:
  `out/P5_oos/pulsiness_site_year.csv`, `pulsiness_site.csv`, `aridity_index.csv`.
- **Rerun:** `Rscript R/15_p5_heldout.R partA|partB`, `Rscript R/16_p5_pulsiness.R`,
  `Rscript R/17_p5_reports.R partA|partB`. The AI rasters go in `data/external/aridity/` (file
  names, figshare file ids and sha256 in `aridity_index.csv`).
- **Check:** every held-out fold matches the vendored rerun exactly and P4 within 2.8e-17. There
  is no P4 comparison for the Part B core and sensitivity sites.
- **For the PI:**
  - the AI version (v3.1 used; v3.0 beside it; logged in the unknown log);
  - the P5 choices (each README, section 9);
  - the P3 and P4 items above, which are still open.
- **P5 aridity index v3.1:** accepted by the PI (P6 prompt).

## P6 (land-model respiration forms): done 2026-12-18 UTC; awaiting PI review

- **Report:** `out/P6_lsm/README.md`; tables `anchors.csv`, `forms.csv`, `metrics.csv`,
  `params.csv`, `site_year_metrics.csv`, `fold_rmse.csv`, `fit_problems.csv`,
  `scalar_inputs_check.csv`, `p5_reproduction_check.csv`; 5 figures.
- **Rerun:** `Rscript R/18_p6_scalars.R`, `Rscript R/19_p6_fits.R` (about 9 min),
  `Rscript R/20_p6_reports.R`. Anchors: `config/soil_anchors.csv`.
- **Check:** the P5 models recomputed on the P6 days reproduce P5 exactly at US-Wkg, US-SRG and
  US-SRM. US-Whs has 99 fewer days (2016 days with the LHMet probe only), so no comparison there.
- **For the PI** (all in `logs/unknown_log.csv`):
  - **ReESH:** supply the US-SRM files, then US-SRM gets A1 and the matric-potential forms.
  - **Anchor sets below WP:** more than 25% of fitted days are below WP under A1 at US-Wkg (57%)
    and US-Whs (73%), and under A2 at US-Wkg (98%) and US-Whs (30%).
  - **Parameters at a bound:** P-NP NonPulse Rb = 0 at US-Wkg A2 for CLM5, GISS Ent and ORCHIDEE
    (paper).
  - **Readings of ambiguous definitions:** LPJmL4 theta; JSBACH w_rel; the CBALANCE Q10 (fitted);
    LPJ-GUESS T < 0 and T > 46 C; the DALEC temperature variable; the CLASSIC lumped pool and
    Psi_sat; the CLM4.5 Psi_max; the lumped Rh pool and depths.
  - **Part B (Rsoil at US-Wkg):** skipped, because the adapter cannot read the chamber series.
    Add an accepted chamber input?
  - **Fitted days:** P6 uses the P5 days that have a measured tower SWC day.

## P7 (pulse-hypothesis test): done 2026-12-18 UTC; awaiting PI review

- **Report:** `out/P7_hypothesis/README.md`. Its criteria were committed before any result, in
  `4bb0c66`.
- **Tables:** `criteria.csv`, `contrast_D.csv`, `bias_by_class.csv`, `params_PNP.csv`,
  `params_check.csv`, `report_check.csv`. There are 4 figures.
- **Rerun:** `Rscript R/21_p7_metrics.R` (about 1 min), then `Rscript R/22_p7_reports.R`.
  - R/22 keeps everything above "## Results" in the README.
  - To rebuild the README from scratch, restore the stub first with
    `git show 4bb0c66:out/P7_hypothesis/README.md`.
- **Checks:**
  - The P5 P-NP rerun matches P5 to within 6e-17: fold RMSEs, held-out predictions and
    full-period n.
  - The P7 annual residuals match P5 `site_year_metrics.csv`.
- **Counted results:**
  - P1, P2 and P3 are not met at any of the 4 sites.
  - P4 is met for 24 of 64 site × form × anchor-set rows.
  - P5 is met for 6 of 64 rows.
  - No criterion was "not testable".
- **For the PI:** the operational readings fixed in README section 2, also in
  `logs/unknown_log.csv` under `R/21_p7_metrics.R`:
  - season-weight renormalisation;
  - reading "median |D|" as |median D|;
  - the whole-year B_nonpulse in P1;
  - the P2 parameter part requiring every fold;
  - not testable when fewer than 3 years;
  - A3 forms at US-Wkg and US-Whs not counted.
