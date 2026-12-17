P5: out-of-sample residuals, bootstrap, and pulsiness (PI: David Moore, 17 Dec 2026).
P4 reviewed by the PI. Primary analysis only (NT RECO and GPP, VUT with CUT at US-Whs,
P_F pulses); no variants in P5.

UNATTENDED RUN. Do not ask questions mid-run. Where a choice is not settled below,
take the most conservative option, record it in the SESSION_LOG and the report, and
continue. Scientific judgement calls go to logs/unknown_log.csv, never into code.
Follow CLAUDE.md (Rules 1-17, R1-R2, D1-D3). Results only: no interpretation or
recommendations in any report. Start with git pull.

PURPOSE
In-sample, the P-NP model matches the pooled observed pulse share almost by
construction, because its pulse and non-pulse parameter sets are each fitted to their
own days. P5 scores every model on years it was not fitted to, then relates the
residuals to rainfall "pulsiness".

INPUTS
data/processed/drivers_<SITE>.csv; the vendored model code through the adapter and
R/p4_engine.R, unchanged; P4 outputs in out/P4_fits/primary/.

1. Held-out predictions (both parts)
- Leave one year out, as in P4: same folds, same 90-fitted-day rule for a test year,
  same starts, seeds, bounds and order; threshold cutoff re-selected inside each fold.
- Keep the daily predictions for each test year. Call the vendored fit and predict
  functions; do not change vendored code. If the vendored CV does not return
  predictions, rerun the same loop in a new helper that calls the same functions.
- Check: each fold's test RMSE must equal the P4 fold RMSE to within 1e-6, per site
  and model. If any fold fails, log it, stop that site, and continue with the others.
- Daily held-out predictions stay in data/processed/ (gitignored, Rule D2).

2. Per site-year metrics (test years only), on the fitted days of that year, with
   observed and predicted summed over the same days:
- annual Reco, observed and predicted (g C m-2 over fitted days), and n fitted days;
- pulse-day share of that Reco, observed and predicted (%);
- residuals, predicted minus observed, for both (g C m-2 and percentage points);
- value added: |Mean residual| - |P-NP residual|, and |Mean residual| -
  |threshold residual| where the threshold model is fitted, for both quantities;
- the same quantities in sample (from full-period fits), beside the held-out ones,
  and the gap between them.

3. Bootstrap
- Resample site-years with replacement within each site, 2,000 draws, fixed seed
  recorded. Report the 95% percentile CI for each site's median residual (per model)
  and median value added. No refitting.

4. Pulsiness metrics, per site-year (calendar year, the full P_F record of that year)
   and per site (mean over the analysis period):
- annual P_F (mm);
- skewness of daily rain (all days) and Gini coefficient of daily rain;
- share of annual rain in days over 10 mm and over 20 mm;
- number of rain events over 5 mm, using the vendored pulse-event definition;
- mean dry-spell length (days) between events over 5 mm;
- July to September share of annual rain;
- share of the year's days in pulse windows;
- share of annual P_F that is ERA5-filled (P_F_QC = 2). Flag a site-year when this
  exceeds 10%.
- Aridity index (per site): CGIAR Global Aridity Index v3 (Zomer, Xu and Trabucco
  2022, Scientific Data; figshare doi 10.6084/m9.figshare.7504448), annual layer,
  value at each site's coordinates from config/site_manifest.csv. Store the raster in
  data/external/ (not committed); record file name, DOI, sha256 and the scale factor
  from the documentation (v3 stores AI x 10,000; confirm). Use terra for extraction
  and record why it was added. If the download or extraction fails, log it and
  continue without AI.

PART A. High quality sites: US-Wkg, US-Whs, US-SRG, US-SRM (rain and soil moisture)
- All three models with the moisture term, exactly as P4 primary (same periods,
  drivers and index).
- Outputs as in sections 2 to 4.
- Relationships:
  - across sites: each site's median residual and median value added against AI and
    each site-level pulsiness metric. Scatter with site labels, no fitted line
    (n = 4); table of values.
  - within sites: site-year value added and Mean residual against each year-level
    metric. Per-site Spearman rho with n, and a pooled lm with site as a fixed effect
    (coefficient, SE, n). Run with all years and with ERA5-flagged years excluded.

PART B. Precip-only, all 13 sites
- Mean and P-NP only, one common form at every site: air temperature (TA_F) as T, no
  moisture term (a fixed to 0 with p4_fix_a_zero), P_F pulses. This applies to the
  core sites too.
- Periods as in P4 primary. US-LS1 and US-LS2 included but marked sensitivity
  (Rule 14) and shown with a distinct symbol.
- Same outputs and relationships as Part A, across 13 sites (Spearman rho with n for
  the cross-site relationships, computed with and without LS1 and LS2) and within
  sites (pooled lm with site fixed effect, with and without ERA5-flagged years).
- Same held-out check: for secondary sites the fold RMSEs must match P4; for core
  sites there is no P4 precip-only run, so record that no comparison exists.

5. Outputs: out/P5_oos/partA/ and out/P5_oos/partB/, each with a .meta.json:
- site_year_metrics.csv (sections 2 and 4, one row per site-year and model);
- site_summary.csv (medians, bootstrap CIs, site pulsiness metrics, AI);
- relationships.csv (Spearman and lm results);
- fold_check.csv (held-out RMSE vs P4);
- figures:
  - fig_annual_1to1.png: held-out annual Reco, predicted vs observed, one panel per
    model, 1:1 line, coloured by site;
  - fig_share_1to1.png: the same for pulse-day share;
  - fig_value_added_box.png: one box per site, site-years as points, for share and
    annual Reco (both comparisons in Part A);
  - fig_in_vs_out.png: in-sample vs held-out residual per site and model;
  - fig_site_vs_pulsiness.png: site median value added against AI and each metric;
  - fig_year_vs_pulsiness.png: site-year value added against each year-level metric,
    coloured by site, ERA5-flagged years open symbols.
- README.md per part: tables and figures, results only, with the check results and
  every choice taken under the unattended rule.
Scripts: R/15_p5_heldout.R, R/16_p5_pulsiness.R, R/17_p5_reports.R, run from the
project root. Update next_steps.md.

Write SESSION_LOG entries at the start, if anything goes wrong, and at the end,
committing and pushing each. Save this prompt as logs/prompts/2026-12-17_P5-oos-pulsiness.md.
Log, commit and push per CLAUDE.md.
