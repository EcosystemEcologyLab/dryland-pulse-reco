# P4 fits: Variant (c): pulses from measured-only rain (P_F over QC = 0 half-hours)

Prompt: `logs/prompts/2026-12-16_P4-fits.md`. Results only. Tables are in this folder; no daily values.

Fits: `R/12_p4_fits.R c_measured`. Report and figures: `R/13_p4_reports.R c_measured`. All models were fitted by the vendored Fsoil code (`R/vendor/`, unchanged) through `R/fsoil_adapter.R` and `R/p4_engine.R`.

## Settings by site (`inputs.csv`)

- **Fitted days:** RECO, GPP, the temperature driver and (core and sensitivity sites) the moisture index are all present, after exclusions.
- **X_ref:** the P2 index reference (`sm_index_ref`). GPPmax is the maximum of the GPP series over the period.
- **Pulses:** computed from the rain series on the whole driver record, then restricted to the period.

| Site | Group | Period | RECO | GPP | T | Moisture | X_ref | Pulse rain | Fitted days | GPPmax |
|---|---|---|---|---|---|---|---|---|---|---|
| US-Wkg | core | 2008-01-01 to 2024-12-31 | RECO_NT_VUT | GPP_NT_VUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.3079 | P_measured | 6183 | 6.200 |
| US-Whs | core | 2007-01-01 to 2019-12-31 | RECO_NT_CUT | GPP_NT_CUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2129 | P_measured | 3626 | 3.376 |
| US-SRG | core | 2008-01-01 to 2016-12-31 | RECO_NT_VUT | GPP_NT_VUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2334 | P_measured | 2895 | 9.448 |
| US-SRM | core | 2004-01-01 to 2025-12-31 | RECO_NT_VUT | GPP_NT_VUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2665 | P_measured | 7224 | 9.119 |
| US-LS1 | sensitivity | 2003-01-01 to 2007-12-31 | RECO_NT_VUT | GPP_NT_VUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2759 | P_measured | 1635 | 10.488 |
| US-LS2 | sensitivity | 2003-01-01 to 2007-12-31 | RECO_NT_VUT | GPP_NT_VUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2882 | P_measured | 1637 | 7.813 |
| US-CMW | secondary | 2001-01-01 to 2021-12-31 | RECO_NT_VUT | GPP_NT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_measured | 7406 | 12.313 |
| US-Mpj | secondary | 2008-01-01 to 2025-12-31 | RECO_NT_VUT | GPP_NT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_measured | 6395 | 5.478 |
| US-Seg | secondary | 2007-01-01 to 2025-12-31 | RECO_NT_VUT | GPP_NT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_measured | 6629 | 4.806 |
| US-Ses | secondary | 2007-01-01 to 2025-12-31 | RECO_NT_VUT | GPP_NT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_measured | 6348 | 3.266 |
| US-Vcm | secondary | 2007-01-01 to 2025-12-31 | RECO_NT_VUT | GPP_NT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_measured | 6227 | 6.940 |
| US-Vcp | secondary | 2007-01-01 to 2025-12-31 | RECO_NT_VUT | GPP_NT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_measured | 6391 | 10.754 |
| US-Wjs | secondary | 2007-01-01 to 2025-12-31 | RECO_NT_VUT | GPP_NT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_measured | 6425 | 6.329 |

## Fit problems (`fit_problems.csv`; also in `logs/unknown_log.csv`)

Bounds and sites were not changed (prompt item 6).

| Site | Problem | Detail |
|---|---|---|
| US-SRM | site-year with < 90 fitted days (not a CV test fold; any fitted days stay in training) | 2017: 0 fitted of 365 days (days present: moisture_index 0); 2018: 0 fitted of 365 days (days present: temperature 354, moisture_index 0) |
| US-Whs | site-year with < 90 fitted days (not a CV test fold; any fitted days stay in training) | 2007: 0 fitted of 365 days (days present: RECO 0, GPP 0, temperature 180); 2008: 0 fitted of 366 days (days present: RECO 0, GPP 0, temperature 365); 2017: 0 fitted of 365 days (days present: RECO 0, GPP 0) |
| US-LS1 | parameter at a bound | Threshold switch Above (H >= 0.75): a |
| US-Ses | site-year with < 90 fitted days (not a CV test fold; any fitted days stay in training) | 2022: 0 fitted of 365 days (days present: RECO 0, GPP 0, temperature 358) |

## Core sites: metrics (`metrics.csv`)

- **R²** is the Nash–Sutcliffe form; **MBE** is predicted minus observed (µmol m⁻² s⁻¹).
- **AIC:** least squares with k = 4 (Mean), 8 (P-NP) and 9 (threshold; on the switch RSS).
- **CV RMSE:** the mean of the leave-one-year-out fold RMSEs over test years with ≥ 90 fitted days; nested for the threshold.
- **Skipped years** stay in every training set.

| Site | Model | N | RMSE | R² | MBE | AIC | k | CV RMSE | Folds used | Years skipped (fitted days) |
|---|---|---|---|---|---|---|---|---|---|---|
| US-Wkg | Mean | 6183 | 0.3148 | 0.8436 | 0.0268 | -14285.9 | 4 | 0.3132 | 17 |  |
| US-Wkg | P-NP switch | 6183 | 0.2914 | 0.8659 | 0.0113 | -15229.9 | 8 | 0.2930 | 17 |  |
| US-Wkg | Threshold switch | 6183 | 0.2993 | 0.8585 | 0.0199 | -14897.9 | 9 | 0.3046 | 17 |  |
| US-Whs | Mean | 3626 | 0.1675 | 0.8554 | 0.0201 | -12913.3 | 4 | 0.1716 | 10 | 2007 (0 d); 2008 (0 d); 2017 (0 d) |
| US-Whs | P-NP switch | 3626 | 0.1549 | 0.8764 | 0.0089 | -13507.8 | 8 | 0.1593 | 10 | 2007 (0 d); 2008 (0 d); 2017 (0 d) |
| US-Whs | Threshold switch | 3626 | 0.1582 | 0.8711 | 0.0119 | -13355.6 | 9 | 0.1654 | 10 | 2007 (0 d); 2008 (0 d); 2017 (0 d) |
| US-SRG | Mean | 2895 | 0.4354 | 0.8552 | 0.0367 | -4806.2 | 4 | 0.4416 | 9 |  |
| US-SRG | P-NP switch | 2895 | 0.3965 | 0.8799 | 0.0140 | -5340.4 | 8 | 0.4065 | 9 |  |
| US-SRG | Threshold switch | 2895 | 0.4105 | 0.8713 | 0.0256 | -5137.9 | 9 | 0.4251 | 9 |  |
| US-SRM | Mean | 7224 | 0.3605 | 0.8137 | 0.0164 | -14731.3 | 4 | 0.3577 | 20 | 2017 (0 d); 2018 (0 d) |
| US-SRM | P-NP switch | 7224 | 0.3425 | 0.8319 | 0.0086 | -15465.0 | 8 | 0.3402 | 20 | 2017 (0 d); 2018 (0 d) |
| US-SRM | Threshold switch | 7224 | 0.3435 | 0.8309 | 0.0124 | -15421.2 | 9 | 0.3469 | 20 | 2017 (0 d); 2018 (0 d) |

## Sensitivity sites (US-LS1, US-LS2): metrics (`metrics.csv`)

- **R²** is the Nash–Sutcliffe form; **MBE** is predicted minus observed (µmol m⁻² s⁻¹).
- **AIC:** least squares with k = 4 (Mean), 8 (P-NP) and 9 (threshold; on the switch RSS).
- **CV RMSE:** the mean of the leave-one-year-out fold RMSEs over test years with ≥ 90 fitted days; nested for the threshold.
- **Skipped years** stay in every training set.

| Site | Model | N | RMSE | R² | MBE | AIC | k | CV RMSE | Folds used | Years skipped (fitted days) |
|---|---|---|---|---|---|---|---|---|---|---|
| US-LS1 | Mean | 1635 | 0.5231 | 0.9128 | 0.0207 | -2111.0 | 4 | 0.5397 | 5 |  |
| US-LS1 | P-NP switch | 1635 | 0.5114 | 0.9167 | 0.0140 | -2176.6 | 8 | 0.5512 | 5 |  |
| US-LS1 | Threshold switch | 1635 | 0.5017 | 0.9198 | 0.0193 | -2237.4 | 9 | 0.6175 | 5 |  |
| US-LS2 | Mean | 1637 | 0.4048 | 0.8666 | 0.0073 | -2952.8 | 4 | 0.4144 | 5 |  |
| US-LS2 | P-NP switch | 1637 | 0.3995 | 0.8701 | 0.0061 | -2988.0 | 8 | 0.4171 | 5 |  |
| US-LS2 | Threshold switch | 1637 | 0.3930 | 0.8743 | 0.0060 | -3040.1 | 9 | 0.4332 | 5 |  |

## Secondary sites (Rule 14: Mean and P-NP; T = TA_F; a fixed at 0): metrics (`metrics.csv`)

- **R²** is the Nash–Sutcliffe form; **MBE** is predicted minus observed (µmol m⁻² s⁻¹).
- **AIC:** least squares with k = 3 (Mean) and 6 (P-NP), since a is fixed at 0.
- **CV RMSE:** the mean of the leave-one-year-out fold RMSEs over test years with ≥ 90 fitted days; nested for the threshold.
- **Skipped years** stay in every training set.

| Site | Model | N | RMSE | R² | MBE | AIC | k | CV RMSE | Folds used | Years skipped (fitted days) |
|---|---|---|---|---|---|---|---|---|---|---|
| US-CMW | Mean | 7406 | 0.8816 | 0.7557 | 0.0010 | -1851.3 | 3 | 0.8759 | 21 |  |
| US-CMW | P-NP switch | 7406 | 0.7757 | 0.8108 | 0.0086 | -3749.4 | 6 | 0.7767 | 21 |  |
| US-Mpj | Mean | 6395 | 0.4138 | 0.7548 | -0.0115 | -11272.1 | 3 | 0.4067 | 18 |  |
| US-Mpj | P-NP switch | 6395 | 0.3686 | 0.8055 | -0.0070 | -12753.9 | 6 | 0.3655 | 18 |  |
| US-Seg | Mean | 6629 | 0.2018 | 0.7993 | 0.0026 | -21034.2 | 3 | 0.2001 | 19 |  |
| US-Seg | P-NP switch | 6629 | 0.1807 | 0.8391 | 0.0017 | -22673.5 | 6 | 0.1803 | 19 |  |
| US-Ses | Mean | 6348 | 0.2039 | 0.5559 | 0.0004 | -19958.0 | 3 | 0.2023 | 18 | 2022 (0 d) |
| US-Ses | P-NP switch | 6348 | 0.1827 | 0.6432 | 0.0011 | -21566.8 | 6 | 0.1830 | 18 | 2022 (0 d) |
| US-Vcm | Mean | 6227 | 0.6106 | 0.6125 | -0.0040 | -6138.5 | 3 | 0.6062 | 19 |  |
| US-Vcm | P-NP switch | 6227 | 0.5915 | 0.6363 | -0.0036 | -6527.6 | 6 | 0.5900 | 19 |  |
| US-Vcp | Mean | 6391 | 0.9044 | 0.6556 | -0.0187 | -1278.3 | 3 | 0.9029 | 19 |  |
| US-Vcp | P-NP switch | 6391 | 0.9018 | 0.6575 | -0.0184 | -1309.0 | 6 | 0.9065 | 19 |  |
| US-Wjs | Mean | 6425 | 0.3384 | 0.8509 | -0.0005 | -13913.3 | 3 | 0.3368 | 19 |  |
| US-Wjs | P-NP switch | 6425 | 0.3063 | 0.8778 | -0.0012 | -15191.0 | 6 | 0.3071 | 19 |  |

## Threshold cutoffs (`cutoffs.csv`)

The cutoff is in index units. It is converted to % VWC only where one sensor gives the index on ≥ 90% of fitted days, using that sensor's P2 scaling: VWC = p01 + cutoff × (p99 − p01).

| Site | Full-data cutoff (index) | % VWC | Days below / above | Share of fitted days from one sensor | Fold cutoffs (held-out year: cutoff) |
|---|---|---|---|---|---|
| US-Wkg | 0.53 |  | 4516 / 1667 | 0.000 | 2008: 0.62; 2009: 0.53; 2010: 0.59; 2011: 0.59; 2012: 0.53; 2013: 0.53; 2014: 0.62; 2015: 0.59; 2016: 0.53; 2017: 0.47; 2018: 0.53; 2019: 0.53; 2020: 0.57; 2021: 0.57; 2022: 0.53; 2023: 0.53; 2024: 0.53 |
| US-Whs | 0.34 |  | 2279 / 1347 | 0.037 | 2009: 0.34; 2010: 0.33; 2011: 0.34; 2012: 0.34; 2013: 0.34; 2014: 0.34; 2015: 0.39; 2016: 0.34; 2018: 0.34; 2019: 0.34 |
| US-SRG | 0.16 | 4.95 | 1074 / 1821 | 1.000 | 2008: 0.17; 2009: 0.16; 2010: 0.19; 2011: 0.19; 2012: 0.19; 2013: 0.19; 2014: 0.16; 2015: 0.19; 2016: 0.19 |
| US-SRM | 0.44 | 5.55 | 4993 / 2231 | 1.000 | 2004: 0.44; 2005: 0.49; 2006: 0.49; 2007: 0.49; 2008: 0.44; 2009: 0.44; 2010: 0.44; 2011: 0.48; 2012: 0.49; 2013: 0.44; 2014: 0.44; 2015: 0.44; 2016: 0.44; 2019: 0.49; 2020: 0.44; 2021: 0.44; 2022: 0.44; 2023: 0.44; 2024: 0.44; 2025: 0.29 |
| US-LS1 | 0.75 | 18.61 | 1510 / 125 | 1.000 | 2003: 0.75; 2004: 0.75; 2005: 0.73; 2006: 0.82; 2007: 0.77 |
| US-LS2 | 0.53 | 9.23 | 1202 / 435 | 1.000 | 2003: 0.53; 2004: 0.08; 2005: 0.66; 2006: 0.09; 2007: 0.60 |

## Pulse share, pooled over each site's years (`pulse_share.csv`)

- **Day set:** fitted days.
- **Pulse day:** `max_pulse_duration > 0`.
- **Observed share ratio:** the share of Reco divided by the share of days. Its 95% CI is the vendored year-block bootstrap (R/19, 2000 resamples, seed 2026).
- **Predicted shares** use each model's predicted Reco on the same days.
- **By year and by season:** in `pulse_share.csv` and `pulse_share_seasons_pooled.csv`.

| Site | Days | Pulse days (%) | Observed share of Reco (%) | Observed share ratio (95% CI) | Mean (%) | P-NP (%) | Threshold (%) |
|---|---|---|---|---|---|---|---|
| US-Wkg | 6183 | 35.0 | 66.4 | 1.899 (1.684–2.144) | 61.2 | 66.4 | 63.0 |
| US-Whs | 3626 | 36.2 | 75.6 | 2.090 (1.734–2.527) | 68.0 | 75.2 | 71.4 |
| US-SRG | 2895 | 41.6 | 69.8 | 1.678 (1.522–1.874) | 65.0 | 70.1 | 66.8 |
| US-SRM | 7224 | 39.7 | 63.3 | 1.596 (1.475–1.709) | 60.6 | 63.6 | 61.3 |
| US-LS1 | 1635 | 32.5 | 54.5 | 1.676 (1.362–2.056) | 53.5 | 54.6 | 53.5 |
| US-LS2 | 1637 | 32.7 | 48.7 | 1.490 (1.178–1.823) | 48.5 | 48.7 | 48.6 |
| US-CMW | 7406 | 29.3 | 51.8 | 1.770 (1.594–1.955) | 44.4 | 51.6 |  |
| US-Mpj | 6395 | 42.5 | 57.6 | 1.355 (1.277–1.462) | 50.8 | 57.8 |  |
| US-Seg | 6629 | 26.5 | 50.9 | 1.919 (1.674–2.180) | 42.0 | 51.1 |  |
| US-Ses | 6348 | 26.9 | 49.0 | 1.825 (1.580–2.123) | 37.0 | 49.0 |  |
| US-Vcm | 6227 | 29.2 | 36.0 | 1.233 (1.060–1.390) | 32.7 | 36.1 |  |
| US-Vcp | 6391 | 37.5 | 40.9 | 1.092 (1.006–1.180) | 41.0 | 40.9 |  |
| US-Wjs | 6425 | 39.5 | 58.7 | 1.487 (1.394–1.592) | 53.0 | 58.9 |  |

## Parameters (`params.csv`)

- **Bounds:** the vendored ones (Fref [0, 10], a [0, 3], b4 [0, 0.2], n [1e-4, ∞)).
- **SEs:** standard errors are not meaningful for a parameter at a bound.
- **Secondary sites:** a is fixed at 0 (shown as "0 (fixed)").

| Site | Model | Fit | Days | Fref (SE) | a (SE) | b4 (SE) | n (SE) | At a bound |
|---|---|---|---|---|---|---|---|---|
| US-Wkg | Mean | All | 6183 | 0.8422 (0.0264) | 0.3503 (0.0095) | 0.0471 (0.0010) | 0.2460 (0.0064) | none |
| US-Wkg | P-NP switch | NonPulse | 4022 | 1.0729 (0.0353) | 0.2831 (0.0133) | 0.0486 (0.0012) | 0.1075 (0.0031) | none |
| US-Wkg | P-NP switch | Pulse | 2161 | 0.9982 (0.0518) | 0.2149 (0.0188) | 0.0422 (0.0016) | 0.3478 (0.0131) | none |
| US-Wkg | Threshold switch | Below (H < 0.53) | 4516 | 1.1537 (0.0372) | 0.2900 (0.0136) | 0.0429 (0.0011) | 0.1393 (0.0043) | none |
| US-Wkg | Threshold switch | Above (H >= 0.53) | 1667 | 0.5589 (0.0366) | 0.4208 (0.0373) | 0.0559 (0.0018) | 0.4412 (0.0191) | none |
| US-Whs | Mean | All | 3626 | 0.2237 (0.0085) | 0.5792 (0.0126) | 0.0586 (0.0011) | 0.2947 (0.0075) | none |
| US-Whs | P-NP switch | NonPulse | 2314 | 0.2157 (0.0106) | 0.5334 (0.0245) | 0.0690 (0.0017) | 0.1355 (0.0044) | none |
| US-Whs | P-NP switch | Pulse | 1312 | 0.2897 (0.0172) | 0.4205 (0.0211) | 0.0534 (0.0017) | 0.3894 (0.0146) | none |
| US-Whs | Threshold switch | Below (H < 0.34) | 2279 | 0.2317 (0.0120) | 0.6452 (0.0332) | 0.0666 (0.0017) | 0.1563 (0.0051) | none |
| US-Whs | Threshold switch | Above (H >= 0.34) | 1347 | 0.2420 (0.0142) | 0.4968 (0.0260) | 0.0565 (0.0016) | 0.3852 (0.0148) | none |
| US-SRG | Mean | All | 2895 | 0.5643 (0.0221) | 0.4719 (0.0079) | 0.0782 (0.0013) | 0.6147 (0.0218) | none |
| US-SRG | P-NP switch | NonPulse | 1690 | 1.2312 (0.0702) | 0.4149 (0.0180) | 0.0697 (0.0025) | 0.1439 (0.0070) | none |
| US-SRG | P-NP switch | Pulse | 1205 | 0.7240 (0.0412) | 0.3467 (0.0133) | 0.0703 (0.0020) | 0.7201 (0.0344) | none |
| US-SRG | Threshold switch | Below (H < 0.16) | 1074 | 0.7676 (0.0622) | 0.5285 (0.0228) | 0.0865 (0.0031) | 0.2217 (0.0146) | none |
| US-SRG | Threshold switch | Above (H >= 0.16) | 1821 | 0.5607 (0.0241) | 0.3728 (0.0129) | 0.0799 (0.0015) | 0.7349 (0.0306) | none |
| US-SRM | Mean | All | 7224 | 0.6355 (0.0188) | 0.4362 (0.0068) | 0.0595 (0.0009) | 0.2973 (0.0060) | none |
| US-SRM | P-NP switch | NonPulse | 4357 | 1.4410 (0.0567) | 0.2305 (0.0118) | 0.0446 (0.0013) | 0.1028 (0.0029) | none |
| US-SRM | P-NP switch | Pulse | 2867 | 0.6607 (0.0301) | 0.4004 (0.0135) | 0.0572 (0.0013) | 0.3691 (0.0102) | none |
| US-SRM | Threshold switch | Below (H < 0.44) | 4993 | 1.0704 (0.0387) | 0.2682 (0.0098) | 0.0509 (0.0011) | 0.1452 (0.0039) | none |
| US-SRM | Threshold switch | Above (H >= 0.44) | 2231 | 0.4195 (0.0216) | 0.5585 (0.0243) | 0.0664 (0.0013) | 0.4391 (0.0133) | none |
| US-LS1 | Mean | All | 1635 | 1.4806 (0.0670) | 0.3479 (0.0062) | 0.0591 (0.0016) | 0.3370 (0.0164) | none |
| US-LS1 | P-NP switch | NonPulse | 1103 | 1.5579 (0.0933) | 0.2944 (0.0099) | 0.0570 (0.0023) | 0.2667 (0.0160) | none |
| US-LS1 | P-NP switch | Pulse | 532 | 1.5958 (0.1280) | 0.3783 (0.0162) | 0.0542 (0.0028) | 0.3947 (0.0344) | none |
| US-LS1 | Threshold switch | Below (H < 0.75) | 1510 | 1.6264 (0.0694) | 0.3189 (0.0065) | 0.0554 (0.0015) | 0.2988 (0.0134) | none |
| US-LS1 | Threshold switch | Above (H >= 0.75) | 125 | 1.7354 (0.3630) | 0.0000 (0.1263) | 0.0686 (0.0079) | 0.5743 (0.1345) | a |
| US-LS2 | Mean | All | 1637 | 1.7946 (0.0910) | 0.1616 (0.0070) | 0.0309 (0.0018) | 0.1915 (0.0118) | none |
| US-LS2 | P-NP switch | NonPulse | 1102 | 1.5921 (0.1235) | 0.1611 (0.0120) | 0.0353 (0.0028) | 0.1978 (0.0167) | none |
| US-LS2 | P-NP switch | Pulse | 535 | 1.7435 (0.1438) | 0.2259 (0.0191) | 0.0303 (0.0028) | 0.2196 (0.0228) | none |
| US-LS2 | Threshold switch | Below (H < 0.53) | 1202 | 2.3491 (0.1315) | 0.1105 (0.0085) | 0.0203 (0.0020) | 0.1452 (0.0114) | none |
| US-LS2 | Threshold switch | Above (H >= 0.53) | 435 | 0.9092 (0.1073) | 0.2419 (0.0729) | 0.0549 (0.0034) | 0.3267 (0.0323) | none |
| US-CMW | Mean | All | 7406 | 4.5616 (0.1550) | 0 (fixed) | 0.0204 (0.0013) | 0.0869 (0.0039) | none |
| US-CMW | P-NP switch | NonPulse | 5237 | 2.0231 (0.0667) | 0 (fixed) | 0.0404 (0.0011) | 0.2098 (0.0073) | none |
| US-CMW | P-NP switch | Pulse | 2169 | 6.2848 (0.4219) | 0 (fixed) | 0.0110 (0.0026) | 0.1312 (0.0111) | none |
| US-Mpj | Mean | All | 6395 | 1.7510 (0.0250) | 0 (fixed) | 0.0499 (0.0007) | 0.1038 (0.0040) | none |
| US-Mpj | P-NP switch | NonPulse | 3675 | 1.5006 (0.0222) | 0 (fixed) | 0.0456 (0.0008) | 0.1364 (0.0055) | none |
| US-Mpj | P-NP switch | Pulse | 2720 | 1.9926 (0.0440) | 0 (fixed) | 0.0448 (0.0011) | 0.1686 (0.0078) | none |
| US-Seg | Mean | All | 6629 | 1.4451 (0.0356) | 0 (fixed) | 0.0284 (0.0010) | 0.0896 (0.0021) | none |
| US-Seg | P-NP switch | NonPulse | 4872 | 1.3515 (0.0376) | 0 (fixed) | 0.0280 (0.0012) | 0.0719 (0.0020) | none |
| US-Seg | P-NP switch | Pulse | 1757 | 1.3803 (0.0538) | 0 (fixed) | 0.0284 (0.0015) | 0.2087 (0.0074) | none |
| US-Ses | Mean | All | 6348 | 0.9986 (0.0294) | 0 (fixed) | 0.0245 (0.0012) | 0.1278 (0.0039) | none |
| US-Ses | P-NP switch | NonPulse | 4642 | 0.8786 (0.0301) | 0 (fixed) | 0.0161 (0.0014) | 0.1436 (0.0053) | none |
| US-Ses | P-NP switch | Pulse | 1706 | 1.0924 (0.0510) | 0 (fixed) | 0.0233 (0.0018) | 0.2423 (0.0118) | none |
| US-Vcm | Mean | All | 6227 | 1.2467 (0.0293) | 0 (fixed) | 0.0625 (0.0011) | 1.3243 (0.0788) | none |
| US-Vcm | P-NP switch | NonPulse | 4409 | 1.1991 (0.0332) | 0 (fixed) | 0.0587 (0.0013) | 1.4375 (0.1057) | none |
| US-Vcm | P-NP switch | Pulse | 1818 | 1.5651 (0.0653) | 0 (fixed) | 0.0620 (0.0020) | 0.8178 (0.0704) | none |
| US-Vcp | Mean | All | 6391 | 3.2614 (0.0452) | 0 (fixed) | 0.0468 (0.0008) | 0.3166 (0.0111) | none |
| US-Vcp | P-NP switch | NonPulse | 3997 | 3.1369 (0.0535) | 0 (fixed) | 0.0468 (0.0009) | 0.3685 (0.0156) | none |
| US-Vcp | P-NP switch | Pulse | 2394 | 3.5113 (0.0851) | 0 (fixed) | 0.0456 (0.0013) | 0.2348 (0.0162) | none |
| US-Wjs | Mean | All | 6425 | 1.8702 (0.0293) | 0 (fixed) | 0.0446 (0.0007) | 0.0775 (0.0030) | none |
| US-Wjs | P-NP switch | NonPulse | 3889 | 1.6415 (0.0287) | 0 (fixed) | 0.0456 (0.0008) | 0.0700 (0.0036) | none |
| US-Wjs | P-NP switch | Pulse | 2536 | 1.9736 (0.0476) | 0 (fixed) | 0.0409 (0.0010) | 0.1658 (0.0067) | none |

## Pulse days compared with the primary (Rule 4; `pulse_days_vs_primary.csv`)

This table covers all days of each site's period; the by-year rows are in the file.

| Site | Days | Pulse days, primary (P_F) | Pulse days, this variant | Days that differ | Primary only | Variant only |
|---|---|---|---|---|---|---|
| US-Wkg | 6210 | 2164 | 2164 | 0 | 0 | 0 |
| US-Whs | 4748 | 1609 | 1554 | 55 | 55 | 0 |
| US-SRG | 3288 | 1423 | 1366 | 57 | 57 | 0 |
| US-SRM | 8036 | 3186 | 3186 | 0 | 0 | 0 |
| US-LS1 | 1826 | 569 | 556 | 13 | 13 | 0 |
| US-LS2 | 1826 | 576 | 557 | 19 | 19 | 0 |
| US-CMW | 7670 | 2229 | 2225 | 4 | 4 | 0 |
| US-Mpj | 6575 | 2815 | 2787 | 28 | 28 | 0 |
| US-Seg | 6940 | 2015 | 1844 | 171 | 171 | 0 |
| US-Ses | 6940 | 2012 | 1895 | 117 | 117 | 0 |
| US-Vcm | 6940 | 3273 | 1965 | 1308 | 1308 | 0 |
| US-Vcp | 6940 | 3377 | 2524 | 853 | 853 | 0 |
| US-Wjs | 6940 | 2854 | 2630 | 224 | 224 | 0 |

By year, for site-years with at least one day that differs:

| Site | Year | Days | Pulse days, primary | Pulse days, variant | Days that differ |
|---|---|---|---|---|---|
| US-Whs | 2007 | 365 | 125 | 70 | 55 |
| US-SRG | 2008 | 366 | 168 | 135 | 33 |
| US-SRG | 2009 | 365 | 114 | 90 | 24 |
| US-LS1 | 2003 | 365 | 117 | 104 | 13 |
| US-LS2 | 2003 | 365 | 105 | 97 | 8 |
| US-LS2 | 2007 | 365 | 136 | 125 | 11 |
| US-CMW | 2010 | 365 | 107 | 103 | 4 |
| US-Mpj | 2008 | 366 | 182 | 171 | 11 |
| US-Mpj | 2016 | 366 | 151 | 134 | 17 |
| US-Seg | 2007 | 365 | 94 | 0 | 94 |
| US-Seg | 2008 | 366 | 87 | 46 | 41 |
| US-Seg | 2016 | 366 | 89 | 79 | 10 |
| US-Seg | 2017 | 365 | 110 | 106 | 4 |
| US-Seg | 2020 | 366 | 81 | 67 | 14 |
| US-Seg | 2025 | 365 | 139 | 131 | 8 |
| US-Ses | 2007 | 365 | 88 | 17 | 71 |
| US-Ses | 2009 | 365 | 129 | 115 | 14 |
| US-Ses | 2020 | 366 | 92 | 78 | 14 |
| US-Ses | 2024 | 366 | 140 | 136 | 4 |
| US-Ses | 2025 | 365 | 132 | 118 | 14 |
| US-Vcm | 2007 | 365 | 187 | 0 | 187 |
| US-Vcm | 2008 | 366 | 184 | 0 | 184 |
| US-Vcm | 2009 | 365 | 176 | 0 | 176 |
| US-Vcm | 2010 | 365 | 184 | 23 | 161 |
| US-Vcm | 2012 | 366 | 159 | 141 | 18 |
| US-Vcm | 2013 | 365 | 183 | 62 | 121 |
| US-Vcm | 2014 | 365 | 133 | 18 | 115 |
| US-Vcm | 2016 | 366 | 131 | 116 | 15 |
| US-Vcm | 2017 | 365 | 147 | 118 | 29 |
| US-Vcm | 2018 | 365 | 166 | 118 | 48 |
| US-Vcm | 2020 | 366 | 154 | 111 | 43 |
| US-Vcm | 2021 | 365 | 128 | 110 | 18 |
| US-Vcm | 2022 | 365 | 186 | 172 | 14 |
| US-Vcm | 2024 | 366 | 183 | 148 | 35 |
| US-Vcm | 2025 | 365 | 144 | 0 | 144 |
| US-Vcp | 2007 | 365 | 173 | 0 | 173 |
| US-Vcp | 2008 | 366 | 203 | 0 | 203 |
| US-Vcp | 2009 | 365 | 167 | 0 | 167 |
| US-Vcp | 2010 | 365 | 196 | 67 | 129 |
| US-Vcp | 2013 | 365 | 189 | 140 | 49 |
| US-Vcp | 2014 | 365 | 167 | 163 | 4 |
| US-Vcp | 2015 | 365 | 259 | 212 | 47 |
| US-Vcp | 2016 | 366 | 155 | 134 | 21 |
| US-Vcp | 2018 | 365 | 184 | 170 | 14 |
| US-Vcp | 2019 | 365 | 238 | 208 | 30 |
| US-Vcp | 2020 | 366 | 133 | 125 | 8 |
| US-Vcp | 2021 | 365 | 150 | 142 | 8 |
| US-Wjs | 2007 | 365 | 174 | 80 | 94 |
| US-Wjs | 2008 | 366 | 157 | 138 | 19 |
| US-Wjs | 2010 | 365 | 174 | 160 | 14 |
| US-Wjs | 2013 | 365 | 119 | 111 | 8 |
| US-Wjs | 2015 | 365 | 216 | 215 | 1 |
| US-Wjs | 2016 | 366 | 176 | 171 | 5 |
| US-Wjs | 2017 | 365 | 124 | 113 | 11 |
| US-Wjs | 2023 | 365 | 157 | 148 | 9 |
| US-Wjs | 2024 | 366 | 174 | 151 | 23 |
| US-Wjs | 2025 | 365 | 168 | 128 | 40 |

## Figures

- `figures/fig_summary.png`: pooled pulse share of Reco (observed and predicted per model) and CV RMSE per model, by site.
- `figures/fig_pulse_share_<SITE>.png`: observed and predicted annual pulse share by year, Fsoil Fig. 9 style (13 sites).

![summary](figures/fig_summary.png)

![US-Wkg](figures/fig_pulse_share_US-Wkg.png)

![US-Whs](figures/fig_pulse_share_US-Whs.png)

![US-SRG](figures/fig_pulse_share_US-SRG.png)

![US-SRM](figures/fig_pulse_share_US-SRM.png)

![US-LS1](figures/fig_pulse_share_US-LS1.png)

![US-LS2](figures/fig_pulse_share_US-LS2.png)

![US-CMW](figures/fig_pulse_share_US-CMW.png)

![US-Mpj](figures/fig_pulse_share_US-Mpj.png)

![US-Seg](figures/fig_pulse_share_US-Seg.png)

![US-Ses](figures/fig_pulse_share_US-Ses.png)

![US-Vcm](figures/fig_pulse_share_US-Vcm.png)

![US-Vcp](figures/fig_pulse_share_US-Vcp.png)

![US-Wjs](figures/fig_pulse_share_US-Wjs.png)

