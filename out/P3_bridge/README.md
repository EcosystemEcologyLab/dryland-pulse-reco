# P3 report: vendored model code, US-Wkg daily driver checks and the Kendall bridge test (2026-12-17 UTC)

Prompts:
- `logs/prompts/2026-12-16_P3-bridge.md`, steps 1–5;
- `logs/prompts/2026-12-16_P3-continued.md`, the PI decision that replaces the step 1 provenance gate.

Step 0 (rule updates) was done in the first P3 run (section 7). This report gives results only. No
daily or half-hourly values are in `out/`.

## Status

| Prompt step | Status |
|---|---|
| 0. Rule updates; Rule 3 rebuild | Done in the first P3 run (section 7) |
| 1. Vendored model code (Rule 13) | **Done.** 6 files in `R/vendor/`, byte-identical to the tag |
| 2. Bridge step 1 test | **PASS.** 13 of 13 frozen outputs reproduced; largest difference **0** (tolerance 1e-8) |
| 3. Daily driver checks, US-Wkg 2013–2020 | **Done.** Every compared day is within tolerance |
| 4. Bridge steps 2a, 2b, 3 | **Done.** No parameter is at a bound in any step |
| 5. Report | This file |

**Provenance gate:**
- **What it found:** the first P3 run stopped at this gate. The `.meta.json` files at the tag name
  `96834a4` and `70688e6`, not the tag commit (section 6).
- **PI decision:** the PI accepted the Fsoil `out/derived` files as the frozen outputs of the tag,
  together with the on-disk `years_sum1_DM.csv`, identified by its sha256.
- **sha256 check:** verified again at the start of this run (`7d47365a…53d6`, match). Every script
  that reads the file checks it first and stops on a mismatch (`frozen_ys1_path()` in
  `R/fsoil_adapter.R`). The unknown-log entry is marked ANSWERED.

## 1. What changed at each step

All steps use US-Wkg, the frozen daily rows inside 2013-01-01 to 2020-12-31 (2,921 days,
2013-01-01 to 2020-12-30), and the vendored Fsoil code unchanged.

- **H** is the frozen `meanH` in every step, with the frozen `H_ref` and scaling.
- **Primary analysis settings:** NT RECO, VUT, `P_F` pulses.
- **Rule 3 (amended):** RECO, GPP and rain use all days, gap-filled values included.

**Steps:**
- **Step 1:** the frozen Fsoil inputs, run with the vendored code.
- **Step 2a:** `meanRECO` is replaced by FLUXNET `RECO_NT_VUT`, the daily mean of `RECO_NT_VUT_REF`.
  - The fitted days are unchanged (2,893).
  - The mean Reco on fitted days rises from 0.814 to 0.833 µmol m⁻² s⁻¹.
- **Step 2b:** 2a, plus `meanGPP` replaced by FLUXNET `GPP_NT_VUT`.
  - The mean GPP on fitted days falls from 0.931 to 0.835; GPPmax goes from 6.136 to 6.200.
  - 19 more days are fitted (2,912 in all: 2 in 2013, 2 in 2016, 15 in 2019). On these days the
    site-supplied GPP is missing, so they were not fitted in 2a, and FLUXNET has a value.
  - Pulse days fitted: 1,123 → 1,131.
- **Step 3:** 2b, plus FLUXNET soil temperature (`TS_F_MDS_1`, 5 cm, mean of QC = 0 half-hours,
  at least 24) and `P_F` rain. Pulses are recomputed from `P_F` by the vendored pulse definition.
  - Every driver except H now comes from FLUXNET.
  - The pulse labels are identical to the frozen ones (section 4).
  - Temperature differs from the frozen series by at most 0.021 °C on one day, and by at most
    1.04e-4 °C otherwise.
  - The results match step 2b closely:
    - RMSE, R², MBE and CV RMSE within 1e-7;
    - AIC within 0.0011;
    - parameters within 5e-7;
    - pulse shares within 3e-5 percentage points.

    The cutoff and fold choices are identical.

**Rows before 2013:** the frozen file also has one row on 2012-12-31. It is dropped in every step
(SESSION_LOG plan change, P3 continued).
- **Step 1:** it enters no fit, CV fold or pulse share (its `meanST5` and `meanGPP` are missing).
  Step 1 on the 2013–2020 rows reproduces the frozen outputs to within 2.3e-13 (checked in `R/11`).
- **Step 3:** with FLUXNET temperature the row would enter as a one-day 2012 CV fold. A trial run
  that kept it lowered the step 3 CV RMSE by 0.015–0.021 through that fold alone.
- **2020-12-31:** this day is not in the frozen rows, so it is in no step.

## 2. Step-by-step results

`bridge_metrics.csv`.
- **R²** is the Nash–Sutcliffe form used by Fsoil.
- **MBE** is predicted minus observed. Units are µmol m⁻² s⁻¹.
- **AIC** is the least-squares AIC: k = 4 for the Mean model; on the switch RSS, k = 8 for P-NP
  and k = 9 for the threshold switch (2 × 4 parameters plus the cutoff), the Fsoil R/14 convention.
- **CV RMSE** is the mean of the leave-one-year-out fold RMSEs. It is nested for the threshold
  switch: the cutoff is reselected inside each fold.
- **Cutoff** is the H cutoff selected on all days, with the days below and above it.

| Step | Model | N | RMSE | R² | MBE | AIC | CV RMSE | Cutoff (H) | ΔRMSE vs 1 | ΔCV RMSE vs 1 | ΔAIC vs 1 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | Mean | 2893 | 0.3137 | 0.8077 | 0.0105 | -6699.3 | 0.3138 |  | +0.0000 | +0.0000 | +0.0 |
| 1 | P-NP switch | 2893 | 0.2995 | 0.8247 | 0.0045 | -6959.9 | 0.3080 |  | +0.0000 | +0.0000 | +0.0 |
| 1 | Threshold switch | 2893 | 0.2991 | 0.8252 | 0.0070 | -6965.2 | 0.3180 | 0.47 (1908/985) | +0.0000 | +0.0000 | +0.0 |
| 2a | Mean | 2893 | 0.3456 | 0.8209 | 0.0199 | -6139.7 | 0.3426 |  | +0.0319 | +0.0288 | +559.7 |
| 2a | P-NP switch | 2893 | 0.3222 | 0.8444 | 0.0075 | -6537.9 | 0.3286 |  | +0.0227 | +0.0206 | +422.0 |
| 2a | Threshold switch | 2893 | 0.3264 | 0.8402 | 0.0153 | -6459.9 | 0.3498 | 0.57 (2153/740) | +0.0273 | +0.0318 | +505.3 |
| 2b | Mean | 2912 | 0.3114 | 0.8538 | 0.0175 | -6786.3 | 0.3128 |  | -0.0023 | -0.0010 | -86.9 |
| 2b | P-NP switch | 2912 | 0.2877 | 0.8752 | 0.0071 | -7239.5 | 0.2959 |  | -0.0118 | -0.0121 | -279.6 |
| 2b | Threshold switch | 2912 | 0.2937 | 0.8700 | 0.0135 | -7117.6 | 0.3082 | 0.53 (2068/844) | -0.0054 | -0.0098 | -152.4 |
| 3 | Mean | 2912 | 0.3114 | 0.8538 | 0.0175 | -6786.3 | 0.3128 |  | -0.0023 | -0.0010 | -86.9 |
| 3 | P-NP switch | 2912 | 0.2877 | 0.8752 | 0.0071 | -7239.5 | 0.2959 |  | -0.0118 | -0.0121 | -279.6 |
| 3 | Threshold switch | 2912 | 0.2937 | 0.8700 | 0.0135 | -7117.6 | 0.3082 | 0.53 (2068/844) | -0.0054 | -0.0098 | -152.4 |

**Threshold cutoff:** selected on all data, and in each nested-CV fold, by held-out year
(`bridge_cutoff_folds.csv`).

| Step | Full-data cutoff | 2013 | 2014 | 2015 | 2016 | 2017 | 2018 | 2019 | 2020 |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 0.47 | 0.68 | 0.68 | 0.68 | 0.45 | 0.43 | 0.47 | 0.47 | 0.47 |
| 2a | 0.57 | 0.23 | 0.57 | 0.56 | 0.55 | 0.10 | 0.55 | 0.59 | 0.12 |
| 2b | 0.53 | 0.53 | 0.57 | 0.56 | 0.55 | 0.12 | 0.53 | 0.53 | 0.53 |
| 3 | 0.53 | 0.53 | 0.57 | 0.56 | 0.55 | 0.12 | 0.53 | 0.53 | 0.53 |

**Fold test RMSE by held-out year** (same file; the P-NP and Mean folds use the same days).

| Step | Year | Threshold fold test RMSE | P-NP fold test RMSE | Mean fold test RMSE | Test days |
|---|---|---|---|---|---|
| 1 | 2013 | 0.2790 | 0.2858 | 0.2876 | 363 |
| 1 | 2014 | 0.3335 | 0.2931 | 0.3148 | 363 |
| 1 | 2015 | 0.4128 | 0.4021 | 0.4328 | 364 |
| 1 | 2016 | 0.3253 | 0.3124 | 0.3297 | 363 |
| 1 | 2017 | 0.3902 | 0.3386 | 0.3782 | 363 |
| 1 | 2018 | 0.2691 | 0.2915 | 0.2839 | 362 |
| 1 | 2019 | 0.2889 | 0.2845 | 0.2680 | 350 |
| 1 | 2020 | 0.2448 | 0.2563 | 0.2154 | 365 |
| 2a | 2013 | 0.2770 | 0.2773 | 0.2821 | 363 |
| 2a | 2014 | 0.3453 | 0.3045 | 0.3431 | 363 |
| 2a | 2015 | 0.3983 | 0.3872 | 0.4086 | 364 |
| 2a | 2016 | 0.3808 | 0.3415 | 0.3627 | 363 |
| 2a | 2017 | 0.4875 | 0.4612 | 0.5227 | 363 |
| 2a | 2018 | 0.3305 | 0.3052 | 0.3434 | 362 |
| 2a | 2019 | 0.2882 | 0.2804 | 0.2679 | 350 |
| 2a | 2020 | 0.2904 | 0.2716 | 0.2102 | 365 |
| 2b | 2013 | 0.2446 | 0.2554 | 0.2627 | 365 |
| 2b | 2014 | 0.3220 | 0.2837 | 0.3176 | 363 |
| 2b | 2015 | 0.3634 | 0.3521 | 0.3766 | 364 |
| 2b | 2016 | 0.3384 | 0.3064 | 0.3290 | 365 |
| 2b | 2017 | 0.4248 | 0.3968 | 0.4608 | 363 |
| 2b | 2018 | 0.2710 | 0.2599 | 0.2960 | 362 |
| 2b | 2019 | 0.2667 | 0.2572 | 0.2429 | 365 |
| 2b | 2020 | 0.2342 | 0.2556 | 0.2165 | 365 |
| 3 | 2013 | 0.2446 | 0.2554 | 0.2627 | 365 |
| 3 | 2014 | 0.3220 | 0.2837 | 0.3176 | 363 |
| 3 | 2015 | 0.3634 | 0.3521 | 0.3766 | 364 |
| 3 | 2016 | 0.3384 | 0.3064 | 0.3290 | 365 |
| 3 | 2017 | 0.4248 | 0.3968 | 0.4608 | 363 |
| 3 | 2018 | 0.2710 | 0.2599 | 0.2960 | 362 |
| 3 | 2019 | 0.2667 | 0.2572 | 0.2429 | 365 |
| 3 | 2020 | 0.2342 | 0.2556 | 0.2165 | 365 |

## 3. Parameters

`bridge_params.csv`. The model is Reco = Fref · ((GPP/GPPmax + n)/(1 + n)) · Xr^a · exp(b4·T),
with Xr = max(H, 0.01)/H_ref.
- **Bounds:** Fref [0, 10], a [0, 3], b4 [0, 0.2], n [1e-4, ∞).
- **Fitting:** 20-start multistart fits, vendored.
- **At a bound:** **no parameter is at a bound in any step.** The vendored code raised no
  at-bound warning.

| Step | Model | Days | Fref (SE) | a (SE) | b4 (SE) | n (SE) | At a bound |
|---|---|---|---|---|---|---|---|
| 1 | Mean (all days) | 2893 | 0.5619 (0.0239) | 0.3769 (0.0115) | 0.0572 (0.0013) | 0.4946 (0.0219) | none |
| 1 | Threshold Below (H < 0.47) | 1908 | 0.8831 (0.0408) | 0.2830 (0.0178) | 0.0507 (0.0015) | 0.2229 (0.0124) | none |
| 1 | Threshold Above (H >= 0.47) | 985 | 0.3672 (0.0275) | 0.4501 (0.0415) | 0.0668 (0.0022) | 0.8793 (0.0659) | none |
| 1 | P-NP NonPulse | 1770 | 0.9038 (0.0428) | 0.2287 (0.0169) | 0.0473 (0.0017) | 0.2042 (0.0104) | none |
| 1 | P-NP Pulse | 1123 | 0.7595 (0.0547) | 0.1993 (0.0254) | 0.0492 (0.0022) | 0.5593 (0.0366) | none |
| 2a | Mean (all days) | 2893 | 0.7700 (0.0354) | 0.3469 (0.0128) | 0.0526 (0.0015) | 0.3073 (0.0136) | none |
| 2a | Threshold Below (H < 0.57) | 2153 | 1.0035 (0.0468) | 0.3662 (0.0175) | 0.0488 (0.0015) | 0.2006 (0.0107) | none |
| 2a | Threshold Above (H >= 0.57) | 740 | 0.4930 (0.0496) | 0.3068 (0.0627) | 0.0650 (0.0028) | 0.6192 (0.0497) | none |
| 2a | P-NP NonPulse | 1770 | 1.0107 (0.0559) | 0.4075 (0.0207) | 0.0530 (0.0020) | 0.1476 (0.0085) | none |
| 2a | P-NP Pulse | 1123 | 1.0083 (0.0725) | 0.1301 (0.0249) | 0.0462 (0.0023) | 0.3665 (0.0223) | none |
| 2b | Mean (all days) | 2912 | 0.8843 (0.0355) | 0.2978 (0.0115) | 0.0503 (0.0013) | 0.2681 (0.0097) | none |
| 2b | Threshold Below (H < 0.53) | 2068 | 1.0343 (0.0415) | 0.3445 (0.0165) | 0.0495 (0.0014) | 0.1990 (0.0085) | none |
| 2b | Threshold Above (H >= 0.53) | 844 | 0.6558 (0.0545) | 0.2223 (0.0483) | 0.0593 (0.0024) | 0.4742 (0.0299) | none |
| 2b | P-NP NonPulse | 1781 | 1.0851 (0.0502) | 0.3360 (0.0185) | 0.0500 (0.0017) | 0.1550 (0.0066) | none |
| 2b | P-NP Pulse | 1131 | 1.1222 (0.0708) | 0.0964 (0.0223) | 0.0446 (0.0020) | 0.3348 (0.0167) | none |
| 3 | Mean (all days) | 2912 | 0.8843 (0.0355) | 0.2978 (0.0115) | 0.0503 (0.0013) | 0.2681 (0.0097) | none |
| 3 | Threshold Below (H < 0.53) | 2068 | 1.0343 (0.0415) | 0.3445 (0.0165) | 0.0495 (0.0014) | 0.1990 (0.0085) | none |
| 3 | Threshold Above (H >= 0.53) | 844 | 0.6558 (0.0545) | 0.2223 (0.0483) | 0.0593 (0.0024) | 0.4742 (0.0299) | none |
| 3 | P-NP NonPulse | 1781 | 1.0851 (0.0502) | 0.3360 (0.0185) | 0.0500 (0.0017) | 0.1550 (0.0066) | none |
| 3 | P-NP Pulse | 1131 | 1.1222 (0.0708) | 0.0964 (0.0223) | 0.0446 (0.0020) | 0.3348 (0.0167) | none |

## 4. Pulse share

Pulse day: `max_pulse_duration > 0`, the Fsoil rainfall-event windows.

**Observed share:**
- From the vendored R/116 excerpt (`obs_fracs`): days with valid Reco, 2013–2020.
- The pooled share ratio and its year-block bootstrap 95% CI come from the vendored R/19.

**Predicted share:**
- From the vendored R/116 `compute_fracs`: model-predicted Reco on days with a prediction.
- Fsoil wrote these only into Fig. 9, so there is no frozen table to compare against.

Values are the mean over the 8 years (`bridge_pulse_share.csv`).

| Step | Pulse share of days (%) | Observed pulse share of Reco (%) | Mean predicted (%) | P-NP predicted (%) | Threshold predicted (%) | Pooled observed share ratio (95% CI) |
|---|---|---|---|---|---|---|
| 1 | 38.8 | 62.9 | 59.9 | 63.3 | 60.5 | 1.639 (1.446–1.865) |
| 2a | 38.8 | 65.1 | 61.4 | 65.4 | 62.7 | 1.688 (1.455–1.961) |
| 2b | 38.8 | 65.1 | 61.1 | 65.3 | 62.6 | 1.688 (1.455–1.961) |
| 3 | 38.8 | 65.1 | 61.1 | 65.3 | 62.6 | 1.688 (1.455–1.961) |

By year:

| Step | Year | Pulse days (%) | Observed (%) | Mean (%) | P-NP (%) | Threshold (%) |
|---|---|---|---|---|---|---|
| 1 | 2013 | 32.2 | 60.3 | 59.4 | 63.5 | 61.6 |
| 1 | 2014 | 38.1 | 73.6 | 68.2 | 71.8 | 70.0 |
| 1 | 2015 | 48.5 | 67.9 | 65.2 | 68.0 | 65.6 |
| 1 | 2016 | 37.5 | 67.7 | 62.4 | 66.3 | 64.2 |
| 1 | 2017 | 27.1 | 60.4 | 56.4 | 58.5 | 55.9 |
| 1 | 2018 | 46.6 | 71.6 | 68.4 | 71.9 | 69.4 |
| 1 | 2019 | 52.0 | 63.6 | 62.2 | 64.9 | 61.6 |
| 1 | 2020 | 28.5 | 38.0 | 37.0 | 41.7 | 36.0 |
| 2a | 2013 | 32.1 | 66.9 | 61.0 | 67.2 | 64.1 |
| 2a | 2014 | 38.1 | 82.3 | 70.6 | 75.7 | 72.7 |
| 2a | 2015 | 48.5 | 67.9 | 66.4 | 69.1 | 67.6 |
| 2a | 2016 | 37.4 | 67.3 | 65.0 | 69.1 | 66.8 |
| 2a | 2017 | 27.1 | 61.0 | 59.3 | 62.6 | 59.4 |
| 2a | 2018 | 46.6 | 74.9 | 69.7 | 73.6 | 71.4 |
| 2a | 2019 | 52.1 | 61.2 | 62.8 | 64.5 | 62.6 |
| 2a | 2020 | 28.5 | 39.2 | 36.1 | 41.4 | 36.7 |
| 2b | 2013 | 32.1 | 66.9 | 61.3 | 67.8 | 64.6 |
| 2b | 2014 | 38.1 | 82.3 | 71.9 | 77.2 | 74.3 |
| 2b | 2015 | 48.5 | 67.9 | 66.3 | 69.3 | 67.5 |
| 2b | 2016 | 37.4 | 67.3 | 64.0 | 68.1 | 65.7 |
| 2b | 2017 | 27.1 | 61.0 | 59.5 | 62.5 | 59.9 |
| 2b | 2018 | 46.6 | 74.9 | 69.1 | 73.1 | 70.9 |
| 2b | 2019 | 52.1 | 61.2 | 61.3 | 63.5 | 61.4 |
| 2b | 2020 | 28.5 | 39.2 | 35.3 | 41.0 | 36.3 |
| 3 | 2013 | 32.1 | 66.9 | 61.3 | 67.8 | 64.6 |
| 3 | 2014 | 38.1 | 82.3 | 71.9 | 77.2 | 74.3 |
| 3 | 2015 | 48.5 | 67.9 | 66.3 | 69.3 | 67.5 |
| 3 | 2016 | 37.4 | 67.3 | 64.0 | 68.1 | 65.7 |
| 3 | 2017 | 27.1 | 61.0 | 59.5 | 62.5 | 59.9 |
| 3 | 2018 | 46.6 | 74.9 | 69.1 | 73.1 | 70.9 |
| 3 | 2019 | 52.1 | 61.2 | 61.3 | 63.5 | 61.4 |
| 3 | 2020 | 28.5 | 39.2 | 35.3 | 41.0 | 36.3 |

## 5. Daily driver checks, US-Wkg 2013–2020 (frozen Fsoil vs the P2 FLUXNET series)

`R/10_wkg_driver_checks.R`. Neither series was changed.
- **Tolerances:** 0.05 for SWC and temperature and 0.1 mm for rain (prompt); 0.001 for H (my
  choice; the prompt sets none).
- **SWC15 (P2 kept no SWC15 driver):** built from FLUXNET `SWC_F_MDS_2` with the Fsoil Rule 12 mask
  (TIMESTAMP_END 2018-08-06 21:30 to 2018-12-31 23:30) and the 2019 offset of −2.00. The daily
  value is the P2 convention: mean of at least 24 QC = 0 half-hours.

`driver_check_summary.csv`:

| Variable | Tolerance | Days compared | Frozen only | P2 only | Mean diff (P2 − frozen) | Max abs diff | Share within tolerance | Share identical (≤ 1e-6) |
|---|---|---|---|---|---|---|---|---|
| SWC5 (% vol) | 0.05 | 2912 | 0 | 0 | 3.3e-06 | 0.00976 | 1.000 | 0.999 |
| SWC15 (% vol) | 0.05 | 2721 | 6 | 0 | 8.2e-07 | 0.00223 | 1.000 | 1.000 |
| soil temperature 5 cm (deg C) | 0.05 | 2912 | 0 | 0 | -7e-06 | 0.0208 | 1.000 | 0.803 |
| daily rain (mm) | 0.1 | 2921 | 0 | 0 | 0 | 0 | 1.000 | 1.000 |
| H (two-probe index) | 0.001 | 2921 | 0 | 0 | 8.6e-08 | 0.000251 | 1.000 | 1.000 |

**Difference types** (`driver_check_difference_types.csv`). The half-hour (HH) counts compared are
Fsoil's finite count and FLUXNET's QC = 0 count.

| Variable | Difference type | Days | Max abs diff |
|---|---|---|---|
| SWC5 (% vol) | identical (\|diff\| ≤ 1e-6) | 2910 | 4.17e-11 |
| SWC5 (% vol) | in neither series | 9 |  |
| SWC5 (% vol) | within tolerance; HH counts differ | 1 | 0.00976 |
| SWC5 (% vol) | within tolerance; HH counts equal | 1 | 2.08e-05 |
| SWC15 (% vol) | frozen only | 6 |  |
| SWC15 (% vol) | identical (\|diff\| ≤ 1e-6) | 2720 | 1.85e-13 |
| SWC15 (% vol) | in neither series | 194 |  |
| SWC15 (% vol) | within tolerance; all 48 FLUXNET HH QC = 0 | 1 | 0.00223 |
| soil temperature 5 cm (deg C) | identical (\|diff\| ≤ 1e-6) | 2338 | 1.04e-10 |
| soil temperature 5 cm (deg C) | in neither series | 9 |  |
| soil temperature 5 cm (deg C) | within tolerance; HH counts differ | 1 | 0.0208 |
| soil temperature 5 cm (deg C) | within tolerance; HH counts equal | 573 | 0.000104 |
| daily rain (mm) | identical (\|diff\| ≤ 1e-6) | 2921 | 0 |
| H (two-probe index) | identical (\|diff\| ≤ 1e-6) | 2920 | 5.17e-07 |
| H (two-probe index) | within tolerance | 1 | 0.000251 |

**Explanation of each difference type:**
- **Identical:** the FLUXNET QC = 0 half-hours are the same raw tower values that Fsoil averaged.
  P2 found this at half-hour level for SWC. The Rule 11 (SWC5 −8.00) and Rule 12 (SWC15)
  corrections are applied to both series over the same TIMESTAMP_END windows.
- **Within tolerance, HH counts differ (SWC5, soil temperature, H; 1 day, 2020-12-30):** the last
  day of the frozen file.
  - The Fsoil source file ends at TIMESTAMP_END 2020-12-30 23:30, so Fsoil averaged 47 half-hours
    and FLUXNET 48. The extra half-hour moves the daily mean by 0.0098 (SWC5) and 0.021 °C (soil
    temperature).
  - Through SWC5 it moves H by 0.00025, the only H day that is not identical.
- **Within tolerance, HH counts equal (soil temperature 573 days, SWC5 1 day, SWC15 1 day):**
  last-digit differences between the site-supplied half-hourly values and FLUXNET.
  - At half-hour level, 33,116 of 104,703 matched QC = 0 TS half-hours differ, by 1.3e-5 to
    5.3e-4 °C, symmetrically.
  - Averaged over a day this gives at most 1.04e-4 °C (0.005/48).
- **In neither series (SWC5 and soil temperature, 9 days):** 2014-05-02, 2014-05-03, 2015-05-09,
  2016-12-31, 2017-02-27, 2017-02-28, 2018-01-13, 2018-03-18 and 2018-12-31. Neither series has a
  daily value on these days (each applies its own minimum half-hour count).
- **SWC15, frozen only (6 days):** 2017-02-27, 2017-02-28, 2018-01-13, 2018-03-18, 2018-12-31 and
  2020-02-12.
  - Fsoil's SWC15 daily mean has no minimum half-hour count (its Rule 16 minimum applies to SWC5
    and ST5 only). The P2 convention requires at least 24 QC = 0 half-hours.
  - FLUXNET has 2–23 QC = 0 half-hours on these days.
- **SWC15, in neither series (194 days):** 146 are the Rule 12 mask (2018-08-07 to 2018-12-30;
  2018-12-31 is "frozen only"). The rest are gaps in both series: January 2020 (31 days), February
  2020 (11), November 2019 (2), and 4 days in 2014–2016.
- **Rain:** identical on every day. `P_F` at US-Wkg is all measured (QC = 0) in 2013–2020 (P2),
  and it equals the site rain gauge sum.

**Pulse labels** (`pulse_label_check.csv`):
- The vendored Fsoil pulse definition run on `P_F` gives the frozen labels on all 2,921 days:
  **0 days differ** and the window lengths are identical.
- 1,133 pulse days; 168 rain-event days (more than 5 mm) in both.

**RECO and GPP: FLUXNET NT VUT vs the site-supplied values used by Fsoil** (`reco_gpp_check.csv`).
- These were expected to differ; no match was required.
- Units: µmol m⁻² s⁻¹.
- The ratio of sums is FLUXNET/Fsoil over the days both series have.
- Seasons are Fsoil's: Winter DOY 305–366 and 1–59, by calendar year; Spring 60–181;
  Summer 182–304.
- The file also has every year × season row.

| Variable | Year | Season | Days | Mean FLUXNET | Mean Fsoil | Mean diff | RMSE | Ratio of sums | r |
|---|---|---|---|---|---|---|---|---|---|
| RECO | 2013 | Annual | 363 | 0.655 | 0.709 | -0.054 | 0.273 | 0.924 | 0.933 |
| RECO | 2014 | Annual | 365 | 0.758 | 0.753 | +0.005 | 0.318 | 1.007 | 0.950 |
| RECO | 2015 | Annual | 365 | 1.044 | 1.030 | +0.014 | 0.360 | 1.013 | 0.902 |
| RECO | 2016 | Annual | 363 | 0.868 | 0.812 | +0.056 | 0.347 | 1.069 | 0.903 |
| RECO | 2017 | Annual | 365 | 0.822 | 0.780 | +0.042 | 0.371 | 1.054 | 0.930 |
| RECO | 2018 | Annual | 365 | 0.872 | 0.804 | +0.069 | 0.403 | 1.086 | 0.900 |
| RECO | 2019 | Annual | 350 | 0.939 | 0.929 | +0.009 | 0.279 | 1.010 | 0.923 |
| RECO | 2020 | Annual | 365 | 0.698 | 0.688 | +0.009 | 0.212 | 1.014 | 0.903 |
| RECO | 2013-2020 | Winter | 952 | 0.285 | 0.317 | -0.032 | 0.149 | 0.900 | 0.749 |
| RECO | 2013-2020 | Spring | 965 | 0.539 | 0.584 | -0.045 | 0.234 | 0.924 | 0.823 |
| RECO | 2013-2020 | Summer | 984 | 1.646 | 1.517 | +0.130 | 0.488 | 1.086 | 0.835 |
| RECO | 2013-2020 | Annual | 2901 | 0.831 | 0.813 | +0.019 | 0.326 | 1.023 | 0.918 |
| GPP | 2013 | Annual | 363 | 0.450 | 0.587 | -0.137 | 0.267 | 0.767 | 0.970 |
| GPP | 2014 | Annual | 365 | 0.807 | 0.942 | -0.135 | 0.251 | 0.857 | 0.989 |
| GPP | 2015 | Annual | 365 | 1.240 | 1.330 | -0.090 | 0.249 | 0.932 | 0.978 |
| GPP | 2016 | Annual | 363 | 0.913 | 1.007 | -0.095 | 0.316 | 0.906 | 0.968 |
| GPP | 2017 | Annual | 365 | 0.953 | 0.992 | -0.038 | 0.291 | 0.961 | 0.984 |
| GPP | 2018 | Annual | 365 | 0.774 | 0.859 | -0.085 | 0.274 | 0.901 | 0.973 |
| GPP | 2019 | Annual | 350 | 1.034 | 1.103 | -0.069 | 0.236 | 0.938 | 0.979 |
| GPP | 2020 | Annual | 365 | 0.535 | 0.623 | -0.088 | 0.184 | 0.858 | 0.974 |
| GPP | 2013-2020 | Winter | 952 | 0.134 | 0.216 | -0.082 | 0.163 | 0.620 | 0.854 |
| GPP | 2013-2020 | Spring | 965 | 0.523 | 0.640 | -0.117 | 0.221 | 0.817 | 0.969 |
| GPP | 2013-2020 | Summer | 984 | 1.826 | 1.904 | -0.077 | 0.357 | 0.959 | 0.968 |
| GPP | 2013-2020 | Annual | 2901 | 0.837 | 0.930 | -0.092 | 0.261 | 0.901 | 0.978 |

## 6. Vendored code and step 1 test

**Vendored code** (`R/09_vendor_fsoil.R`; Fsoil read only with `git show` at tag
`analysis-freeze-2026-12-16`, commit `e7e928457890c190fe351f8a2b468c7d27c99031`).

| Vendored file (`R/vendor/`) | Source | Provides |
|---|---|---|
| `fsoil_00_setup.R` | `R/00_setup.R` | bounded and 20-start multistart `nlsLM` fits; bounds and start ranges; form-(c) moisture term; Reco formula and prediction; threshold grid; RMSE, MAPE, NSE R², MBE, least-squares AIC; at-bound flags; parameter rows with SEs |
| `fsoil_02_define_pulses.R` | `R/02_define_pulses.R` | rainfall-event pulse windows |
| `fsoil_07_threshold15_RECO.R` | `R/07_threshold15_RECO.R` | Mean model; H-threshold switch and cutoff selection; nested LOYO CV; LOYO CV of the Mean model |
| `fsoil_07b_pnp_RECO.R` | `R/07b_pnp_RECO.R` | P-NP switch; LOYO CV |
| `fsoil_19_pulse_share_by_season.R` | `R/19_pulse_share_by_season.R` | observed pulse share by year and season; pooled bootstrap |
| `fsoil_116_pulse_fracs_excerpt.R` | `R/116_Fig9_model_pulse_contribution.R`, lines 27–72 | observed and predicted annual pulse share |

- **Headers:** each file has a header naming the tag, commit, source path, git blob and lines.
  The body below the header is byte-identical to the source.
- **Integrity test:** `tests/test_vendor_integrity.R` checks every body against `git show` at the
  tag, and for whole files against the git blob hash. **PASS**, 6 of 6.
- **Adapter:** the adapter code is separate (`R/fsoil_adapter.R`). It runs each script in its own
  environment:
  - `source()` of `00_setup.R` loads the vendored copy;
  - `read_csv()` reads mapped inputs;
  - `write_csv()` and `writeLines()` are captured in memory;
  - `ggsave()` and `dir.create()` do nothing.
- **Package:** `minpack.lm` 1.2-4 (the version in Fsoil's lockfile) was added to `renv.lock`; the
  vendored `fit_nlsLM()` needs it.

**Step 1 test** (`tests/test_bridge_step1.R`, run at `399c23f`; `step1_reproduction.csv`):
- **Inputs:** the vendored code on the frozen inputs (`years_sum1_DM.csv`, sha256-verified, and
  the frozen H scaling).
- **Required outputs (13):** every numeric column within 1e-8, and character columns identical.
  The largest absolute difference is **0**.
  - the pulse columns from 02 (exact);
  - `metrics_RECO_15`, `params_RECO_15`, `reco_threshold_grid`, `reco_threshold_selected`,
    `reco_threshold_cv_folds`;
  - `metrics_RECO_PNP`, `params_RECO_PNP`, `reco_pnp_cv_folds`;
  - `pulse_share_by_season`, `_pooled`, `_timing_decomposition`, and the `.md` summary (identical
    text).
  - The selected cutoff (0.47), the fold cutoffs, the parameters with SEs and the pulse shares
    are therefore exactly the frozen ones.
- **Extra (not required):** the per-day prediction files, which are gitignored in Fsoil, are also
  identical.

**Provenance gate of the first P3 run** (`fsoil_provenance_check.csv`, `fsoil_reco_code_diff.csv`;
`R/08` at `ba4f554`):
- The `out/derived` `.meta.json` files at the tag name `96834a4` (R/19 files: `70688e6`).
- Fsoil's reproduction check at `847ead4` found 70 of 70 outputs byte-identical.
- The Reco code is unchanged from `96834a4` to the tag, apart from comments in `run_all.R`.
- The PI accepted these files on that evidence.

## 7. Step 0 (first P3 run), for reference

- **Rules:** Rule 3 amended (the 50% rule is suspended for RECO, GPP and rain); Rule 10 amended
  (steps 1, 2a, 2b, 3); Rule 16 (US-SRG 2008–2016) and Rule 17 (US-Whs ends 2019) added. CLAUDE.md
  was committed alone (`c080216`).
- **Rebuild:** R/03 and R/07 rerun at `0c702d4`. The RECO, GPP and rain flags are renamed to
  informational `_qc50`; no daily value changed. The P2 README has a note.

## 8. Choices made without the PI (also in SESSION_LOG)

1. **Bridge rows:** the frozen rows inside 2013–2020. The 2012-12-31 row is dropped, so it cannot
   form a one-day CV fold (section 1). 2020-12-31 is not in the frozen rows.
2. **H:** the frozen `meanH` in every step, not the P2 `H_frozen`. The two are equal within 1e-6
   on 2,920 of 2,921 days, and the frozen column makes no step change H.
3. **Switch AICs:** Fsoil wrote no AIC for the Reco switch models. The convention of Fsoil R/14 is
   used: k = 8 for P-NP, k = 9 for the threshold switch.
4. **SWC15 for the driver check:** built from FLUXNET half-hours with the Rule 12 mask and offset,
   using the P2 daily convention. P2 kept no SWC15 series.
5. **H tolerance:** 0.001 (the prompt sets none).
6. **Vendoring:** whole scripts were vendored, rather than functions extracted from them. The
   Mean, P-NP and threshold switches and the CV are script-level code in Fsoil; copying whole files
   leaves the logic untouched. Only the R/116 pulse-fraction lines are an excerpt, because the rest
   is figure code.

## 9. Checks

| Check | Result |
|---|---|
| Step 1 reproduces the frozen numbers | **PASS.** Largest difference 0 (`tests/test_bridge_step1.R`); 2.3e-13 on the 2013–2020 rows (`R/11`) |
| Vendored files byte-identical to the tag | **PASS** (6 of 6) |
| `git ls-files data/` lists only README files | **PASS** (`data/external/README.md` only) |
| Fsoil_aridlands and fluxnet-annual-2026: `git status --porcelain` and HEAD unchanged | **PASS** (`e7e9284`, 3 untracked; `b989555`, 90 untracked; the same at the start and end of this run) |
| No DuckDB path in any config or script | **PASS** (only the guard and comments in `config/pipeline_config.R`; none in `R/vendor/`) |
| Every output in `out/` has a `.meta.json` | **PASS** (`.gitkeep` placeholders excepted) |
| No daily or half-hourly values in `out/` | **PASS** (no output table has a date column) |
| `years_sum1_DM.csv` sha256 | **PASS** (`7d47365a…53d6`, at the start and in every script that reads it) |

## 10. Files in this folder

| File | Content | Script (commit) |
|---|---|---|
| `README.md` | this report | written by Claude from the files below |
| `step1_reproduction.csv` | step 1 vs frozen outputs: max difference, mismatches, pass | `tests/test_bridge_step1.R` (`399c23f`) |
| `bridge_metrics.csv` | per step and model: N, RMSE, R², MBE, MAPE, AIC, CV RMSE, cutoff | `R/11` (`6bd87c9`) |
| `bridge_params.csv` | per step and sub-model: parameters, SEs, RSS, AIC, at bound | `R/11` |
| `bridge_cutoff_folds.csv` | per step and fold: cutoffs and fold RMSEs | `R/11` |
| `bridge_pulse_share.csv` | per step and year: observed and predicted pulse share; pooled ratio | `R/11` |
| `bridge_step_inputs.csv` | per step: what changed, days, means of the drivers on fitted days | `R/11` |
| `driver_check_summary.csv`, `driver_check_difference_types.csv`, `driver_check_by_year.csv` | daily driver checks | `R/10` (`18eed67`) |
| `pulse_label_check.csv` | pulse labels from `P_F` vs frozen, by year | `R/10` |
| `reco_gpp_check.csv` | RECO and GPP, FLUXNET vs site-supplied, by year and season | `R/10` |
| `fsoil_provenance_check.csv`, `fsoil_reco_code_diff.csv` | Fsoil provenance (first P3 run) | `R/08` (`ba4f554`) |
| `session_info_*.txt` | `sessionInfo()` per script | — |
