# P7: test of the pulse hypothesis — pre-registered criteria

Prompt: `logs/prompts/2026-12-17_P7-hypothesis.md`. Results only.

**Status:** criteria stub. This file was written and committed before any P7 result was computed;
R/22 appends the results below the line "Results" and leaves this section unchanged.

## 1. Criteria (verbatim from the prompt)

- **P1** met at a site if the season-weighted D for P5 Mean is < 0 with the CI excluding 0,
  and |B_nonpulse| <= 0.05 with its CI overlapping +-0.05.
- **P2** met at a site if the season-weighted D for P5 P-NP has a CI including 0 and its
  median |D| is smaller than P5 Mean's; and the pulse n/(1+n) exceeds the non-pulse
  value (item 3).
- **P3** met at a site if median |D| for P5 threshold is larger than for P5 P-NP, with the
  bootstrap CI of the paired difference (|D_threshold| - |D_PNP|) excluding 0.
- **P4** met at a site for a form if its season-weighted D is < 0 with the CI excluding 0.
  Tested only where published soil anchors exist: US-Wkg and US-Whs with anchor sets A1
  and A2, plus DALEC (no moisture term) at all four sites. US-SRG and US-SRM forms that
  use A3 are reported in a separate table labelled "not as published" and are not
  counted.
- **P5** met for a form at a site if P6 P-NP mode reduces median |D| relative to single mode
  (paired bootstrap CI of the reduction excluding 0), and the median change in annual
  Reco residual is smaller in magnitude than the change in the summed pulse-day residual.
- Each criterion is reported as met, not met, or not testable, per site (and per form for P4
  and P5), with the number of sites (forms) meeting each.

## 2. Operational definitions, fixed before any result (unattended choices)

Where the prompt does not settle a point, the more conservative reading is taken. Each choice is
also listed in SESSION_LOG.md.

1. **Days and test years.**
   - P5 models: the P5 Part A fitted days of the P5 test years (>= 90 fitted days), held-out
     predictions (`out_*`).
   - P6 forms: the P6 days of the same test years, held-out predictions (`out_pred`), driver `hh`.
   - The P5 models are also scored on the P6 days, for the P4/P5 tables and figures only. The P1–P3
     criteria use the P5 days.
2. **Day classes.**
   - pulse = `max_pulse_duration > 0` (P_F pulses, as P4/P5);
   - non-pulse = all other fitted days.
3. **Per cell** (site, model, test year, season or whole year, class):
   - B = sum(pred) / sum(obs) - 1;
   - mean residual = mean(pred - obs) x 1.03776 (g C m-2 d-1; 86400 x 1e-6 x 12.011);
   - summed residual = sum(pred - obs) x 1.03776 (g C m-2).

   B is NA where sum(obs) <= 0, and such cells are counted.
4. **Seasons** are the vendored ones (R/19): Winter = DOY 305–366 and 1–59, Spring = 60–181,
   Summer = 182–304, by calendar year.
5. **D:** D = B_pulse - B_nonpulse, per test year, for the whole year and per season.
   - A season cell with fewer than 10 pulse days in a test year is dropped, and the drops are
     counted.
   - A season cell with no non-pulse days is also dropped (D undefined).
   - The whole-year D has no minimum. The number of test years with fewer than 10 pulse days is
     reported.
6. **Season-weighted D** for a test year = sum_s w_s D_s / sum_s w_s, over the seasons kept that
   year.
   - w_s = the season's share of the site's observed pulse-day Reco, summed over all test years of
     the day set used. It is fixed per site and day set and is not recomputed inside the bootstrap.
   - A year with no season kept has no season-weighted D.
7. **Summary and CI.**
   - The summary is the median over test years.
   - The CI is the 2.5% and 97.5% percentile (type 7) of the median over 2000 bootstrap draws.
   - The draws use the P5 index matrix: `set.seed(20261217)`, then
     `matrix(sample.int(k, k * 2000, replace = TRUE), nrow = 2000)`, with k = the site's number of
     P5 test years, one matrix per site, used for every quantity and model.
   - Years with an undefined value are skipped inside a draw (`na.rm`). A draw with no defined
     value is NA and dropped from the quantiles.
8. **Which value is tested.**
   - "Median |D|" is read as |median D|, the absolute value of the median over test years.
   - Paired differences (P3; the P5 reduction) are computed draw by draw on the same resampled
     years: |median D_a*| - |median D_b*|.
   - "CI excluding 0" means lo > 0 or hi < 0. "CI including 0" means lo <= 0 <= hi.
9. **P1 non-pulse bias.** B_nonpulse is the whole-year (all-season) non-pulse B, read as follows:
   - |median B_nonpulse| <= 0.05;
   - CI overlaps [-0.05, 0.05], that is lo <= 0.05 and hi >= -0.05.
10. **P2 parameter part.** n/(1+n) from the P5 P-NP Pulse and NonPulse fits. It is met only if
    Pulse > NonPulse in the full-period fit and in every leave-one-year-out fold (the
    conservative reading). Fold parameters are collected by rerunning the P5 P-NP loop, accepted
    only if every fold RMSE matches P5 to 1e-6.
11. **P3:** met if |median D_threshold| > |median D_PNP| and the paired CI excludes 0.
12. **P4 and P5 forms.**
    - Counted: US-Wkg and US-Whs with A1 and A2 (driver `hh`), and DALEC (anchor set "none",
      driver `hh`) at all four sites.
    - Not counted, in the table "not as published": all A3 forms (US-SRG and US-SRM, and also
      US-Wkg and US-Whs) and the US-Wkg daily-driver variant.
13. **P5 test.**
    - Reduction = |median D_single| - |median D_PNP|, with a paired CI. The first part is met if
      the reduction is > 0 and its CI excludes 0.
    - Second part: per test year, Δannual = (annual residual, P-NP) - (annual residual, single)
      and Δpulse = (summed pulse-day residual, P-NP) - (summed pulse-day residual, single), both
      in g C m-2. It is met if |median Δannual| < |median Δpulse|.
    - Both parts are needed.
14. **Not testable:** a criterion is not testable at a site (form) if fewer than 3 test years
    have the needed value defined, or if an input is missing (for example, parameters that fail
    the 1e-6 check).
15. **Sensitivity** (not used for the criteria):
    - B and D on the threshold model's own classes (index H >= cutoff vs below), for all three P5
      models. Held-out uses the fold cutoff of that test year; in-sample uses the full-period
      cutoff. The same season and 10-day rules apply, with "above" in place of pulse.
    - In-sample D for the P5 models (`in_*` predictions).

## Results

(Added by `R/22_p7_reports.R`.)
