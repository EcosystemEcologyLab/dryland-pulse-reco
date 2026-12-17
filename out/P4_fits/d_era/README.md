# P4 fits: Variant (d): pulses from P_ERA

Prompt: `logs/prompts/2026-12-16_P4-fits.md`. Results only. Tables are in this folder; no daily values.

Fits: `R/12_p4_fits.R d_era`. Report and figures: `R/13_p4_reports.R d_era`. All models were fitted by the vendored Fsoil code (`R/vendor/`, unchanged) through `R/fsoil_adapter.R` and `R/p4_engine.R`.

## Settings by site (`inputs.csv`)

- **Fitted days:** RECO, GPP, the temperature driver and (core and sensitivity sites) the moisture index are all present, after exclusions.
- **X_ref:** the P2 index reference (`sm_index_ref`). GPPmax is the maximum of the GPP series over the period.
- **Pulses:** computed from the rain series on the whole driver record, then restricted to the period.

| Site | Group | Period | RECO | GPP | T | Moisture | X_ref | Pulse rain | Fitted days | GPPmax |
|---|---|---|---|---|---|---|---|---|---|---|
| US-Wkg | core | 2008-01-01 to 2024-12-31 | RECO_NT_VUT | GPP_NT_VUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.3079 | P_ERA | 6183 | 6.200 |
| US-Whs | core | 2007-01-01 to 2019-12-31 | RECO_NT_CUT | GPP_NT_CUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2129 | P_ERA | 3626 | 3.376 |
| US-SRG | core | 2008-01-01 to 2016-12-31 | RECO_NT_VUT | GPP_NT_VUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2334 | P_ERA | 2895 | 9.448 |
| US-SRM | core | 2004-01-01 to 2025-12-31 | RECO_NT_VUT | GPP_NT_VUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2665 | P_ERA | 7224 | 9.119 |
| US-LS1 | sensitivity | 2003-01-01 to 2007-12-31 | RECO_NT_VUT | GPP_NT_VUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2759 | P_ERA | 1635 | 10.488 |
| US-LS2 | sensitivity | 2003-01-01 to 2007-12-31 | RECO_NT_VUT | GPP_NT_VUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2882 | P_ERA | 1637 | 7.813 |
| US-CMW | secondary | 2001-01-01 to 2021-12-31 | RECO_NT_VUT | GPP_NT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_ERA | 7406 | 12.313 |
| US-Mpj | secondary | 2008-01-01 to 2025-12-31 | RECO_NT_VUT | GPP_NT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_ERA | 6395 | 5.478 |
| US-Seg | secondary | 2007-01-01 to 2025-12-31 | RECO_NT_VUT | GPP_NT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_ERA | 6629 | 4.806 |
| US-Ses | secondary | 2007-01-01 to 2025-12-31 | RECO_NT_VUT | GPP_NT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_ERA | 6348 | 3.266 |
| US-Vcm | secondary | 2007-01-01 to 2025-12-31 | RECO_NT_VUT | GPP_NT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_ERA | 6227 | 6.940 |
| US-Vcp | secondary | 2007-01-01 to 2025-12-31 | RECO_NT_VUT | GPP_NT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_ERA | 6391 | 10.754 |
| US-Wjs | secondary | 2007-01-01 to 2025-12-31 | RECO_NT_VUT | GPP_NT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_ERA | 6425 | 6.329 |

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
| US-Wkg | P-NP switch | 6183 | 0.3082 | 0.8500 | 0.0235 | -14538.2 | 8 | 0.3119 | 17 |  |
| US-Wkg | Threshold switch | 6183 | 0.2993 | 0.8585 | 0.0199 | -14897.9 | 9 | 0.3046 | 17 |  |
| US-Whs | Mean | 3626 | 0.1675 | 0.8554 | 0.0201 | -12913.3 | 4 | 0.1716 | 10 | 2007 (0 d); 2008 (0 d); 2017 (0 d) |
| US-Whs | P-NP switch | 3626 | 0.1657 | 0.8586 | 0.0190 | -13019.8 | 8 | 0.1715 | 10 | 2007 (0 d); 2008 (0 d); 2017 (0 d) |
| US-Whs | Threshold switch | 3626 | 0.1582 | 0.8711 | 0.0119 | -13355.6 | 9 | 0.1654 | 10 | 2007 (0 d); 2008 (0 d); 2017 (0 d) |
| US-SRG | Mean | 2895 | 0.4354 | 0.8552 | 0.0367 | -4806.2 | 4 | 0.4416 | 9 |  |
| US-SRG | P-NP switch | 2895 | 0.4196 | 0.8656 | 0.0264 | -5012.9 | 8 | 0.4430 | 9 |  |
| US-SRG | Threshold switch | 2895 | 0.4105 | 0.8713 | 0.0256 | -5137.9 | 9 | 0.4251 | 9 |  |
| US-SRM | Mean | 7224 | 0.3605 | 0.8137 | 0.0164 | -14731.3 | 4 | 0.3577 | 20 | 2017 (0 d); 2018 (0 d) |
| US-SRM | P-NP switch | 7224 | 0.3540 | 0.8204 | 0.0121 | -14986.0 | 8 | 0.3561 | 20 | 2017 (0 d); 2018 (0 d) |
| US-SRM | Threshold switch | 7224 | 0.3435 | 0.8309 | 0.0124 | -15421.2 | 9 | 0.3469 | 20 | 2017 (0 d); 2018 (0 d) |

## Sensitivity sites (US-LS1, US-LS2): metrics (`metrics.csv`)

- **R²** is the Nash–Sutcliffe form; **MBE** is predicted minus observed (µmol m⁻² s⁻¹).
- **AIC:** least squares with k = 4 (Mean), 8 (P-NP) and 9 (threshold; on the switch RSS).
- **CV RMSE:** the mean of the leave-one-year-out fold RMSEs over test years with ≥ 90 fitted days; nested for the threshold.
- **Skipped years** stay in every training set.

| Site | Model | N | RMSE | R² | MBE | AIC | k | CV RMSE | Folds used | Years skipped (fitted days) |
|---|---|---|---|---|---|---|---|---|---|---|
| US-LS1 | Mean | 1635 | 0.5231 | 0.9128 | 0.0207 | -2111.0 | 4 | 0.5397 | 5 |  |
| US-LS1 | P-NP switch | 1635 | 0.5168 | 0.9149 | 0.0208 | -2142.5 | 8 | 0.5613 | 5 |  |
| US-LS1 | Threshold switch | 1635 | 0.5017 | 0.9198 | 0.0193 | -2237.4 | 9 | 0.6175 | 5 |  |
| US-LS2 | Mean | 1637 | 0.4048 | 0.8666 | 0.0073 | -2952.8 | 4 | 0.4144 | 5 |  |
| US-LS2 | P-NP switch | 1637 | 0.3959 | 0.8724 | 0.0060 | -3017.6 | 8 | 0.4181 | 5 |  |
| US-LS2 | Threshold switch | 1637 | 0.3930 | 0.8743 | 0.0060 | -3040.1 | 9 | 0.4332 | 5 |  |

## Secondary sites (Rule 14: Mean and P-NP; T = TA_F; a fixed at 0): metrics (`metrics.csv`)

- **R²** is the Nash–Sutcliffe form; **MBE** is predicted minus observed (µmol m⁻² s⁻¹).
- **AIC:** least squares with k = 3 (Mean) and 6 (P-NP), since a is fixed at 0.
- **CV RMSE:** the mean of the leave-one-year-out fold RMSEs over test years with ≥ 90 fitted days; nested for the threshold.
- **Skipped years** stay in every training set.

| Site | Model | N | RMSE | R² | MBE | AIC | k | CV RMSE | Folds used | Years skipped (fitted days) |
|---|---|---|---|---|---|---|---|---|---|---|
| US-CMW | Mean | 7406 | 0.8816 | 0.7557 | 0.0010 | -1851.3 | 3 | 0.8759 | 21 |  |
| US-CMW | P-NP switch | 7406 | 0.8129 | 0.7923 | 0.0068 | -3056.6 | 6 | 0.8149 | 21 |  |
| US-Mpj | Mean | 6395 | 0.4138 | 0.7548 | -0.0115 | -11272.1 | 3 | 0.4067 | 18 |  |
| US-Mpj | P-NP switch | 6395 | 0.3898 | 0.7824 | -0.0106 | -12036.3 | 6 | 0.3847 | 18 |  |
| US-Seg | Mean | 6629 | 0.2018 | 0.7993 | 0.0026 | -21034.2 | 3 | 0.2001 | 19 |  |
| US-Seg | P-NP switch | 6629 | 0.1935 | 0.8153 | 0.0030 | -21762.2 | 6 | 0.1927 | 19 |  |
| US-Ses | Mean | 6348 | 0.2039 | 0.5559 | 0.0004 | -19958.0 | 3 | 0.2023 | 18 | 2022 (0 d) |
| US-Ses | P-NP switch | 6348 | 0.1948 | 0.5946 | -0.0001 | -20755.4 | 6 | 0.1967 | 18 | 2022 (0 d) |
| US-Vcm | Mean | 6227 | 0.6106 | 0.6125 | -0.0040 | -6138.5 | 3 | 0.6062 | 19 |  |
| US-Vcm | P-NP switch | 6227 | 0.5954 | 0.6315 | -0.0047 | -6446.3 | 6 | 0.5926 | 19 |  |
| US-Vcp | Mean | 6391 | 0.9044 | 0.6556 | -0.0187 | -1278.3 | 3 | 0.9029 | 19 |  |
| US-Vcp | P-NP switch | 6391 | 0.8947 | 0.6629 | -0.0170 | -1410.6 | 6 | 0.8970 | 19 |  |
| US-Wjs | Mean | 6425 | 0.3384 | 0.8509 | -0.0005 | -13913.3 | 3 | 0.3368 | 19 |  |
| US-Wjs | P-NP switch | 6425 | 0.3224 | 0.8646 | 0.0001 | -14532.4 | 6 | 0.3246 | 19 |  |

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
| US-Wkg | 6183 | 31.4 | 44.6 | 1.419 (1.233–1.636) | 42.9 | 44.3 | 43.8 |
| US-Whs | 3626 | 30.8 | 48.9 | 1.587 (1.321–1.914) | 45.9 | 47.7 | 47.5 |
| US-SRG | 2895 | 39.7 | 59.9 | 1.509 (1.400–1.613) | 56.9 | 59.8 | 58.2 |
| US-SRM | 7224 | 34.0 | 50.8 | 1.493 (1.345–1.635) | 49.0 | 50.9 | 49.7 |
| US-LS1 | 1635 | 30.3 | 45.8 | 1.513 (1.241–1.803) | 45.5 | 45.9 | 45.7 |
| US-LS2 | 1637 | 30.2 | 41.1 | 1.359 (1.142–1.638) | 40.4 | 41.1 | 40.5 |
| US-CMW | 7406 | 25.4 | 37.8 | 1.491 (1.341–1.628) | 31.7 | 37.8 |  |
| US-Mpj | 6395 | 37.4 | 46.3 | 1.236 (1.160–1.324) | 40.8 | 46.5 |  |
| US-Seg | 6629 | 25.3 | 36.0 | 1.422 (1.208–1.663) | 30.2 | 36.1 |  |
| US-Ses | 6348 | 24.8 | 35.4 | 1.426 (1.233–1.688) | 27.1 | 35.6 |  |
| US-Vcm | 6227 | 44.6 | 51.8 | 1.162 (1.116–1.217) | 48.0 | 52.1 |  |
| US-Vcp | 6391 | 44.2 | 48.8 | 1.104 (1.040–1.168) | 47.2 | 48.7 |  |
| US-Wjs | 6425 | 34.7 | 44.7 | 1.288 (1.188–1.399) | 40.5 | 44.8 |  |

## Parameters (`params.csv`)

- **Bounds:** the vendored ones (Fref [0, 10], a [0, 3], b4 [0, 0.2], n [1e-4, ∞)).
- **SEs:** standard errors are not meaningful for a parameter at a bound.
- **Secondary sites:** a is fixed at 0 (shown as "0 (fixed)").

| Site | Model | Fit | Days | Fref (SE) | a (SE) | b4 (SE) | n (SE) | At a bound |
|---|---|---|---|---|---|---|---|---|
| US-Wkg | Mean | All | 6183 | 0.8422 (0.0264) | 0.3503 (0.0095) | 0.0471 (0.0010) | 0.2460 (0.0064) | none |
| US-Wkg | P-NP switch | NonPulse | 4240 | 0.8862 (0.0325) | 0.3328 (0.0116) | 0.0490 (0.0012) | 0.1853 (0.0058) | none |
| US-Wkg | P-NP switch | Pulse | 1943 | 0.8404 (0.0463) | 0.2894 (0.0205) | 0.0465 (0.0016) | 0.3238 (0.0142) | none |
| US-Wkg | Threshold switch | Below (H < 0.53) | 4516 | 1.1537 (0.0372) | 0.2900 (0.0136) | 0.0429 (0.0011) | 0.1393 (0.0043) | none |
| US-Wkg | Threshold switch | Above (H >= 0.53) | 1667 | 0.5589 (0.0366) | 0.4208 (0.0373) | 0.0559 (0.0018) | 0.4412 (0.0191) | none |
| US-Whs | Mean | All | 3626 | 0.2237 (0.0085) | 0.5792 (0.0126) | 0.0586 (0.0011) | 0.2947 (0.0075) | none |
| US-Whs | P-NP switch | NonPulse | 2509 | 0.2290 (0.0112) | 0.6194 (0.0173) | 0.0575 (0.0015) | 0.2702 (0.0084) | none |
| US-Whs | P-NP switch | Pulse | 1117 | 0.2414 (0.0152) | 0.4581 (0.0251) | 0.0595 (0.0018) | 0.3424 (0.0150) | none |
| US-Whs | Threshold switch | Below (H < 0.34) | 2279 | 0.2317 (0.0120) | 0.6452 (0.0332) | 0.0666 (0.0017) | 0.1563 (0.0051) | none |
| US-Whs | Threshold switch | Above (H >= 0.34) | 1347 | 0.2420 (0.0142) | 0.4968 (0.0260) | 0.0565 (0.0016) | 0.3852 (0.0148) | none |
| US-SRG | Mean | All | 2895 | 0.5643 (0.0221) | 0.4719 (0.0079) | 0.0782 (0.0013) | 0.6147 (0.0218) | none |
| US-SRG | P-NP switch | NonPulse | 1746 | 0.5016 (0.0215) | 0.5420 (0.0088) | 0.0839 (0.0014) | 0.5634 (0.0266) | none |
| US-SRG | P-NP switch | Pulse | 1149 | 0.6943 (0.0459) | 0.3597 (0.0142) | 0.0725 (0.0023) | 0.6515 (0.0360) | none |
| US-SRG | Threshold switch | Below (H < 0.16) | 1074 | 0.7676 (0.0622) | 0.5285 (0.0228) | 0.0865 (0.0031) | 0.2217 (0.0146) | none |
| US-SRG | Threshold switch | Above (H >= 0.16) | 1821 | 0.5607 (0.0241) | 0.3728 (0.0129) | 0.0799 (0.0015) | 0.7349 (0.0306) | none |
| US-SRM | Mean | All | 7224 | 0.6355 (0.0188) | 0.4362 (0.0068) | 0.0595 (0.0009) | 0.2973 (0.0060) | none |
| US-SRM | P-NP switch | NonPulse | 4766 | 0.6721 (0.0246) | 0.4222 (0.0082) | 0.0629 (0.0011) | 0.2108 (0.0059) | none |
| US-SRM | P-NP switch | Pulse | 2458 | 0.7646 (0.0387) | 0.3744 (0.0139) | 0.0534 (0.0014) | 0.3361 (0.0105) | none |
| US-SRM | Threshold switch | Below (H < 0.44) | 4993 | 1.0704 (0.0387) | 0.2682 (0.0098) | 0.0509 (0.0011) | 0.1452 (0.0039) | none |
| US-SRM | Threshold switch | Above (H >= 0.44) | 2231 | 0.4195 (0.0216) | 0.5585 (0.0243) | 0.0664 (0.0013) | 0.4391 (0.0133) | none |
| US-LS1 | Mean | All | 1635 | 1.4806 (0.0670) | 0.3479 (0.0062) | 0.0591 (0.0016) | 0.3370 (0.0164) | none |
| US-LS1 | P-NP switch | NonPulse | 1140 | 1.7672 (0.0849) | 0.2933 (0.0077) | 0.0522 (0.0018) | 0.2708 (0.0139) | none |
| US-LS1 | P-NP switch | Pulse | 495 | 1.4633 (0.1352) | 0.3808 (0.0160) | 0.0585 (0.0033) | 0.3592 (0.0349) | none |
| US-LS1 | Threshold switch | Below (H < 0.75) | 1510 | 1.6264 (0.0694) | 0.3189 (0.0065) | 0.0554 (0.0015) | 0.2988 (0.0134) | none |
| US-LS1 | Threshold switch | Above (H >= 0.75) | 125 | 1.7354 (0.3630) | 0.0000 (0.1263) | 0.0686 (0.0079) | 0.5743 (0.1345) | a |
| US-LS2 | Mean | All | 1637 | 1.7946 (0.0910) | 0.1616 (0.0070) | 0.0309 (0.0018) | 0.1915 (0.0118) | none |
| US-LS2 | P-NP switch | NonPulse | 1142 | 2.3170 (0.1394) | 0.1026 (0.0089) | 0.0205 (0.0021) | 0.1434 (0.0110) | none |
| US-LS2 | P-NP switch | Pulse | 495 | 1.3261 (0.1192) | 0.2444 (0.0171) | 0.0407 (0.0031) | 0.2631 (0.0267) | none |
| US-LS2 | Threshold switch | Below (H < 0.53) | 1202 | 2.3491 (0.1315) | 0.1105 (0.0085) | 0.0203 (0.0020) | 0.1452 (0.0114) | none |
| US-LS2 | Threshold switch | Above (H >= 0.53) | 435 | 0.9092 (0.1073) | 0.2419 (0.0729) | 0.0549 (0.0034) | 0.3267 (0.0323) | none |
| US-CMW | Mean | All | 7406 | 4.5616 (0.1550) | 0 (fixed) | 0.0204 (0.0013) | 0.0869 (0.0039) | none |
| US-CMW | P-NP switch | NonPulse | 5527 | 2.8383 (0.1024) | 0 (fixed) | 0.0330 (0.0013) | 0.1395 (0.0057) | none |
| US-CMW | P-NP switch | Pulse | 1879 | 5.1893 (0.3940) | 0 (fixed) | 0.0201 (0.0030) | 0.1255 (0.0111) | none |
| US-Mpj | Mean | All | 6395 | 1.7510 (0.0250) | 0 (fixed) | 0.0499 (0.0007) | 0.1038 (0.0040) | none |
| US-Mpj | P-NP switch | NonPulse | 4001 | 1.5108 (0.0251) | 0 (fixed) | 0.0547 (0.0008) | 0.0904 (0.0042) | none |
| US-Mpj | P-NP switch | Pulse | 2394 | 2.0100 (0.0470) | 0 (fixed) | 0.0436 (0.0011) | 0.1685 (0.0087) | none |
| US-Seg | Mean | All | 6629 | 1.4451 (0.0356) | 0 (fixed) | 0.0284 (0.0010) | 0.0896 (0.0021) | none |
| US-Seg | P-NP switch | NonPulse | 4952 | 1.2237 (0.0361) | 0 (fixed) | 0.0346 (0.0012) | 0.0807 (0.0022) | none |
| US-Seg | P-NP switch | Pulse | 1677 | 1.4931 (0.0658) | 0 (fixed) | 0.0267 (0.0018) | 0.1549 (0.0065) | none |
| US-Ses | Mean | All | 6348 | 0.9986 (0.0294) | 0 (fixed) | 0.0245 (0.0012) | 0.1278 (0.0039) | none |
| US-Ses | P-NP switch | NonPulse | 4771 | 0.7441 (0.0273) | 0 (fixed) | 0.0343 (0.0015) | 0.1241 (0.0044) | none |
| US-Ses | P-NP switch | Pulse | 1577 | 1.3635 (0.0655) | 0 (fixed) | 0.0147 (0.0020) | 0.1763 (0.0098) | none |
| US-Vcm | Mean | All | 6227 | 1.2467 (0.0293) | 0 (fixed) | 0.0625 (0.0011) | 1.3243 (0.0788) | none |
| US-Vcm | P-NP switch | NonPulse | 3450 | 1.2919 (0.0428) | 0 (fixed) | 0.0585 (0.0015) | 0.9891 (0.0727) | none |
| US-Vcm | P-NP switch | Pulse | 2777 | 1.1113 (0.0372) | 0 (fixed) | 0.0682 (0.0016) | 2.7467 (0.3585) | none |
| US-Vcp | Mean | All | 6391 | 3.2614 (0.0452) | 0 (fixed) | 0.0468 (0.0008) | 0.3166 (0.0111) | none |
| US-Vcp | P-NP switch | NonPulse | 3565 | 2.9097 (0.0536) | 0 (fixed) | 0.0469 (0.0009) | 0.4305 (0.0202) | none |
| US-Vcp | P-NP switch | Pulse | 2826 | 3.5635 (0.0790) | 0 (fixed) | 0.0453 (0.0012) | 0.2635 (0.0154) | none |
| US-Wjs | Mean | All | 6425 | 1.8702 (0.0293) | 0 (fixed) | 0.0446 (0.0007) | 0.0775 (0.0030) | none |
| US-Wjs | P-NP switch | NonPulse | 4194 | 1.6853 (0.0301) | 0 (fixed) | 0.0476 (0.0008) | 0.0682 (0.0032) | none |
| US-Wjs | P-NP switch | Pulse | 2231 | 1.9005 (0.0522) | 0 (fixed) | 0.0435 (0.0012) | 0.1470 (0.0074) | none |

## Pulse days compared with the primary (Rule 4; `pulse_days_vs_primary.csv`)

This table covers all days of each site's period; the by-year rows are in the file.

| Site | Days | Pulse days, primary (P_F) | Pulse days, this variant | Days that differ | Primary only | Variant only |
|---|---|---|---|---|---|---|
| US-Wkg | 6210 | 2164 | 1947 | 1311 | 764 | 547 |
| US-Whs | 4748 | 1609 | 1466 | 901 | 522 | 379 |
| US-SRG | 3288 | 1423 | 1299 | 606 | 365 | 241 |
| US-SRM | 8036 | 3186 | 2765 | 1455 | 938 | 517 |
| US-LS1 | 1826 | 569 | 516 | 309 | 181 | 128 |
| US-LS2 | 1826 | 576 | 516 | 332 | 196 | 136 |
| US-CMW | 7670 | 2229 | 1961 | 1416 | 842 | 574 |
| US-Mpj | 6575 | 2815 | 2492 | 1429 | 876 | 553 |
| US-Seg | 6940 | 2015 | 1745 | 1408 | 839 | 569 |
| US-Ses | 6940 | 2012 | 1745 | 1381 | 824 | 557 |
| US-Vcm | 6940 | 3273 | 3233 | 1140 | 590 | 550 |
| US-Vcp | 6940 | 3377 | 3127 | 1328 | 789 | 539 |
| US-Wjs | 6940 | 2854 | 2437 | 1539 | 978 | 561 |

By year, for site-years with at least one day that differs:

| Site | Year | Days | Pulse days, primary | Pulse days, variant | Days that differ |
|---|---|---|---|---|---|
| US-SRM | 2004 | 366 | 128 | 129 | 97 |
| US-SRM | 2005 | 365 | 123 | 110 | 75 |
| US-SRM | 2006 | 365 | 96 | 103 | 27 |
| US-SRM | 2007 | 365 | 135 | 117 | 94 |
| US-SRM | 2008 | 366 | 156 | 129 | 71 |
| US-SRM | 2009 | 365 | 117 | 108 | 89 |
| US-SRM | 2010 | 365 | 149 | 129 | 50 |
| US-SRM | 2011 | 365 | 166 | 80 | 86 |
| US-SRM | 2012 | 366 | 121 | 106 | 65 |
| US-SRM | 2013 | 365 | 142 | 145 | 69 |
| US-SRM | 2014 | 365 | 146 | 133 | 33 |
| US-SRM | 2015 | 365 | 225 | 167 | 102 |
| US-SRM | 2016 | 366 | 150 | 113 | 73 |
| US-SRM | 2017 | 365 | 76 | 103 | 49 |
| US-SRM | 2018 | 365 | 186 | 170 | 42 |
| US-SRM | 2019 | 365 | 191 | 190 | 33 |
| US-SRM | 2020 | 366 | 116 | 121 | 93 |
| US-SRM | 2021 | 365 | 127 | 133 | 50 |
| US-SRM | 2022 | 365 | 168 | 149 | 65 |
| US-SRM | 2023 | 365 | 148 | 82 | 84 |
| US-SRM | 2024 | 366 | 179 | 134 | 59 |
| US-SRM | 2025 | 365 | 141 | 114 | 49 |
| US-Wkg | 2008 | 366 | 91 | 127 | 66 |
| US-Wkg | 2009 | 365 | 114 | 91 | 103 |
| US-Wkg | 2010 | 365 | 148 | 123 | 57 |
| US-Wkg | 2011 | 365 | 97 | 82 | 77 |
| US-Wkg | 2012 | 366 | 101 | 83 | 68 |
| US-Wkg | 2013 | 365 | 117 | 105 | 80 |
| US-Wkg | 2014 | 365 | 139 | 126 | 81 |
| US-Wkg | 2015 | 365 | 177 | 159 | 120 |
| US-Wkg | 2016 | 366 | 137 | 110 | 81 |
| US-Wkg | 2017 | 365 | 99 | 94 | 79 |
| US-Wkg | 2018 | 365 | 170 | 164 | 58 |
| US-Wkg | 2019 | 365 | 190 | 158 | 72 |
| US-Wkg | 2020 | 366 | 104 | 103 | 71 |
| US-Wkg | 2021 | 365 | 97 | 118 | 65 |
| US-Wkg | 2022 | 365 | 135 | 127 | 48 |
| US-Wkg | 2023 | 365 | 109 | 70 | 99 |
| US-Wkg | 2024 | 366 | 139 | 107 | 86 |
| US-Whs | 2007 | 365 | 125 | 125 | 34 |
| US-Whs | 2008 | 366 | 89 | 126 | 59 |
| US-Whs | 2009 | 365 | 103 | 83 | 58 |
| US-Whs | 2010 | 365 | 128 | 116 | 52 |
| US-Whs | 2011 | 365 | 108 | 74 | 78 |
| US-Whs | 2012 | 366 | 96 | 83 | 63 |
| US-Whs | 2013 | 365 | 133 | 105 | 90 |
| US-Whs | 2014 | 365 | 123 | 126 | 73 |
| US-Whs | 2015 | 365 | 153 | 145 | 118 |
| US-Whs | 2016 | 366 | 134 | 102 | 74 |
| US-Whs | 2017 | 365 | 72 | 90 | 78 |
| US-Whs | 2018 | 365 | 168 | 152 | 52 |
| US-Whs | 2019 | 365 | 177 | 139 | 72 |
| US-SRG | 2008 | 366 | 168 | 147 | 53 |
| US-SRG | 2009 | 365 | 114 | 135 | 71 |
| US-SRG | 2010 | 365 | 158 | 145 | 43 |
| US-SRG | 2011 | 365 | 171 | 133 | 78 |
| US-SRG | 2012 | 366 | 153 | 128 | 83 |
| US-SRG | 2013 | 365 | 135 | 163 | 86 |
| US-SRG | 2014 | 365 | 154 | 143 | 33 |
| US-SRG | 2015 | 365 | 211 | 167 | 78 |
| US-SRG | 2016 | 366 | 159 | 138 | 81 |
| US-LS1 | 2003 | 365 | 117 | 80 | 51 |
| US-LS1 | 2004 | 366 | 144 | 120 | 66 |
| US-LS1 | 2005 | 365 | 89 | 102 | 67 |
| US-LS1 | 2006 | 365 | 102 | 98 | 62 |
| US-LS1 | 2007 | 365 | 117 | 116 | 63 |
| US-LS2 | 2003 | 365 | 105 | 80 | 67 |
| US-LS2 | 2004 | 366 | 137 | 120 | 71 |
| US-LS2 | 2005 | 365 | 99 | 102 | 73 |
| US-LS2 | 2006 | 365 | 99 | 98 | 63 |
| US-LS2 | 2007 | 365 | 136 | 116 | 58 |
| US-CMW | 2001 | 365 | 121 | 122 | 123 |
| US-CMW | 2002 | 365 | 101 | 56 | 67 |
| US-CMW | 2003 | 365 | 107 | 83 | 64 |
| US-CMW | 2004 | 366 | 136 | 81 | 83 |
| US-CMW | 2005 | 365 | 90 | 87 | 69 |
| US-CMW | 2006 | 365 | 89 | 106 | 45 |
| US-CMW | 2007 | 365 | 121 | 102 | 65 |
| US-CMW | 2008 | 366 | 66 | 99 | 71 |
| US-CMW | 2009 | 365 | 52 | 80 | 88 |
| US-CMW | 2010 | 365 | 107 | 94 | 41 |
| US-CMW | 2011 | 365 | 85 | 61 | 52 |
| US-CMW | 2012 | 366 | 101 | 79 | 54 |
| US-CMW | 2013 | 365 | 110 | 70 | 70 |
| US-CMW | 2014 | 365 | 116 | 108 | 64 |
| US-CMW | 2015 | 365 | 156 | 125 | 79 |
| US-CMW | 2016 | 366 | 112 | 75 | 57 |
| US-CMW | 2017 | 365 | 61 | 80 | 71 |
| US-CMW | 2018 | 365 | 136 | 131 | 53 |
| US-CMW | 2019 | 365 | 153 | 120 | 67 |
| US-CMW | 2020 | 366 | 112 | 87 | 63 |
| US-CMW | 2021 | 365 | 97 | 115 | 70 |
| US-Mpj | 2008 | 366 | 182 | 172 | 70 |
| US-Mpj | 2009 | 365 | 140 | 159 | 99 |
| US-Mpj | 2010 | 365 | 184 | 180 | 88 |
| US-Mpj | 2011 | 365 | 134 | 107 | 63 |
| US-Mpj | 2012 | 366 | 83 | 87 | 60 |
| US-Mpj | 2013 | 365 | 120 | 133 | 99 |
| US-Mpj | 2014 | 365 | 139 | 125 | 58 |
| US-Mpj | 2015 | 365 | 227 | 211 | 106 |
| US-Mpj | 2016 | 366 | 151 | 112 | 75 |
| US-Mpj | 2017 | 365 | 172 | 125 | 97 |
| US-Mpj | 2018 | 365 | 170 | 155 | 69 |
| US-Mpj | 2019 | 365 | 168 | 134 | 96 |
| US-Mpj | 2020 | 366 | 130 | 113 | 43 |
| US-Mpj | 2021 | 365 | 119 | 136 | 95 |
| US-Mpj | 2022 | 365 | 191 | 147 | 74 |
| US-Mpj | 2023 | 365 | 127 | 92 | 81 |
| US-Mpj | 2024 | 366 | 196 | 153 | 87 |
| US-Mpj | 2025 | 365 | 182 | 151 | 69 |
| US-Seg | 2008 | 366 | 87 | 86 | 29 |
| US-Seg | 2009 | 365 | 141 | 91 | 128 |
| US-Seg | 2010 | 365 | 96 | 115 | 63 |
| US-Seg | 2011 | 365 | 63 | 65 | 60 |
| US-Seg | 2012 | 366 | 114 | 47 | 103 |
| US-Seg | 2013 | 365 | 98 | 78 | 78 |
| US-Seg | 2014 | 365 | 90 | 56 | 50 |
| US-Seg | 2015 | 365 | 155 | 146 | 127 |
| US-Seg | 2016 | 366 | 89 | 74 | 89 |
| US-Seg | 2017 | 365 | 110 | 96 | 62 |
| US-Seg | 2018 | 365 | 130 | 115 | 77 |
| US-Seg | 2019 | 365 | 160 | 118 | 80 |
| US-Seg | 2020 | 366 | 81 | 107 | 56 |
| US-Seg | 2021 | 365 | 65 | 109 | 84 |
| US-Seg | 2022 | 365 | 111 | 108 | 53 |
| US-Seg | 2023 | 365 | 64 | 79 | 79 |
| US-Seg | 2024 | 366 | 128 | 101 | 93 |
| US-Seg | 2025 | 365 | 139 | 60 | 97 |
| US-Ses | 2007 | 365 | 88 | 94 | 6 |
| US-Ses | 2008 | 366 | 93 | 86 | 77 |
| US-Ses | 2009 | 365 | 129 | 91 | 108 |
| US-Ses | 2010 | 365 | 107 | 115 | 52 |
| US-Ses | 2011 | 365 | 52 | 65 | 61 |
| US-Ses | 2012 | 366 | 79 | 47 | 68 |
| US-Ses | 2013 | 365 | 93 | 78 | 69 |
| US-Ses | 2014 | 365 | 95 | 56 | 75 |
| US-Ses | 2015 | 365 | 130 | 146 | 158 |
| US-Ses | 2016 | 366 | 119 | 74 | 87 |
| US-Ses | 2017 | 365 | 108 | 96 | 80 |
| US-Ses | 2018 | 365 | 134 | 115 | 59 |
| US-Ses | 2019 | 365 | 123 | 118 | 53 |
| US-Ses | 2020 | 366 | 92 | 107 | 51 |
| US-Ses | 2021 | 365 | 72 | 109 | 75 |
| US-Ses | 2022 | 365 | 120 | 108 | 48 |
| US-Ses | 2023 | 365 | 106 | 79 | 65 |
| US-Ses | 2024 | 366 | 140 | 101 | 99 |
| US-Ses | 2025 | 365 | 132 | 60 | 90 |
| US-Vcm | 2010 | 365 | 184 | 185 | 15 |
| US-Vcm | 2011 | 365 | 223 | 146 | 135 |
| US-Vcm | 2012 | 366 | 159 | 137 | 84 |
| US-Vcm | 2013 | 365 | 183 | 157 | 54 |
| US-Vcm | 2014 | 365 | 133 | 156 | 25 |
| US-Vcm | 2015 | 365 | 203 | 239 | 126 |
| US-Vcm | 2016 | 366 | 131 | 161 | 134 |
| US-Vcm | 2017 | 365 | 147 | 169 | 88 |
| US-Vcm | 2018 | 365 | 166 | 159 | 79 |
| US-Vcm | 2019 | 365 | 234 | 210 | 74 |
| US-Vcm | 2020 | 366 | 154 | 148 | 46 |
| US-Vcm | 2021 | 365 | 128 | 141 | 35 |
| US-Vcm | 2022 | 365 | 186 | 158 | 78 |
| US-Vcm | 2023 | 365 | 168 | 174 | 94 |
| US-Vcm | 2024 | 366 | 183 | 202 | 73 |
| US-Vcp | 2010 | 365 | 196 | 171 | 31 |
| US-Vcp | 2011 | 365 | 189 | 147 | 80 |
| US-Vcp | 2012 | 366 | 144 | 89 | 103 |
| US-Vcp | 2013 | 365 | 189 | 145 | 64 |
| US-Vcp | 2014 | 365 | 167 | 145 | 70 |
| US-Vcp | 2015 | 365 | 259 | 238 | 83 |
| US-Vcp | 2016 | 366 | 155 | 173 | 110 |
| US-Vcp | 2017 | 365 | 181 | 148 | 93 |
| US-Vcp | 2018 | 365 | 184 | 143 | 91 |
| US-Vcp | 2019 | 365 | 238 | 215 | 75 |
| US-Vcp | 2020 | 366 | 133 | 162 | 81 |
| US-Vcp | 2021 | 365 | 150 | 138 | 62 |
| US-Vcp | 2022 | 365 | 163 | 157 | 80 |
| US-Vcp | 2023 | 365 | 211 | 150 | 111 |
| US-Vcp | 2024 | 366 | 202 | 211 | 85 |
| US-Vcp | 2025 | 365 | 73 | 152 | 109 |
| US-Wjs | 2007 | 365 | 174 | 164 | 74 |
| US-Wjs | 2008 | 366 | 157 | 158 | 31 |
| US-Wjs | 2009 | 365 | 120 | 119 | 95 |
| US-Wjs | 2010 | 365 | 174 | 176 | 54 |
| US-Wjs | 2011 | 365 | 127 | 98 | 71 |
| US-Wjs | 2012 | 366 | 105 | 73 | 80 |
| US-Wjs | 2013 | 365 | 119 | 106 | 75 |
| US-Wjs | 2014 | 365 | 165 | 99 | 98 |
| US-Wjs | 2015 | 365 | 216 | 192 | 108 |
| US-Wjs | 2016 | 366 | 176 | 100 | 122 |
| US-Wjs | 2017 | 365 | 124 | 121 | 81 |
| US-Wjs | 2018 | 365 | 128 | 173 | 111 |
| US-Wjs | 2019 | 365 | 153 | 123 | 94 |
| US-Wjs | 2020 | 366 | 111 | 107 | 46 |
| US-Wjs | 2021 | 365 | 133 | 132 | 83 |
| US-Wjs | 2022 | 365 | 173 | 149 | 60 |
| US-Wjs | 2023 | 365 | 157 | 57 | 134 |
| US-Wjs | 2024 | 366 | 174 | 146 | 64 |
| US-Wjs | 2025 | 365 | 168 | 144 | 58 |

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

