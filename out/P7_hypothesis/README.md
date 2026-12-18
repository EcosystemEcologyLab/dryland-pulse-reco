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

All values are held-out (leave-one-year-out) unless stated otherwise. D = B_pulse - B_nonpulse; B = sum(predicted) / sum(observed) - 1.
Medians are over test years, with 95% bootstrap CIs (P5 index matrix, seed 20261217, 2000 draws). Definitions: section 2.

### 3. Criteria: counts (counted rows only)

| prediction | unit | n_tested | met | not_met | not_testable | sites_with_any_met |
|---|---|---|---|---|---|---|
| P1 | site | 4 | 0 | 4 | 0 | 0 |
| P2 | site | 4 | 0 | 4 | 0 | 0 |
| P3 | site | 4 | 0 | 4 | 0 | 0 |
| P4 | site x form x anchor set | 64 | 24 | 40 | 0 | 4 |
| P5 | site x form x anchor set | 64 | 6 | 58 | 0 | 3 |

### 4. P1–P3 by site (P5 models, P5 days)

| Prediction | Site | Model | D season-weighted [95% CI] | Years | Other values | Part a | Part b | Result |
|---|---|---|---|---|---|---|---|---|
| P1 | US-Wkg | P5 Mean | 0.056 [-0.097, 0.102] | 17 | B_nonpulse 0.126 [-0.036, 0.640] | FALSE | FALSE | not met |
| P1 | US-Whs | P5 Mean | -0.095 [-0.336, 0.030] | 10 | B_nonpulse 0.591 [0.050, 1.090] | FALSE | FALSE | not met |
| P1 | US-SRG | P5 Mean | 0.033 [-0.193, 0.122] | 9 | B_nonpulse 0.158 [-0.085, 0.448] | FALSE | FALSE | not met |
| P1 | US-SRM | P5 Mean | -0.011 [-0.183, 0.065] | 20 | B_nonpulse 0.153 [-0.054, 0.260] | FALSE | FALSE | not met |
| P2 | US-Wkg | P5 P-NP | 0.157 [-0.005, 0.239] | 17 | P5 Mean D 0.056; n/(1+n) full period pulse 0.258, non-pulse 0.097; folds pulse > non-pulse 17 of 17 | FALSE | TRUE | not met |
| P2 | US-Whs | P5 P-NP | 0.170 [-0.000, 0.235] | 10 | P5 Mean D -0.095; n/(1+n) full period pulse 0.280, non-pulse 0.119; folds pulse > non-pulse 10 of 10 | FALSE | TRUE | not met |
| P2 | US-SRG | P5 P-NP | 0.119 [-0.141, 0.301] | 9 | P5 Mean D 0.033; n/(1+n) full period pulse 0.416, non-pulse 0.126; folds pulse > non-pulse 9 of 9 | FALSE | TRUE | not met |
| P2 | US-SRM | P5 P-NP | 0.028 [-0.061, 0.106] | 20 | P5 Mean D -0.011; n/(1+n) full period pulse 0.270, non-pulse 0.093; folds pulse > non-pulse 20 of 20 | FALSE | TRUE | not met |
| P3 | US-Wkg | P5 Threshold | 0.118 [-0.020, 0.140] | 17 | P5 P-NP D 0.157; \|D_thr\| - \|D_PNP\| -0.038 [-0.199, 0.014] | FALSE | FALSE | not met |
| P3 | US-Whs | P5 Threshold | 0.027 [-0.199, 0.124] | 10 | P5 P-NP D 0.170; \|D_thr\| - \|D_PNP\| -0.143 [-0.155, 0.124] | FALSE | FALSE | not met |
| P3 | US-SRG | P5 Threshold | 0.061 [-0.058, 0.194] | 9 | P5 P-NP D 0.119; \|D_thr\| - \|D_PNP\| -0.059 [-0.131, -0.010] | FALSE | TRUE | not met |
| P3 | US-SRM | P5 Threshold | -0.029 [-0.189, 0.060] | 20 | P5 P-NP D 0.028; \|D_thr\| - \|D_PNP\| 0.001 [-0.065, 0.158] | TRUE | FALSE | not met |

### 5. P2 parameters: GPP-independent fraction n/(1+n), P5 P-NP

From `params_PNP.csv`. Folds are every leave-one-year-out fold (all years).

| Site | Subset | n/(1+n) full period | fold median | fold min | fold max | Folds |
|---|---|---|---|---|---|---|
| US-Wkg | Pulse | 0.258 | 0.257 | 0.246 | 0.271 | 17 |
| US-Wkg | NonPulse | 0.097 | 0.098 | 0.088 | 0.105 | 17 |
| US-Whs | Pulse | 0.280 | 0.276 | 0.268 | 0.307 | 10 |
| US-Whs | NonPulse | 0.119 | 0.119 | 0.107 | 0.134 | 10 |
| US-SRG | Pulse | 0.416 | 0.417 | 0.390 | 0.443 | 9 |
| US-SRG | NonPulse | 0.126 | 0.129 | 0.110 | 0.151 | 9 |
| US-SRM | Pulse | 0.270 | 0.268 | 0.259 | 0.292 | 20 |
| US-SRM | NonPulse | 0.093 | 0.093 | 0.089 | 0.098 | 20 |

No P5 P-NP parameter (full period or fold) is at a bound.

### 6. P4 and P5: counts by site and anchor set (counted rows)

| prediction | site_id | anchor_set | forms | met | not_met | not_testable |
|---|---|---|---|---|---|---|
| P4 | US-Wkg | A1 | 15 | 0 | 15 | 0 |
| P4 | US-Wkg | A2 | 15 | 4 | 11 | 0 |
| P4 | US-Wkg | none | 1 | 1 | 0 | 0 |
| P4 | US-Whs | A1 | 15 | 7 | 8 | 0 |
| P4 | US-Whs | A2 | 15 | 9 | 6 | 0 |
| P4 | US-Whs | none | 1 | 1 | 0 | 0 |
| P4 | US-SRG | none | 1 | 1 | 0 | 0 |
| P4 | US-SRM | none | 1 | 1 | 0 | 0 |
| P5 | US-Wkg | A1 | 15 | 0 | 15 | 0 |
| P5 | US-Wkg | A2 | 15 | 0 | 15 | 0 |
| P5 | US-Wkg | none | 1 | 0 | 1 | 0 |
| P5 | US-Whs | A1 | 15 | 1 | 14 | 0 |
| P5 | US-Whs | A2 | 15 | 2 | 13 | 0 |
| P5 | US-Whs | none | 1 | 1 | 0 | 0 |
| P5 | US-SRG | none | 1 | 1 | 0 | 0 |
| P5 | US-SRM | none | 1 | 1 | 0 | 0 |

### 7. P4 by form (counted: US-Wkg and US-Whs A1 and A2, DALEC at all sites; driver hh; single mode)

| Site | Form | Anchor set | Driver | D [95% CI] | Years | Part a | Result |
|---|---|---|---|---|---|---|---|
| US-Wkg | CLASSIC | A1 | hh | 0.099 [0.019, 0.213] | 17 | FALSE | not met |
| US-Wkg | CLM45 | A1 | hh | 0.284 [0.194, 0.463] | 17 | FALSE | not met |
| US-Wkg | CLM5 | A1 | hh | 0.278 [0.227, 0.468] | 17 | FALSE | not met |
| US-Wkg | GISS_ENT | A1 | hh | 0.315 [0.204, 0.443] | 17 | FALSE | not met |
| US-Wkg | IBIS | A1 | hh | 0.230 [0.181, 0.347] | 17 | FALSE | not met |
| US-Wkg | ISBA_AGS | A1 | hh | -0.023 [-0.409, 0.009] | 17 | FALSE | not met |
| US-Wkg | ISBA_CC | A1 | hh | 0.275 [0.194, 0.392] | 17 | FALSE | not met |
| US-Wkg | JSBACH_CBALANCE | A1 | hh | 0.042 [-0.091, 0.095] | 17 | FALSE | not met |
| US-Wkg | JULES_Q10 | A1 | hh | 0.011 [-0.107, 0.076] | 17 | FALSE | not met |
| US-Wkg | JULES_RothC | A1 | hh | 0.019 [-0.114, 0.079] | 17 | FALSE | not met |
| US-Wkg | LPJ | A1 | hh | 0.102 [-0.073, 0.154] | 17 | FALSE | not met |
| US-Wkg | LPJ_GUESS | A1 | hh | 0.235 [0.181, 0.349] | 17 | FALSE | not met |
| US-Wkg | LPJmL4 | A1 | hh | 0.070 [-0.076, 0.120] | 17 | FALSE | not met |
| US-Wkg | ORCHIDEE_code | A1 | hh | 0.131 [-0.090, 0.156] | 17 | FALSE | not met |
| US-Wkg | ORCHIDEE_paper | A1 | hh | 0.281 [0.228, 0.452] | 17 | FALSE | not met |
| US-Wkg | CLASSIC | A2 | hh | -0.057 [-0.217, 0.035] | 17 | FALSE | not met |
| US-Wkg | CLM45 | A2 | hh | 0.233 [0.091, 0.323] | 17 | FALSE | not met |
| US-Wkg | CLM5 | A2 | hh | 0.212 [0.085, 0.292] | 17 | FALSE | not met |
| US-Wkg | GISS_ENT | A2 | hh | 0.202 [0.085, 0.287] | 17 | FALSE | not met |
| US-Wkg | IBIS | A2 | hh | 0.253 [0.174, 0.343] | 17 | FALSE | not met |
| US-Wkg | ISBA_AGS | A2 | hh | 0.009 [-0.380, 0.073] | 17 | FALSE | not met |
| US-Wkg | ISBA_CC | A2 | hh | -0.051 [-0.128, 0.055] | 17 | FALSE | not met |
| US-Wkg | JSBACH_CBALANCE | A2 | hh | -0.025 [-0.167, 0.066] | 17 | FALSE | not met |
| US-Wkg | JULES_Q10 | A2 | hh | -0.108 [-0.286, -0.007] | 17 | TRUE | met |
| US-Wkg | JULES_RothC | A2 | hh | -0.130 [-0.344, -0.021] | 17 | TRUE | met |
| US-Wkg | LPJ | A2 | hh | -0.108 [-0.320, -0.013] | 17 | TRUE | met |
| US-Wkg | LPJ_GUESS | A2 | hh | 0.252 [0.178, 0.345] | 17 | FALSE | not met |
| US-Wkg | LPJmL4 | A2 | hh | 0.070 [-0.076, 0.120] | 17 | FALSE | not met |
| US-Wkg | ORCHIDEE_code | A2 | hh | -0.150 [-0.329, -0.018] | 17 | TRUE | met |
| US-Wkg | ORCHIDEE_paper | A2 | hh | 0.198 [0.085, 0.279] | 17 | FALSE | not met |
| US-Wkg | DALEC | none | hh | -0.149 [-0.360, -0.018] | 17 | TRUE | met |
| US-Whs | CLASSIC | A1 | hh | -0.040 [-0.459, 0.035] | 10 | FALSE | not met |
| US-Whs | CLM45 | A1 | hh | 0.224 [0.026, 0.337] | 10 | FALSE | not met |
| US-Whs | CLM5 | A1 | hh | 0.249 [0.078, 0.362] | 10 | FALSE | not met |
| US-Whs | GISS_ENT | A1 | hh | 0.224 [0.023, 0.361] | 10 | FALSE | not met |
| US-Whs | IBIS | A1 | hh | 0.178 [-0.046, 0.293] | 10 | FALSE | not met |
| US-Whs | ISBA_AGS | A1 | hh | -0.096 [-0.339, -0.008] | 10 | TRUE | met |
| US-Whs | ISBA_CC | A1 | hh | 0.137 [-0.103, 0.215] | 10 | FALSE | not met |
| US-Whs | JSBACH_CBALANCE | A1 | hh | -0.395 [-0.618, -0.252] | 10 | TRUE | met |
| US-Whs | JULES_Q10 | A1 | hh | -0.378 [-0.635, -0.211] | 10 | TRUE | met |
| US-Whs | JULES_RothC | A1 | hh | -0.381 [-0.672, -0.217] | 10 | TRUE | met |
| US-Whs | LPJ | A1 | hh | -0.277 [-0.579, -0.163] | 10 | TRUE | met |
| US-Whs | LPJ_GUESS | A1 | hh | 0.212 [0.000, 0.311] | 10 | FALSE | not met |
| US-Whs | LPJmL4 | A1 | hh | -0.200 [-0.511, -0.144] | 10 | TRUE | met |
| US-Whs | ORCHIDEE_code | A1 | hh | -0.286 [-0.568, -0.147] | 10 | TRUE | met |
| US-Whs | ORCHIDEE_paper | A1 | hh | 0.232 [0.019, 0.368] | 10 | FALSE | not met |
| US-Whs | CLASSIC | A2 | hh | -0.501 [-0.810, -0.314] | 10 | TRUE | met |
| US-Whs | CLM45 | A2 | hh | -0.194 [-0.642, -0.068] | 10 | TRUE | met |
| US-Whs | CLM5 | A2 | hh | -0.075 [-0.513, 0.082] | 10 | FALSE | not met |
| US-Whs | GISS_ENT | A2 | hh | 0.135 [-0.158, 0.262] | 10 | FALSE | not met |
| US-Whs | IBIS | A2 | hh | 0.176 [-0.043, 0.288] | 10 | FALSE | not met |
| US-Whs | ISBA_AGS | A2 | hh | -0.244 [-0.692, -0.180] | 10 | TRUE | met |
| US-Whs | ISBA_CC | A2 | hh | -0.013 [-0.685, 0.125] | 10 | FALSE | not met |
| US-Whs | JSBACH_CBALANCE | A2 | hh | -0.401 [-0.628, -0.258] | 10 | TRUE | met |
| US-Whs | JULES_Q10 | A2 | hh | -0.200 [-0.498, -0.133] | 10 | TRUE | met |
| US-Whs | JULES_RothC | A2 | hh | -0.170 [-0.524, -0.119] | 10 | TRUE | met |
| US-Whs | LPJ | A2 | hh | -0.214 [-0.673, -0.102] | 10 | TRUE | met |
| US-Whs | LPJ_GUESS | A2 | hh | 0.209 [-0.005, 0.311] | 10 | FALSE | not met |
| US-Whs | LPJmL4 | A2 | hh | -0.200 [-0.511, -0.144] | 10 | TRUE | met |
| US-Whs | ORCHIDEE_code | A2 | hh | -0.091 [-0.620, -0.024] | 10 | TRUE | met |
| US-Whs | ORCHIDEE_paper | A2 | hh | 0.107 [-0.430, 0.251] | 10 | FALSE | not met |
| US-Whs | DALEC | none | hh | -0.454 [-0.795, -0.305] | 10 | TRUE | met |
| US-SRG | DALEC | none | hh | -0.382 [-0.432, -0.227] | 9 | TRUE | met |
| US-SRM | DALEC | none | hh | -0.385 [-0.615, -0.238] | 20 | TRUE | met |

### 8. P5 by form (counted rows; D shown is P-NP mode)

| Site | Form | Anchor set | Driver | D [95% CI] | Years | Other | Part a | Part b | Result |
|---|---|---|---|---|---|---|---|---|---|
| US-Wkg | CLASSIC | A1 | hh | 0.144 [0.099, 0.238] | 17 | D single 0.099; reduction -0.045 [-0.152, -0.013]; median change annual -4.202, pulse-day 2.440 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | CLM45 | A1 | hh | 0.246 [0.215, 0.489] | 17 | D single 0.284; reduction 0.038 [-0.026, 0.083]; median change annual 0.528, pulse-day 1.842 g C m-2 | FALSE | TRUE | not met |
| US-Wkg | CLM5 | A1 | hh | 0.238 [0.207, 0.444] | 17 | D single 0.278; reduction 0.041 [0.014, 0.072]; median change annual 1.078, pulse-day 0.215 g C m-2 | TRUE | FALSE | not met |
| US-Wkg | GISS_ENT | A1 | hh | 0.248 [0.154, 0.401] | 17 | D single 0.315; reduction 0.067 [0.042, 0.067]; median change annual 1.752, pulse-day -1.381 g C m-2 | TRUE | FALSE | not met |
| US-Wkg | IBIS | A1 | hh | 0.121 [0.077, 0.206] | 17 | D single 0.230; reduction 0.109 [0.066, 0.156]; median change annual 8.223, pulse-day -2.956 g C m-2 | TRUE | FALSE | not met |
| US-Wkg | ISBA_AGS | A1 | hh | 0.348 [0.097, 0.406] | 17 | D single -0.023; reduction -0.325 [-0.398, 0.194]; median change annual -18.688, pulse-day 17.952 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | ISBA_CC | A1 | hh | 0.181 [0.088, 0.290] | 17 | D single 0.275; reduction 0.094 [0.075, 0.171]; median change annual 9.961, pulse-day -2.908 g C m-2 | TRUE | FALSE | not met |
| US-Wkg | JSBACH_CBALANCE | A1 | hh | 0.084 [-0.038, 0.166] | 17 | D single 0.042; reduction -0.042 [-0.089, 0.060]; median change annual 0.003, pulse-day 1.967 g C m-2 | FALSE | TRUE | not met |
| US-Wkg | JULES_Q10 | A1 | hh | 0.108 [-0.045, 0.153] | 17 | D single 0.011; reduction -0.097 [-0.097, 0.075]; median change annual -4.319, pulse-day 3.712 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | JULES_RothC | A1 | hh | 0.079 [-0.069, 0.138] | 17 | D single 0.019; reduction -0.060 [-0.065, 0.101]; median change annual -2.619, pulse-day 2.008 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | LPJ | A1 | hh | 0.143 [-0.073, 0.199] | 17 | D single 0.102; reduction -0.041 [-0.117, -0.000]; median change annual -2.527, pulse-day 1.957 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | LPJ_GUESS | A1 | hh | 0.137 [0.088, 0.261] | 17 | D single 0.235; reduction 0.097 [0.055, 0.138]; median change annual 6.407, pulse-day -2.438 g C m-2 | TRUE | FALSE | not met |
| US-Wkg | LPJmL4 | A1 | hh | 0.161 [0.042, 0.176] | 17 | D single 0.070; reduction -0.091 [-0.148, 0.020]; median change annual -5.481, pulse-day 4.620 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | ORCHIDEE_code | A1 | hh | 0.130 [-0.103, 0.168] | 17 | D single 0.131; reduction 0.001 [-0.015, 0.008]; median change annual -0.413, pulse-day 0.092 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | ORCHIDEE_paper | A1 | hh | 0.233 [0.169, 0.406] | 17 | D single 0.281; reduction 0.048 [0.043, 0.068]; median change annual 1.793, pulse-day -1.408 g C m-2 | TRUE | FALSE | not met |
| US-Wkg | CLASSIC | A2 | hh | 0.117 [0.006, 0.178] | 17 | D single -0.057; reduction -0.060 [-0.169, 0.157]; median change annual -5.954, pulse-day 9.312 g C m-2 | FALSE | TRUE | not met |
| US-Wkg | CLM45 | A2 | hh | 0.233 [0.110, 0.336] | 17 | D single 0.233; reduction 0.000 [-0.030, 0.000]; median change annual 0.005, pulse-day 0.194 g C m-2 | FALSE | TRUE | not met |
| US-Wkg | CLM5 | A2 | hh | 0.220 [0.108, 0.313] | 17 | D single 0.212; reduction -0.008 [-0.040, -0.002]; median change annual -0.233, pulse-day 0.480 g C m-2 | FALSE | TRUE | not met |
| US-Wkg | GISS_ENT | A2 | hh | 0.212 [0.111, 0.310] | 17 | D single 0.202; reduction -0.010 [-0.043, -0.003]; median change annual -0.253, pulse-day 0.544 g C m-2 | FALSE | TRUE | not met |
| US-Wkg | IBIS | A2 | hh | 0.112 [0.055, 0.186] | 17 | D single 0.253; reduction 0.142 [0.087, 0.207]; median change annual 10.403, pulse-day -3.216 g C m-2 | TRUE | FALSE | not met |
| US-Wkg | ISBA_AGS | A2 | hh | 0.328 [0.073, 0.392] | 17 | D single 0.009; reduction -0.319 [-0.362, 0.209]; median change annual -17.922, pulse-day 15.682 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | ISBA_CC | A2 | hh | 0.019 [-0.028, 0.127] | 17 | D single -0.051; reduction 0.031 [-0.097, 0.107]; median change annual -2.126, pulse-day 2.904 g C m-2 | FALSE | TRUE | not met |
| US-Wkg | JSBACH_CBALANCE | A2 | hh | 0.097 [0.013, 0.172] | 17 | D single -0.025; reduction -0.072 [-0.118, 0.142]; median change annual -3.994, pulse-day 4.157 g C m-2 | FALSE | TRUE | not met |
| US-Wkg | JULES_Q10 | A2 | hh | 0.184 [0.106, 0.229] | 17 | D single -0.108; reduction -0.076 [-0.189, 0.115]; median change annual -2.492, pulse-day 19.429 g C m-2 | FALSE | TRUE | not met |
| US-Wkg | JULES_RothC | A2 | hh | 0.153 [0.091, 0.236] | 17 | D single -0.130; reduction -0.023 [-0.186, 0.210]; median change annual -0.699, pulse-day 20.108 g C m-2 | FALSE | TRUE | not met |
| US-Wkg | LPJ | A2 | hh | 0.163 [0.085, 0.272] | 17 | D single -0.108; reduction -0.055 [-0.192, 0.200]; median change annual -1.500, pulse-day 19.296 g C m-2 | FALSE | TRUE | not met |
| US-Wkg | LPJ_GUESS | A2 | hh | 0.133 [0.065, 0.238] | 17 | D single 0.252; reduction 0.119 [0.065, 0.192]; median change annual 9.065, pulse-day -2.720 g C m-2 | TRUE | FALSE | not met |
| US-Wkg | LPJmL4 | A2 | hh | 0.161 [0.042, 0.176] | 17 | D single 0.070; reduction -0.091 [-0.148, 0.020]; median change annual -5.481, pulse-day 4.620 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | ORCHIDEE_code | A2 | hh | 0.145 [0.083, 0.235] | 17 | D single -0.150; reduction 0.005 [-0.205, 0.207]; median change annual -2.803, pulse-day 20.399 g C m-2 | FALSE | TRUE | not met |
| US-Wkg | ORCHIDEE_paper | A2 | hh | 0.209 [0.112, 0.303] | 17 | D single 0.198; reduction -0.011 [-0.044, -0.003]; median change annual -0.287, pulse-day 0.573 g C m-2 | FALSE | TRUE | not met |
| US-Wkg | DALEC | none | hh | 0.143 [0.050, 0.232] | 17 | D single -0.149; reduction 0.007 [-0.202, 0.232]; median change annual -0.770, pulse-day 22.947 g C m-2 | FALSE | TRUE | not met |
| US-Whs | CLASSIC | A1 | hh | 0.224 [-0.043, 0.273] | 10 | D single -0.040; reduction -0.184 [-0.259, 0.358]; median change annual -4.159, pulse-day 3.805 g C m-2 | FALSE | FALSE | not met |
| US-Whs | CLM45 | A1 | hh | 0.423 [0.255, 0.547] | 10 | D single 0.224; reduction -0.198 [-0.305, -0.128]; median change annual -1.268, pulse-day 1.787 g C m-2 | FALSE | TRUE | not met |
| US-Whs | CLM5 | A1 | hh | 0.395 [0.258, 0.531] | 10 | D single 0.249; reduction -0.145 [-0.246, -0.115]; median change annual -1.291, pulse-day 1.804 g C m-2 | FALSE | TRUE | not met |
| US-Whs | GISS_ENT | A1 | hh | 0.377 [0.252, 0.516] | 10 | D single 0.224; reduction -0.153 [-0.288, -0.122]; median change annual -1.605, pulse-day 2.264 g C m-2 | FALSE | TRUE | not met |
| US-Whs | IBIS | A1 | hh | 0.194 [-0.035, 0.323] | 10 | D single 0.178; reduction -0.015 [-0.140, 0.137]; median change annual 1.517, pulse-day 0.886 g C m-2 | FALSE | FALSE | not met |
| US-Whs | ISBA_AGS | A1 | hh | 0.306 [0.195, 0.407] | 10 | D single -0.096; reduction -0.210 [-0.345, 0.145]; median change annual -6.745, pulse-day 6.045 g C m-2 | FALSE | FALSE | not met |
| US-Whs | ISBA_CC | A1 | hh | 0.209 [-0.013, 0.298] | 10 | D single 0.137; reduction -0.072 [-0.162, 0.091]; median change annual 0.878, pulse-day 1.177 g C m-2 | FALSE | TRUE | not met |
| US-Whs | JSBACH_CBALANCE | A1 | hh | 0.114 [-0.029, 0.240] | 10 | D single -0.395; reduction 0.282 [0.032, 0.557]; median change annual -5.761, pulse-day 7.627 g C m-2 | TRUE | TRUE | met |
| US-Whs | JULES_Q10 | A1 | hh | 0.127 [-0.030, 0.237] | 10 | D single -0.378; reduction 0.251 [-0.021, 0.572]; median change annual -7.723, pulse-day 7.509 g C m-2 | FALSE | FALSE | not met |
| US-Whs | JULES_RothC | A1 | hh | 0.088 [-0.079, 0.235] | 10 | D single -0.381; reduction 0.293 [-0.027, 0.595]; median change annual -8.156, pulse-day 7.115 g C m-2 | FALSE | FALSE | not met |
| US-Whs | LPJ | A1 | hh | 0.127 [-0.069, 0.222] | 10 | D single -0.277; reduction 0.150 [-0.060, 0.523]; median change annual -8.465, pulse-day 5.307 g C m-2 | FALSE | FALSE | not met |
| US-Whs | LPJ_GUESS | A1 | hh | 0.254 [0.046, 0.383] | 10 | D single 0.212; reduction -0.042 [-0.169, 0.070]; median change annual 1.292, pulse-day 1.324 g C m-2 | FALSE | TRUE | not met |
| US-Whs | LPJmL4 | A1 | hh | 0.154 [-0.082, 0.249] | 10 | D single -0.200; reduction 0.046 [-0.097, 0.492]; median change annual -6.797, pulse-day 4.848 g C m-2 | FALSE | FALSE | not met |
| US-Whs | ORCHIDEE_code | A1 | hh | 0.081 [-0.085, 0.249] | 10 | D single -0.286; reduction 0.206 [-0.074, 0.478]; median change annual -6.553, pulse-day 4.974 g C m-2 | FALSE | FALSE | not met |
| US-Whs | ORCHIDEE_paper | A1 | hh | 0.383 [0.240, 0.514] | 10 | D single 0.232; reduction -0.151 [-0.275, -0.120]; median change annual -1.442, pulse-day 2.216 g C m-2 | FALSE | TRUE | not met |
| US-Whs | CLASSIC | A2 | hh | 0.193 [-0.077, 0.287] | 10 | D single -0.501; reduction 0.308 [0.019, 0.728]; median change annual -5.322, pulse-day 12.519 g C m-2 | TRUE | TRUE | met |
| US-Whs | CLM45 | A2 | hh | 0.285 [-0.005, 0.380] | 10 | D single -0.194; reduction -0.091 [-0.308, 0.586]; median change annual -3.623, pulse-day 8.599 g C m-2 | FALSE | TRUE | not met |
| US-Whs | CLM5 | A2 | hh | 0.328 [-0.012, 0.429] | 10 | D single -0.075; reduction -0.253 [-0.388, 0.487]; median change annual -2.845, pulse-day 6.892 g C m-2 | FALSE | TRUE | not met |
| US-Whs | GISS_ENT | A2 | hh | 0.306 [0.065, 0.443] | 10 | D single 0.135; reduction -0.171 [-0.212, 0.095]; median change annual -1.700, pulse-day 1.901 g C m-2 | FALSE | TRUE | not met |
| US-Whs | IBIS | A2 | hh | 0.190 [-0.037, 0.318] | 10 | D single 0.176; reduction -0.014 [-0.140, 0.138]; median change annual 1.635, pulse-day 0.903 g C m-2 | FALSE | FALSE | not met |
| US-Whs | ISBA_AGS | A2 | hh | 0.372 [0.288, 0.455] | 10 | D single -0.244; reduction -0.129 [-0.269, 0.366]; median change annual -7.019, pulse-day 13.627 g C m-2 | FALSE | TRUE | not met |
| US-Whs | ISBA_CC | A2 | hh | 0.372 [-0.040, 0.428] | 10 | D single -0.013; reduction -0.359 [-0.397, 0.645]; median change annual -1.968, pulse-day 6.461 g C m-2 | FALSE | TRUE | not met |
| US-Whs | JSBACH_CBALANCE | A2 | hh | 0.120 [-0.020, 0.244] | 10 | D single -0.401; reduction 0.281 [0.034, 0.572]; median change annual -5.748, pulse-day 8.167 g C m-2 | TRUE | TRUE | met |
| US-Whs | JULES_Q10 | A2 | hh | 0.204 [-0.037, 0.247] | 10 | D single -0.200; reduction -0.003 [-0.089, 0.482]; median change annual -6.563, pulse-day 5.467 g C m-2 | FALSE | FALSE | not met |
| US-Whs | JULES_RothC | A2 | hh | 0.175 [-0.050, 0.272] | 10 | D single -0.170; reduction -0.005 [-0.148, 0.473]; median change annual -7.277, pulse-day 4.914 g C m-2 | FALSE | FALSE | not met |
| US-Whs | LPJ | A2 | hh | 0.249 [-0.056, 0.285] | 10 | D single -0.214; reduction -0.035 [-0.169, 0.573]; median change annual -6.287, pulse-day 7.301 g C m-2 | FALSE | TRUE | not met |
| US-Whs | LPJ_GUESS | A2 | hh | 0.250 [0.042, 0.376] | 10 | D single 0.209; reduction -0.041 [-0.166, 0.075]; median change annual 1.523, pulse-day 1.320 g C m-2 | FALSE | FALSE | not met |
| US-Whs | LPJmL4 | A2 | hh | 0.154 [-0.082, 0.249] | 10 | D single -0.200; reduction 0.046 [-0.097, 0.492]; median change annual -6.797, pulse-day 4.848 g C m-2 | FALSE | FALSE | not met |
| US-Whs | ORCHIDEE_code | A2 | hh | 0.295 [-0.075, 0.370] | 10 | D single -0.091; reduction -0.204 [-0.348, 0.533]; median change annual -5.410, pulse-day 7.157 g C m-2 | FALSE | TRUE | not met |
| US-Whs | ORCHIDEE_paper | A2 | hh | 0.452 [0.119, 0.524] | 10 | D single 0.107; reduction -0.346 [-0.382, 0.331]; median change annual -2.134, pulse-day 6.317 g C m-2 | FALSE | TRUE | not met |
| US-Whs | DALEC | none | hh | 0.213 [-0.103, 0.319] | 10 | D single -0.454; reduction 0.241 [0.044, 0.693]; median change annual -0.111, pulse-day 15.407 g C m-2 | TRUE | TRUE | met |
| US-SRG | DALEC | none | hh | 0.170 [0.052, 0.239] | 9 | D single -0.382; reduction 0.212 [0.050, 0.361]; median change annual -1.779, pulse-day 52.470 g C m-2 | TRUE | TRUE | met |
| US-SRM | DALEC | none | hh | 0.015 [-0.075, 0.095] | 20 | D single -0.385; reduction 0.370 [0.159, 0.568]; median change annual -2.715, pulse-day 32.274 g C m-2 | TRUE | TRUE | met |

### 9. Not as published (not counted): A3 forms at all four sites and the US-Wkg daily-driver variant

#### P4

| Site | Form | Anchor set | Driver | D [95% CI] | Years | Part a | Result |
|---|---|---|---|---|---|---|---|
| US-Wkg | CLASSIC | A1 | daily | 0.112 [0.006, 0.224] | 17 | FALSE | not met |
| US-Wkg | CLM45 | A1 | daily | 0.287 [0.196, 0.465] | 17 | FALSE | not met |
| US-Wkg | CLM5 | A1 | daily | 0.287 [0.228, 0.465] | 17 | FALSE | not met |
| US-Wkg | GISS_ENT | A1 | daily | 0.312 [0.196, 0.440] | 17 | FALSE | not met |
| US-Wkg | IBIS | A1 | daily | 0.251 [0.191, 0.362] | 17 | FALSE | not met |
| US-Wkg | ISBA_AGS | A1 | daily | -0.000 [-0.294, 0.051] | 17 | FALSE | not met |
| US-Wkg | ISBA_CC | A1 | daily | 0.284 [0.186, 0.371] | 17 | FALSE | not met |
| US-Wkg | JSBACH_CBALANCE | A1 | daily | 0.028 [-0.090, 0.086] | 17 | FALSE | not met |
| US-Wkg | JULES_Q10 | A1 | daily | 0.004 [-0.109, 0.072] | 17 | FALSE | not met |
| US-Wkg | JULES_RothC | A1 | daily | 0.012 [-0.121, 0.076] | 17 | FALSE | not met |
| US-Wkg | LPJ | A1 | daily | 0.110 [-0.077, 0.151] | 17 | FALSE | not met |
| US-Wkg | LPJ_GUESS | A1 | daily | 0.249 [0.185, 0.358] | 17 | FALSE | not met |
| US-Wkg | LPJmL4 | A1 | daily | 0.073 [-0.063, 0.122] | 17 | FALSE | not met |
| US-Wkg | ORCHIDEE_code | A1 | daily | 0.139 [-0.090, 0.162] | 17 | FALSE | not met |
| US-Wkg | ORCHIDEE_paper | A1 | daily | 0.282 [0.219, 0.448] | 17 | FALSE | not met |
| US-Wkg | GISS_ENT | A3 | hh | 0.090 [0.001, 0.135] | 17 | FALSE | not met |
| US-Wkg | IBIS | A3 | hh | 0.135 [0.074, 0.209] | 17 | FALSE | not met |
| US-Wkg | ISBA_AGS | A3 | hh | -0.022 [-0.407, 0.010] | 17 | FALSE | not met |
| US-Wkg | ISBA_CC | A3 | hh | 0.087 [0.019, 0.214] | 17 | FALSE | not met |
| US-Wkg | JSBACH_CBALANCE | A3 | hh | 0.215 [0.001, 0.297] | 17 | FALSE | not met |
| US-Wkg | JULES_Q10 | A3 | hh | -0.018 [-0.179, 0.036] | 17 | FALSE | not met |
| US-Wkg | JULES_RothC | A3 | hh | -0.057 [-0.219, 0.031] | 17 | FALSE | not met |
| US-Wkg | LPJ | A3 | hh | -0.004 [-0.227, 0.050] | 17 | FALSE | not met |
| US-Wkg | LPJ_GUESS | A3 | hh | 0.155 [0.096, 0.205] | 17 | FALSE | not met |
| US-Wkg | LPJmL4 | A3 | hh | 0.070 [-0.076, 0.120] | 17 | FALSE | not met |
| US-Wkg | ORCHIDEE_code | A3 | hh | 0.047 [-0.073, 0.125] | 17 | FALSE | not met |
| US-Wkg | ORCHIDEE_paper | A3 | hh | 0.116 [0.075, 0.240] | 17 | FALSE | not met |
| US-Wkg | DALEC | none | daily | -0.151 [-0.361, -0.018] | 17 | TRUE | met |
| US-Whs | GISS_ENT | A3 | hh | 0.015 [-0.390, 0.154] | 10 | FALSE | not met |
| US-Whs | IBIS | A3 | hh | 0.106 [-0.335, 0.246] | 10 | FALSE | not met |
| US-Whs | ISBA_AGS | A3 | hh | -0.103 [-0.390, -0.013] | 10 | TRUE | met |
| US-Whs | ISBA_CC | A3 | hh | 0.003 [-0.441, 0.143] | 10 | FALSE | not met |
| US-Whs | JSBACH_CBALANCE | A3 | hh | -0.109 [-0.250, 0.026] | 10 | FALSE | not met |
| US-Whs | JULES_Q10 | A3 | hh | -0.297 [-0.692, -0.172] | 10 | TRUE | met |
| US-Whs | JULES_RothC | A3 | hh | -0.306 [-0.751, -0.166] | 10 | TRUE | met |
| US-Whs | LPJ | A3 | hh | -0.290 [-0.645, -0.205] | 10 | TRUE | met |
| US-Whs | LPJ_GUESS | A3 | hh | 0.159 [-0.274, 0.303] | 10 | FALSE | not met |
| US-Whs | LPJmL4 | A3 | hh | -0.200 [-0.511, -0.144] | 10 | TRUE | met |
| US-Whs | ORCHIDEE_code | A3 | hh | -0.172 [-0.476, -0.046] | 10 | TRUE | met |
| US-Whs | ORCHIDEE_paper | A3 | hh | 0.096 [-0.246, 0.255] | 10 | FALSE | not met |
| US-SRG | GISS_ENT | A3 | hh | 0.122 [0.037, 0.254] | 9 | FALSE | not met |
| US-SRG | IBIS | A3 | hh | 0.073 [-0.120, 0.123] | 9 | FALSE | not met |
| US-SRG | ISBA_AGS | A3 | hh | -0.107 [-0.262, 0.026] | 9 | FALSE | not met |
| US-SRG | ISBA_CC | A3 | hh | 0.248 [0.055, 0.353] | 9 | FALSE | not met |
| US-SRG | JSBACH_CBALANCE | A3 | hh | 0.008 [-0.043, 0.249] | 9 | FALSE | not met |
| US-SRG | JULES_Q10 | A3 | hh | -0.078 [-0.279, 0.030] | 9 | FALSE | not met |
| US-SRG | JULES_RothC | A3 | hh | -0.029 [-0.484, 0.009] | 9 | FALSE | not met |
| US-SRG | LPJ | A3 | hh | -0.220 [-0.260, -0.102] | 9 | TRUE | met |
| US-SRG | LPJ_GUESS | A3 | hh | 0.090 [-0.115, 0.121] | 9 | FALSE | not met |
| US-SRG | LPJmL4 | A3 | hh | -0.200 [-0.231, -0.071] | 9 | TRUE | met |
| US-SRG | ORCHIDEE_code | A3 | hh | -0.037 [-0.095, 0.085] | 9 | FALSE | not met |
| US-SRG | ORCHIDEE_paper | A3 | hh | 0.304 [0.155, 0.542] | 9 | FALSE | not met |
| US-SRM | GISS_ENT | A3 | hh | 0.091 [0.003, 0.138] | 20 | FALSE | not met |
| US-SRM | IBIS | A3 | hh | -0.005 [-0.074, 0.051] | 20 | FALSE | not met |
| US-SRM | ISBA_AGS | A3 | hh | -0.083 [-0.239, -0.027] | 20 | TRUE | met |
| US-SRM | ISBA_CC | A3 | hh | 0.193 [0.157, 0.254] | 20 | FALSE | not met |
| US-SRM | JSBACH_CBALANCE | A3 | hh | 0.012 [-0.049, 0.194] | 20 | FALSE | not met |
| US-SRM | JULES_Q10 | A3 | hh | -0.054 [-0.128, -0.007] | 20 | TRUE | met |
| US-SRM | JULES_RothC | A3 | hh | -0.073 [-0.141, 0.028] | 20 | FALSE | not met |
| US-SRM | LPJ | A3 | hh | -0.129 [-0.380, -0.090] | 20 | TRUE | met |
| US-SRM | LPJ_GUESS | A3 | hh | 0.012 [-0.091, 0.068] | 20 | FALSE | not met |
| US-SRM | LPJmL4 | A3 | hh | -0.208 [-0.478, -0.125] | 20 | TRUE | met |
| US-SRM | ORCHIDEE_code | A3 | hh | 0.017 [-0.091, 0.086] | 20 | FALSE | not met |
| US-SRM | ORCHIDEE_paper | A3 | hh | 0.242 [0.185, 0.320] | 20 | FALSE | not met |

#### P5

| Site | Form | Anchor set | Driver | D [95% CI] | Years | Other | Part a | Part b | Result |
|---|---|---|---|---|---|---|---|---|---|
| US-Wkg | CLASSIC | A1 | daily | 0.140 [0.070, 0.238] | 17 | D single 0.112; reduction -0.028 [-0.128, 0.000]; median change annual -3.509, pulse-day 1.712 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | CLM45 | A1 | daily | 0.247 [0.216, 0.493] | 17 | D single 0.287; reduction 0.040 [-0.029, 0.084]; median change annual 0.547, pulse-day 1.951 g C m-2 | FALSE | TRUE | not met |
| US-Wkg | CLM5 | A1 | daily | 0.246 [0.201, 0.440] | 17 | D single 0.287; reduction 0.041 [0.008, 0.072]; median change annual 1.156, pulse-day 0.162 g C m-2 | TRUE | FALSE | not met |
| US-Wkg | GISS_ENT | A1 | daily | 0.248 [0.148, 0.398] | 17 | D single 0.312; reduction 0.064 [0.042, 0.066]; median change annual 1.741, pulse-day -1.382 g C m-2 | TRUE | FALSE | not met |
| US-Wkg | IBIS | A1 | daily | 0.125 [0.069, 0.211] | 17 | D single 0.251; reduction 0.126 [0.073, 0.173]; median change annual 10.143, pulse-day -3.314 g C m-2 | TRUE | FALSE | not met |
| US-Wkg | ISBA_AGS | A1 | daily | 0.305 [0.064, 0.390] | 17 | D single -0.000; reduction -0.305 [-0.372, 0.180]; median change annual -15.802, pulse-day 14.360 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | ISBA_CC | A1 | daily | 0.175 [0.079, 0.284] | 17 | D single 0.284; reduction 0.108 [0.076, 0.177]; median change annual 9.628, pulse-day -2.907 g C m-2 | TRUE | FALSE | not met |
| US-Wkg | JSBACH_CBALANCE | A1 | daily | 0.070 [-0.042, 0.149] | 17 | D single 0.028; reduction -0.042 [-0.074, 0.071]; median change annual 0.792, pulse-day 3.031 g C m-2 | FALSE | TRUE | not met |
| US-Wkg | JULES_Q10 | A1 | daily | 0.079 [-0.054, 0.131] | 17 | D single 0.004; reduction -0.075 [-0.075, 0.084]; median change annual -3.644, pulse-day 2.596 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | JULES_RothC | A1 | daily | 0.064 [-0.069, 0.121] | 17 | D single 0.012; reduction -0.052 [-0.061, 0.065]; median change annual -2.199, pulse-day 1.818 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | LPJ | A1 | daily | 0.141 [-0.082, 0.186] | 17 | D single 0.110; reduction -0.031 [-0.099, 0.001]; median change annual -2.258, pulse-day 1.435 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | LPJ_GUESS | A1 | daily | 0.130 [0.074, 0.222] | 17 | D single 0.249; reduction 0.119 [0.066, 0.175]; median change annual 9.110, pulse-day -2.926 g C m-2 | TRUE | FALSE | not met |
| US-Wkg | LPJmL4 | A1 | daily | 0.159 [0.034, 0.173] | 17 | D single 0.073; reduction -0.086 [-0.138, 0.028]; median change annual -4.914, pulse-day 3.822 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | ORCHIDEE_code | A1 | daily | 0.136 [-0.108, 0.167] | 17 | D single 0.139; reduction 0.003 [-0.018, 0.012]; median change annual -0.275, pulse-day -0.109 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | ORCHIDEE_paper | A1 | daily | 0.232 [0.161, 0.406] | 17 | D single 0.282; reduction 0.050 [0.041, 0.066]; median change annual 1.788, pulse-day -1.409 g C m-2 | TRUE | FALSE | not met |
| US-Wkg | GISS_ENT | A3 | hh | 0.167 [0.132, 0.242] | 17 | D single 0.090; reduction -0.076 [-0.142, -0.041]; median change annual -4.770, pulse-day 4.018 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | IBIS | A3 | hh | 0.148 [0.070, 0.214] | 17 | D single 0.135; reduction -0.013 [-0.039, 0.004]; median change annual -0.284, pulse-day 0.187 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | ISBA_AGS | A3 | hh | 0.348 [0.096, 0.406] | 17 | D single -0.022; reduction -0.326 [-0.398, 0.194]; median change annual -18.657, pulse-day 17.873 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | ISBA_CC | A3 | hh | 0.151 [0.080, 0.281] | 17 | D single 0.087; reduction -0.064 [-0.169, -0.009]; median change annual -2.586, pulse-day 1.983 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | JSBACH_CBALANCE | A3 | hh | 0.112 [-0.080, 0.169] | 17 | D single 0.215; reduction 0.103 [-0.079, 0.174]; median change annual 10.031, pulse-day -3.160 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | JULES_Q10 | A3 | hh | 0.127 [0.042, 0.227] | 17 | D single -0.018; reduction -0.110 [-0.197, 0.122]; median change annual -5.628, pulse-day 9.103 g C m-2 | FALSE | TRUE | not met |
| US-Wkg | JULES_RothC | A3 | hh | 0.130 [0.037, 0.199] | 17 | D single -0.057; reduction -0.073 [-0.189, 0.129]; median change annual -6.375, pulse-day 9.649 g C m-2 | FALSE | TRUE | not met |
| US-Wkg | LPJ | A3 | hh | 0.173 [0.074, 0.185] | 17 | D single -0.004; reduction -0.169 [-0.174, 0.093]; median change annual -6.299, pulse-day 10.757 g C m-2 | FALSE | TRUE | not met |
| US-Wkg | LPJ_GUESS | A3 | hh | 0.170 [0.135, 0.243] | 17 | D single 0.155; reduction -0.015 [-0.071, -0.010]; median change annual -1.235, pulse-day 0.921 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | LPJmL4 | A3 | hh | 0.161 [0.042, 0.176] | 17 | D single 0.070; reduction -0.091 [-0.148, 0.020]; median change annual -5.481, pulse-day 4.620 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | ORCHIDEE_code | A3 | hh | 0.134 [0.048, 0.193] | 17 | D single 0.047; reduction -0.087 [-0.141, -0.031]; median change annual -5.381, pulse-day 4.592 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | ORCHIDEE_paper | A3 | hh | 0.184 [0.113, 0.304] | 17 | D single 0.116; reduction -0.068 [-0.171, -0.006]; median change annual -4.138, pulse-day 2.619 g C m-2 | FALSE | FALSE | not met |
| US-Wkg | DALEC | none | daily | 0.137 [0.049, 0.230] | 17 | D single -0.151; reduction 0.013 [-0.200, 0.235]; median change annual -0.735, pulse-day 22.876 g C m-2 | FALSE | TRUE | not met |
| US-Whs | GISS_ENT | A3 | hh | 0.293 [-0.030, 0.364] | 10 | D single 0.015; reduction -0.278 [-0.278, 0.347]; median change annual -2.359, pulse-day 3.606 g C m-2 | FALSE | TRUE | not met |
| US-Whs | IBIS | A3 | hh | 0.290 [-0.155, 0.441] | 10 | D single 0.106; reduction -0.184 [-0.202, 0.226]; median change annual -1.563, pulse-day 1.963 g C m-2 | FALSE | TRUE | not met |
| US-Whs | ISBA_AGS | A3 | hh | 0.335 [0.223, 0.422] | 10 | D single -0.103; reduction -0.233 [-0.372, 0.154]; median change annual -6.907, pulse-day 6.888 g C m-2 | FALSE | FALSE | not met |
| US-Whs | ISBA_CC | A3 | hh | 0.288 [-0.046, 0.402] | 10 | D single 0.003; reduction -0.285 [-0.296, 0.432]; median change annual -2.163, pulse-day 4.001 g C m-2 | FALSE | TRUE | not met |
| US-Whs | JSBACH_CBALANCE | A3 | hh | 0.091 [-0.075, 0.165] | 10 | D single -0.109; reduction 0.018 [-0.151, 0.235]; median change annual -1.190, pulse-day 2.264 g C m-2 | FALSE | TRUE | not met |
| US-Whs | JULES_Q10 | A3 | hh | 0.218 [-0.030, 0.254] | 10 | D single -0.297; reduction 0.079 [-0.082, 0.610]; median change annual -6.708, pulse-day 8.586 g C m-2 | FALSE | TRUE | not met |
| US-Whs | JULES_RothC | A3 | hh | 0.218 [-0.090, 0.289] | 10 | D single -0.306; reduction 0.088 [-0.106, 0.623]; median change annual -6.414, pulse-day 8.455 g C m-2 | FALSE | TRUE | not met |
| US-Whs | LPJ | A3 | hh | 0.200 [-0.037, 0.276] | 10 | D single -0.290; reduction 0.090 [-0.040, 0.595]; median change annual -7.367, pulse-day 7.652 g C m-2 | FALSE | TRUE | not met |
| US-Whs | LPJ_GUESS | A3 | hh | 0.365 [-0.006, 0.502] | 10 | D single 0.159; reduction -0.206 [-0.219, 0.268]; median change annual -1.744, pulse-day 2.290 g C m-2 | FALSE | TRUE | not met |
| US-Whs | LPJmL4 | A3 | hh | 0.154 [-0.082, 0.249] | 10 | D single -0.200; reduction 0.046 [-0.097, 0.492]; median change annual -6.797, pulse-day 4.848 g C m-2 | FALSE | FALSE | not met |
| US-Whs | ORCHIDEE_code | A3 | hh | 0.212 [-0.015, 0.316] | 10 | D single -0.172; reduction -0.041 [-0.260, 0.448]; median change annual -6.432, pulse-day 4.905 g C m-2 | FALSE | FALSE | not met |
| US-Whs | ORCHIDEE_paper | A3 | hh | 0.356 [0.025, 0.494] | 10 | D single 0.096; reduction -0.260 [-0.284, 0.209]; median change annual -2.038, pulse-day 3.666 g C m-2 | FALSE | TRUE | not met |
| US-SRG | GISS_ENT | A3 | hh | 0.239 [0.024, 0.345] | 9 | D single 0.122; reduction -0.117 [-0.185, 0.015]; median change annual -5.451, pulse-day 3.715 g C m-2 | FALSE | FALSE | not met |
| US-SRG | IBIS | A3 | hh | 0.090 [-0.107, 0.182] | 9 | D single 0.073; reduction -0.017 [-0.059, 0.119]; median change annual -3.164, pulse-day 1.783 g C m-2 | FALSE | FALSE | not met |
| US-SRG | ISBA_AGS | A3 | hh | 0.373 [0.266, 0.426] | 9 | D single -0.107; reduction -0.266 [-0.400, -0.005]; median change annual -34.177, pulse-day 35.410 g C m-2 | FALSE | TRUE | not met |
| US-SRG | ISBA_CC | A3 | hh | 0.217 [0.035, 0.376] | 9 | D single 0.248; reduction 0.032 [-0.145, 0.096]; median change annual 0.848, pulse-day 0.698 g C m-2 | FALSE | FALSE | not met |
| US-SRG | JSBACH_CBALANCE | A3 | hh | 0.066 [-0.018, 0.125] | 9 | D single 0.008; reduction -0.057 [-0.058, 0.162]; median change annual -15.494, pulse-day -6.037 g C m-2 | FALSE | FALSE | not met |
| US-SRG | JULES_Q10 | A3 | hh | 0.190 [0.077, 0.349] | 9 | D single -0.078; reduction -0.112 [-0.309, 0.057]; median change annual -17.083, pulse-day 16.660 g C m-2 | FALSE | FALSE | not met |
| US-SRG | JULES_RothC | A3 | hh | 0.083 [-0.091, 0.239] | 9 | D single -0.029; reduction -0.054 [-0.230, 0.392]; median change annual -13.870, pulse-day 10.400 g C m-2 | FALSE | FALSE | not met |
| US-SRG | LPJ | A3 | hh | 0.208 [0.067, 0.297] | 9 | D single -0.220; reduction 0.012 [-0.195, 0.157]; median change annual -16.988, pulse-day 27.076 g C m-2 | FALSE | TRUE | not met |
| US-SRG | LPJ_GUESS | A3 | hh | 0.111 [-0.121, 0.169] | 9 | D single 0.090; reduction -0.020 [-0.048, 0.095]; median change annual -2.068, pulse-day 1.081 g C m-2 | FALSE | FALSE | not met |
| US-SRG | LPJmL4 | A3 | hh | 0.208 [0.064, 0.307] | 9 | D single -0.200; reduction -0.008 [-0.236, 0.138]; median change annual -16.882, pulse-day 25.201 g C m-2 | FALSE | TRUE | not met |
| US-SRG | ORCHIDEE_code | A3 | hh | 0.151 [0.057, 0.316] | 9 | D single -0.037; reduction -0.115 [-0.231, 0.025]; median change annual -13.138, pulse-day 13.819 g C m-2 | FALSE | TRUE | not met |
| US-SRG | ORCHIDEE_paper | A3 | hh | 0.260 [-0.012, 0.564] | 9 | D single 0.304; reduction 0.044 [-0.265, 0.165]; median change annual 4.051, pulse-day 2.217 g C m-2 | FALSE | FALSE | not met |
| US-SRM | GISS_ENT | A3 | hh | 0.102 [0.035, 0.158] | 20 | D single 0.091; reduction -0.011 [-0.066, 0.014]; median change annual -1.898, pulse-day 1.884 g C m-2 | FALSE | FALSE | not met |
| US-SRM | IBIS | A3 | hh | -0.021 [-0.090, 0.043] | 20 | D single -0.005; reduction -0.016 [-0.018, 0.017]; median change annual 0.403, pulse-day -0.284 g C m-2 | FALSE | FALSE | not met |
| US-SRM | ISBA_AGS | A3 | hh | 0.166 [0.129, 0.222] | 20 | D single -0.083; reduction -0.083 [-0.195, 0.110]; median change annual -16.750, pulse-day 14.490 g C m-2 | FALSE | FALSE | not met |
| US-SRM | ISBA_CC | A3 | hh | 0.085 [0.039, 0.166] | 20 | D single 0.193; reduction 0.108 [0.088, 0.133]; median change annual 7.435, pulse-day -2.438 g C m-2 | TRUE | FALSE | not met |
| US-SRM | JSBACH_CBALANCE | A3 | hh | -0.083 [-0.170, 0.076] | 20 | D single 0.012; reduction -0.070 [-0.131, 0.119]; median change annual 8.430, pulse-day -4.770 g C m-2 | FALSE | FALSE | not met |
| US-SRM | JULES_Q10 | A3 | hh | 0.003 [-0.063, 0.048] | 20 | D single -0.054; reduction 0.051 [-0.042, 0.095]; median change annual -4.564, pulse-day 3.968 g C m-2 | FALSE | FALSE | not met |
| US-SRM | JULES_RothC | A3 | hh | 0.019 [-0.052, 0.103] | 20 | D single -0.073; reduction 0.054 [-0.082, 0.117]; median change annual -5.924, pulse-day 5.489 g C m-2 | FALSE | FALSE | not met |
| US-SRM | LPJ | A3 | hh | 0.045 [-0.050, 0.090] | 20 | D single -0.129; reduction 0.085 [0.001, 0.346]; median change annual -9.851, pulse-day 12.987 g C m-2 | TRUE | TRUE | met |
| US-SRM | LPJ_GUESS | A3 | hh | 0.045 [-0.028, 0.101] | 20 | D single 0.012; reduction -0.033 [-0.041, 0.077]; median change annual -2.539, pulse-day 2.715 g C m-2 | FALSE | TRUE | not met |
| US-SRM | LPJmL4 | A3 | hh | 0.037 [-0.051, 0.117] | 20 | D single -0.208; reduction 0.171 [0.015, 0.443]; median change annual -10.592, pulse-day 18.407 g C m-2 | TRUE | TRUE | met |
| US-SRM | ORCHIDEE_code | A3 | hh | 0.041 [-0.060, 0.097] | 20 | D single 0.017; reduction -0.024 [-0.040, 0.053]; median change annual -2.545, pulse-day 1.983 g C m-2 | FALSE | FALSE | not met |
| US-SRM | ORCHIDEE_paper | A3 | hh | 0.163 [0.108, 0.270] | 20 | D single 0.242; reduction 0.079 [0.022, 0.134]; median change annual 5.194, pulse-day 0.597 g C m-2 | TRUE | FALSE | not met |

### 10. D by season, P5 models, P5 days

| site_id | form | Season-weighted | Winter | Spring | Summer | Whole year |
|---|---|---|---|---|---|---|
| US-Wkg | P5 Mean | 0.056 [-0.097, 0.102] | 0.050 [-0.056, 0.307] | -0.461 [-0.702, -0.002] | 0.072 [-0.092, 0.138] | -0.206 [-0.718, -0.119] |
| US-Wkg | P5 P-NP | 0.157 [-0.005, 0.239] | 0.768 [0.659, 1.541] | 0.010 [-0.144, 0.472] | 0.136 [0.078, 0.215] | 0.048 [-0.207, 0.115] |
| US-Wkg | P5 Threshold | 0.118 [-0.020, 0.140] | 0.166 [0.015, 0.554] | -0.262 [-0.391, 0.047] | 0.123 [-0.026, 0.142] | -0.115 [-0.499, -0.029] |
| US-Whs | P5 Mean | -0.095 [-0.336, 0.030] | -0.303 [-1.315, 0.440] | -0.096 [-2.776, 0.021] | -0.041 [-0.270, 0.033] | -0.686 [-1.180, -0.087] |
| US-Whs | P5 P-NP | 0.170 [-0.000, 0.235] | 0.817 [0.143, 1.687] | 0.233 [-0.991, 0.405] | 0.167 [-0.082, 0.238] | -0.076 [-0.287, 0.162] |
| US-Whs | P5 Threshold | 0.027 [-0.199, 0.124] | 0.232 [-0.562, 0.880] | 0.054 [-1.926, 0.123] | 0.044 [-0.214, 0.142] | -0.247 [-0.637, -0.018] |
| US-SRG | P5 Mean | 0.033 [-0.193, 0.122] | 0.090 [-0.356, 0.426] | -0.067 [-0.518, -0.025] | 0.031 [-0.252, 0.095] | -0.091 [-0.409, 0.071] |
| US-SRG | P5 P-NP | 0.119 [-0.141, 0.301] | 0.439 [0.307, 0.996] | 0.167 [-0.008, 0.339] | 0.055 [-0.219, 0.147] | -0.004 [-0.092, 0.281] |
| US-SRG | P5 Threshold | 0.061 [-0.058, 0.194] | 0.077 [-0.277, 0.542] | 0.013 [-0.300, 0.122] | 0.047 [-0.115, 0.099] | -0.093 [-0.270, 0.259] |
| US-SRM | P5 Mean | -0.011 [-0.183, 0.065] | -0.109 [-0.247, 0.210] | -0.030 [-0.149, 0.091] | -0.049 [-0.169, 0.056] | -0.120 [-0.237, -0.060] |
| US-SRM | P5 P-NP | 0.028 [-0.061, 0.106] | 0.199 [0.068, 0.569] | 0.155 [-0.008, 0.417] | -0.017 [-0.142, 0.060] | 0.012 [-0.061, 0.047] |
| US-SRM | P5 Threshold | -0.029 [-0.189, 0.060] | 0.011 [-0.166, 0.375] | -0.081 [-0.194, 0.061] | -0.045 [-0.166, 0.062] | -0.096 [-0.208, -0.049] |

Season cells and weights (w = season share of observed pulse-day Reco over all test years; P5 days):

| Site | Test years | Season cells | Dropped, < 10 pulse days | Dropped, other | Years with < 10 pulse days (whole year) | w Winter | w Spring | w Summer |
|---|---|---|---|---|---|---|---|---|
| US-Wkg | 17 | 51 | 10 | 0 | 0 | 0.040 | 0.064 | 0.896 |
| US-Whs | 10 | 30 | 5 | 0 | 0 | 0.037 | 0.051 | 0.912 |
| US-SRG | 9 | 26 | 2 | 0 | 0 | 0.079 | 0.088 | 0.833 |
| US-SRM | 20 | 60 | 3 | 0 | 0 | 0.094 | 0.092 | 0.814 |

### 11. Sensitivity (not used for the criteria)

#### 11a. Threshold model's own classes (H >= fold cutoff = high class), held-out, P5 days

| site_id | form | D_season_weighted | D_year | B high class | B low class |
|---|---|---|---|---|---|
| US-Wkg | P5 Mean | 0.049 [-0.075, 0.119] | -0.086 [-0.203, 0.127] | -0.066 [-0.112, 0.137] | 0.074 [-0.120, 0.304] |
| US-Wkg | P5 P-NP | 0.057 [-0.100, 0.154] | 0.049 [-0.101, 0.162] | -0.019 [-0.094, 0.100] | -0.024 [-0.150, 0.177] |
| US-Wkg | P5 Threshold | 0.024 [-0.022, 0.190] | 0.060 [-0.103, 0.167] | -0.035 [-0.086, 0.123] | 0.018 [-0.137, 0.219] |
| US-Whs | P5 Mean | -0.019 [-0.146, 0.178] | -0.333 [-0.666, -0.024] | -0.065 [-0.089, 0.067] | 0.205 [0.019, 0.646] |
| US-Whs | P5 P-NP | 0.039 [-0.082, 0.191] | -0.105 [-0.384, 0.047] | -0.019 [-0.070, 0.077] | 0.058 [-0.060, 0.392] |
| US-Whs | P5 Threshold | 0.055 [-0.111, 0.271] | -0.038 [-0.413, 0.051] | -0.033 [-0.064, 0.115] | 0.025 [-0.084, 0.439] |
| US-SRG | P5 Mean | 0.158 [0.071, 0.209] | 0.036 [-0.244, 0.152] | 0.112 [-0.114, 0.268] | 0.012 [-0.214, 0.268] |
| US-SRG | P5 P-NP | 0.146 [0.064, 0.217] | 0.057 [-0.059, 0.214] | 0.058 [-0.101, 0.288] | -0.044 [-0.174, 0.121] |
| US-SRG | P5 Threshold | 0.122 [0.072, 0.267] | 0.114 [-0.024, 0.158] | 0.147 [-0.093, 0.302] | -0.025 [-0.220, 0.144] |
| US-SRM | P5 Mean | -0.001 [-0.053, 0.038] | -0.058 [-0.082, 0.045] | 0.005 [-0.067, 0.114] | 0.080 [-0.080, 0.132] |
| US-SRM | P5 P-NP | 0.016 [-0.060, 0.080] | 0.004 [-0.057, 0.059] | 0.037 [-0.060, 0.131] | 0.037 [-0.064, 0.116] |
| US-SRM | P5 Threshold | 0.038 [-0.011, 0.085] | 0.023 [-0.041, 0.075] | 0.041 [-0.026, 0.149] | 0.025 [-0.064, 0.130] |

#### 11b. In-sample (full-period fits), rain-pulse classes, P5 days

| site_id | form | D_season_weighted | D_year | B high class | B low class |
|---|---|---|---|---|---|
| US-Wkg | P5 Mean | 0.053 [-0.085, 0.108] | -0.207 [-0.703, -0.115] | -0.068 [-0.124, 0.110] | 0.125 [-0.023, 0.628] |
| US-Wkg | P5 P-NP | 0.168 [0.008, 0.239] | 0.052 [-0.189, 0.106] | -0.016 [-0.072, 0.115] | -0.105 [-0.156, 0.244] |
| US-Wkg | P5 Threshold | 0.102 [-0.023, 0.138] | -0.104 [-0.458, -0.033] | -0.057 [-0.112, 0.112] | 0.020 [-0.045, 0.408] |
| US-Whs | P5 Mean | -0.084 [-0.321, 0.021] | -0.671 [-1.094, -0.086] | -0.089 [-0.131, 0.020] | 0.582 [0.088, 1.082] |
| US-Whs | P5 P-NP | 0.144 [0.035, 0.235] | -0.076 [-0.272, 0.124] | -0.010 [-0.040, 0.084] | 0.071 [-0.110, 0.364] |
| US-Whs | P5 Threshold | 0.035 [-0.158, 0.117] | -0.249 [-0.570, -0.033] | -0.065 [-0.095, 0.033] | 0.174 [0.015, 0.637] |
| US-SRG | P5 Mean | 0.042 [-0.180, 0.107] | -0.104 [-0.402, -0.018] | 0.071 [-0.145, 0.164] | 0.141 [-0.086, 0.407] |
| US-SRG | P5 P-NP | 0.113 [-0.110, 0.253] | 0.011 [-0.041, 0.223] | 0.089 [-0.100, 0.280] | -0.021 [-0.184, 0.170] |
| US-SRG | P5 Threshold | 0.055 [-0.062, 0.181] | -0.112 [-0.256, 0.153] | 0.092 [-0.133, 0.194] | 0.109 [-0.061, 0.272] |
| US-SRM | P5 Mean | -0.012 [-0.177, 0.059] | -0.119 [-0.235, -0.060] | 0.016 [-0.116, 0.076] | 0.149 [-0.042, 0.251] |
| US-SRM | P5 P-NP | 0.029 [-0.060, 0.097] | 0.006 [-0.055, 0.046] | 0.037 [-0.069, 0.120] | 0.031 [-0.085, 0.108] |
| US-SRM | P5 Threshold | -0.024 [-0.184, 0.041] | -0.102 [-0.195, -0.048] | -0.002 [-0.104, 0.094] | 0.132 [-0.051, 0.179] |

#### 11c. P5 models scored on the P6 days (the day set of the P6 forms), held-out

| Site | Model | D season-weighted [95% CI] | Years |
|---|---|---|---|
| US-Wkg | P5 Mean | 0.056 [-0.097, 0.102] | 17 |
| US-Wkg | P5 P-NP | 0.157 [-0.005, 0.239] | 17 |
| US-Wkg | P5 Threshold | 0.118 [-0.020, 0.140] | 17 |
| US-Whs | P5 Mean | -0.095 [-0.323, 0.030] | 10 |
| US-Whs | P5 P-NP | 0.171 [-0.002, 0.236] | 10 |
| US-Whs | P5 Threshold | 0.027 [-0.198, 0.124] | 10 |
| US-SRG | P5 Mean | 0.033 [-0.193, 0.122] | 9 |
| US-SRG | P5 P-NP | 0.119 [-0.141, 0.301] | 9 |
| US-SRG | P5 Threshold | 0.061 [-0.058, 0.194] | 9 |
| US-SRM | P5 Mean | -0.011 [-0.183, 0.065] | 20 |
| US-SRM | P5 P-NP | 0.028 [-0.061, 0.106] | 20 |
| US-SRM | P5 Threshold | -0.029 [-0.189, 0.060] | 20 |

### 12. Figures

- `figures/fig_bias_by_class.png`: B on non-pulse (x) vs pulse (y) days, whole test year, every model, with CIs and the 1:1 line.
- `figures/fig_D_by_model.png`: season-weighted D with CIs, P5 models then P6 forms, by anchor set and mode.
- `figures/fig_D_by_season.png`: D per season, whole year and season-weighted, P5 Mean, P-NP and threshold.
- `figures/fig_pulse_deficit_annual.png`: summed pulse-day residual (g C m-2) by test year, P5 Mean and P-NP.

![](figures/fig_bias_by_class.png)

![](figures/fig_D_by_model.png)

![](figures/fig_D_by_season.png)

![](figures/fig_pulse_deficit_annual.png)

### 13. Checks

P5 P-NP rerun against P5 (tolerance 1e-6; `params_check.csv`):

| site_id | check | n | max_abs_diff | pass |
|---|---|---|---|---|
| US-Wkg | fold RMSE, Mean | 17 | 0.000 | TRUE |
| US-Wkg | fold RMSE, P-NP switch | 17 | 0.000 | TRUE |
| US-Wkg | full-period n | 3 | 0.000 | TRUE |
| US-Wkg | held-out prediction, Mean (max abs diff) | 1 | 0.000 | TRUE |
| US-Wkg | held-out prediction, P-NP (max abs diff) | 1 | 0.000 | TRUE |
| US-Whs | fold RMSE, Mean | 10 | 0.000 | TRUE |
| US-Whs | fold RMSE, P-NP switch | 10 | 0.000 | TRUE |
| US-Whs | full-period n | 3 | 0.000 | TRUE |
| US-Whs | held-out prediction, Mean (max abs diff) | 1 | 0.000 | TRUE |
| US-Whs | held-out prediction, P-NP (max abs diff) | 1 | 0.000 | TRUE |
| US-SRG | fold RMSE, Mean | 9 | 0.000 | TRUE |
| US-SRG | fold RMSE, P-NP switch | 9 | 0.000 | TRUE |
| US-SRG | full-period n | 3 | 0.000 | TRUE |
| US-SRG | held-out prediction, Mean (max abs diff) | 1 | 0.000 | TRUE |
| US-SRG | held-out prediction, P-NP (max abs diff) | 1 | 0.000 | TRUE |
| US-SRM | fold RMSE, Mean | 20 | 0.000 | TRUE |
| US-SRM | fold RMSE, P-NP switch | 20 | 0.000 | TRUE |
| US-SRM | full-period n | 3 | 0.000 | TRUE |
| US-SRM | held-out prediction, Mean (max abs diff) | 1 | 0.000 | TRUE |
| US-SRM | held-out prediction, P-NP (max abs diff) | 1 | 0.000 | TRUE |

P7 annual residuals of the P5 models against `out/P5_oos/partA/site_year_metrics.csv` (`report_check.csv`):

| site_id | pred_type | check | n_rows | max_abs_diff | pass |
|---|---|---|---|---|---|
| US-SRG | held-out | annual residual (g C m-2), P5 models, vs out/P5_oos/partA/site_year_metrics.csv | 27 | 0.000 | TRUE |
| US-SRG | in-sample | annual residual (g C m-2), P5 models, vs out/P5_oos/partA/site_year_metrics.csv | 27 | 0.000 | TRUE |
| US-SRM | held-out | annual residual (g C m-2), P5 models, vs out/P5_oos/partA/site_year_metrics.csv | 60 | 0.000 | TRUE |
| US-SRM | in-sample | annual residual (g C m-2), P5 models, vs out/P5_oos/partA/site_year_metrics.csv | 60 | 0.000 | TRUE |
| US-Whs | held-out | annual residual (g C m-2), P5 models, vs out/P5_oos/partA/site_year_metrics.csv | 30 | 0.000 | TRUE |
| US-Whs | in-sample | annual residual (g C m-2), P5 models, vs out/P5_oos/partA/site_year_metrics.csv | 30 | 0.000 | TRUE |
| US-Wkg | held-out | annual residual (g C m-2), P5 models, vs out/P5_oos/partA/site_year_metrics.csv | 51 | 0.000 | TRUE |
| US-Wkg | in-sample | annual residual (g C m-2), P5 models, vs out/P5_oos/partA/site_year_metrics.csv | 51 | 0.000 | TRUE |

### 14. Unattended choices made during the run (in addition to section 2)

- The fold parameters were collected by running only the vendored 07b script (P-NP) and the P5 P-NP fold loop; the 07 threshold script was not rerun (P3 and the threshold sensitivity use the saved P5 predictions and fold cutoffs).
- The in-sample threshold classes use the full-period cutoff of P4 primary (`out/P4_fits/primary/cutoffs.csv`, 'full data'), the run whose in-sample predictions P5 kept.
- `bias_by_class.csv` also holds class 'all' (every fitted day) rows: the annual residual used in the P5 test.
- Variants in the P6 files with driver 'daily' (US-Wkg A1 forms and DALEC) are reported under 'not as published' and in `contrast_D.csv`, and left out of the figures.
- The judgement calls in section 2 are also in `logs/unknown_log.csv` (script key `R/21_p7_metrics.R`).
