# P4 fits: Variant (b): DT RECO and GPP (not US-Vcm, Rule 9)

Prompt: `logs/prompts/2026-12-16_P4-fits.md`. Results only. Tables are in this folder; no daily values.

Fits: `R/12_p4_fits.R b_dt`. Report and figures: `R/13_p4_reports.R b_dt`. All models were fitted by the vendored Fsoil code (`R/vendor/`, unchanged) through `R/fsoil_adapter.R` and `R/p4_engine.R`.

## Settings by site (`inputs.csv`)

- **Fitted days:** RECO, GPP, the temperature driver and (core and sensitivity sites) the moisture index are all present, after exclusions.
- **X_ref:** the P2 index reference (`sm_index_ref`). GPPmax is the maximum of the GPP series over the period.
- **Pulses:** computed from the rain series on the whole driver record, then restricted to the period.

| Site | Group | Period | RECO | GPP | T | Moisture | X_ref | Pulse rain | Fitted days | GPPmax |
|---|---|---|---|---|---|---|---|---|---|---|
| US-Wkg | core | 2008-01-01 to 2024-12-31 | RECO_DT_VUT | GPP_DT_VUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.3079 | P_F | 6183 | 7.435 |
| US-Whs | core | 2007-01-01 to 2019-12-31 | RECO_DT_CUT | GPP_DT_CUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2129 | P_F | 4536 | 4.469 |
| US-SRG | core | 2008-01-01 to 2016-12-31 | RECO_DT_VUT | GPP_DT_VUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2334 | P_F | 2895 | 11.182 |
| US-SRM | core | 2004-01-01 to 2025-12-31 | RECO_DT_VUT | GPP_DT_VUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2665 | P_F | 7224 | 8.808 |
| US-LS1 | sensitivity | 2003-01-01 to 2007-12-31 | RECO_DT_VUT | GPP_DT_VUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2759 | P_F | 1635 | 9.411 |
| US-LS2 | sensitivity | 2003-01-01 to 2007-12-31 | RECO_DT_VUT | GPP_DT_VUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2882 | P_F | 1637 | 10.901 |
| US-CMW | secondary | 2001-01-01 to 2021-12-31 | RECO_DT_VUT | GPP_DT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_F | 7406 | 12.956 |
| US-Mpj | secondary | 2008-01-01 to 2025-12-31 | RECO_DT_VUT | GPP_DT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_F | 6395 | 5.347 |
| US-Seg | secondary | 2007-01-01 to 2025-12-31 | RECO_DT_VUT | GPP_DT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_F | 6629 | 4.736 |
| US-Ses | secondary | 2007-01-01 to 2025-12-31 | RECO_DT_VUT | GPP_DT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_F | 6348 | 3.455 |
| US-Vcp | secondary | 2007-01-01 to 2025-12-31 | RECO_DT_VUT | GPP_DT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_F | 6391 | 11.753 |
| US-Wjs | secondary | 2007-01-01 to 2025-12-31 | RECO_DT_VUT | GPP_DT_VUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_F | 6425 | 6.862 |

## Fit problems (`fit_problems.csv`; also in `logs/unknown_log.csv`)

Bounds and sites were not changed (prompt item 6).

| Site | Problem | Detail |
|---|---|---|
| US-SRM | parameter at a bound | P-NP switch NonPulse: a |
| US-SRM | site-year with < 90 fitted days (not a CV test fold; any fitted days stay in training) | 2017: 0 fitted of 365 days (days present: moisture_index 0); 2018: 0 fitted of 365 days (days present: temperature 354, moisture_index 0) |
| US-Whs | parameter at a bound | P-NP switch NonPulse: a; Threshold switch Below (H < 0.17): a |
| US-LS1 | parameter at a bound | Threshold switch Above (H >= 0.83): a |
| US-Ses | site-year with < 90 fitted days (not a CV test fold; any fitted days stay in training) | 2022: 0 fitted of 365 days (days present: RECO 0, GPP 0, temperature 358) |

## Core sites: metrics (`metrics.csv`)

- **R²** is the Nash–Sutcliffe form; **MBE** is predicted minus observed (µmol m⁻² s⁻¹).
- **AIC:** least squares with k = 4 (Mean), 8 (P-NP) and 9 (threshold; on the switch RSS).
- **CV RMSE:** the mean of the leave-one-year-out fold RMSEs over test years with ≥ 90 fitted days; nested for the threshold.
- **Skipped years** stay in every training set.

| Site | Model | N | RMSE | R² | MBE | AIC | k | CV RMSE | Folds used | Years skipped (fitted days) |
|---|---|---|---|---|---|---|---|---|---|---|
| US-Wkg | Mean | 6183 | 0.4392 | 0.7893 | 0.0117 | -10167.1 | 4 | 0.4339 | 17 |  |
| US-Wkg | P-NP switch | 6183 | 0.4262 | 0.8016 | -0.0056 | -10531.2 | 8 | 0.4247 | 17 |  |
| US-Wkg | Threshold switch | 6183 | 0.4283 | 0.7996 | 0.0073 | -10467.2 | 9 | 0.4274 | 17 |  |
| US-Whs | Mean | 4536 | 0.3071 | 0.7778 | -0.0004 | -10703.5 | 4 | 0.3127 | 13 |  |
| US-Whs | P-NP switch | 4536 | 0.2992 | 0.7891 | -0.0044 | -10931.5 | 8 | 0.3088 | 13 |  |
| US-Whs | Threshold switch | 4536 | 0.2993 | 0.7889 | -0.0007 | -10926.5 | 9 | 0.3112 | 13 |  |
| US-SRG | Mean | 2895 | 0.5147 | 0.8403 | 0.0379 | -3838.1 | 4 | 0.4998 | 9 |  |
| US-SRG | P-NP switch | 2895 | 0.4830 | 0.8593 | 0.0106 | -4197.9 | 8 | 0.4830 | 9 |  |
| US-SRG | Threshold switch | 2895 | 0.4829 | 0.8594 | 0.0278 | -4197.0 | 9 | 0.4860 | 9 |  |
| US-SRM | Mean | 7224 | 0.4690 | 0.7603 | 0.0091 | -10932.3 | 4 | 0.4555 | 20 | 2017 (0 d); 2018 (0 d) |
| US-SRM | P-NP switch | 7224 | 0.4495 | 0.7798 | 0.0006 | -11537.8 | 8 | 0.4444 | 20 | 2017 (0 d); 2018 (0 d) |
| US-SRM | Threshold switch | 7224 | 0.4421 | 0.7870 | 0.0047 | -11775.7 | 9 | 0.4358 | 20 | 2017 (0 d); 2018 (0 d) |

## Sensitivity sites (US-LS1, US-LS2): metrics (`metrics.csv`)

- **R²** is the Nash–Sutcliffe form; **MBE** is predicted minus observed (µmol m⁻² s⁻¹).
- **AIC:** least squares with k = 4 (Mean), 8 (P-NP) and 9 (threshold; on the switch RSS).
- **CV RMSE:** the mean of the leave-one-year-out fold RMSEs over test years with ≥ 90 fitted days; nested for the threshold.
- **Skipped years** stay in every training set.

| Site | Model | N | RMSE | R² | MBE | AIC | k | CV RMSE | Folds used | Years skipped (fitted days) |
|---|---|---|---|---|---|---|---|---|---|---|
| US-LS1 | Mean | 1635 | 0.6323 | 0.8885 | 0.0001 | -1491.1 | 4 | 0.6446 | 5 |  |
| US-LS1 | P-NP switch | 1635 | 0.6203 | 0.8927 | -0.0058 | -1545.4 | 8 | 0.6515 | 5 |  |
| US-LS1 | Threshold switch | 1635 | 0.5981 | 0.9002 | -0.0010 | -1663.0 | 9 | 0.6292 | 5 |  |
| US-LS2 | Mean | 1637 | 0.5960 | 0.8720 | -0.0124 | -1686.2 | 4 | 0.6092 | 5 |  |
| US-LS2 | P-NP switch | 1637 | 0.5809 | 0.8784 | -0.0103 | -1762.4 | 8 | 0.6034 | 5 |  |
| US-LS2 | Threshold switch | 1637 | 0.5784 | 0.8795 | -0.0114 | -1774.3 | 9 | 0.6102 | 5 |  |

## Secondary sites (Rule 14: Mean and P-NP; T = TA_F; a fixed at 0): metrics (`metrics.csv`)

- **R²** is the Nash–Sutcliffe form; **MBE** is predicted minus observed (µmol m⁻² s⁻¹).
- **AIC:** least squares with k = 3 (Mean) and 6 (P-NP), since a is fixed at 0.
- **CV RMSE:** the mean of the leave-one-year-out fold RMSEs over test years with ≥ 90 fitted days; nested for the threshold.
- **Skipped years** stay in every training set.

| Site | Model | N | RMSE | R² | MBE | AIC | k | CV RMSE | Folds used | Years skipped (fitted days) |
|---|---|---|---|---|---|---|---|---|---|---|
| US-CMW | Mean | 7406 | 1.2429 | 0.6312 | -0.0052 | 3227.3 | 3 | 1.2319 | 21 |  |
| US-CMW | P-NP switch | 7406 | 1.1462 | 0.6864 | 0.0027 | 2032.5 | 6 | 1.1455 | 21 |  |
| US-Mpj | Mean | 6395 | 0.5225 | 0.7368 | -0.0060 | -8297.4 | 3 | 0.5192 | 18 |  |
| US-Mpj | P-NP switch | 6395 | 0.4880 | 0.7704 | -0.0019 | -9165.0 | 6 | 0.4874 | 18 |  |
| US-Seg | Mean | 6629 | 0.2790 | 0.7187 | -0.0050 | -16916.6 | 3 | 0.2736 | 19 |  |
| US-Seg | P-NP switch | 6629 | 0.2616 | 0.7529 | -0.0033 | -17767.7 | 6 | 0.2577 | 19 |  |
| US-Ses | Mean | 6348 | 0.3353 | 0.3189 | -0.0034 | -13866.6 | 3 | 0.3274 | 18 | 2022 (0 d) |
| US-Ses | P-NP switch | 6348 | 0.3194 | 0.3820 | -0.0009 | -14477.6 | 6 | 0.3139 | 18 | 2022 (0 d) |
| US-Vcp | Mean | 6391 | 1.1426 | 0.7056 | -0.0357 | 1709.7 | 3 | 1.1402 | 19 |  |
| US-Vcp | P-NP switch | 6391 | 1.1232 | 0.7155 | -0.0356 | 1497.6 | 6 | 1.1267 | 19 |  |
| US-Wjs | Mean | 6425 | 0.4204 | 0.8215 | -0.0024 | -11128.4 | 3 | 0.4181 | 19 |  |
| US-Wjs | P-NP switch | 6425 | 0.3926 | 0.8444 | -0.0033 | -12001.2 | 6 | 0.3928 | 19 |  |

## Threshold cutoffs (`cutoffs.csv`)

The cutoff is in index units. It is converted to % VWC only where one sensor gives the index on ≥ 90% of fitted days, using that sensor's P2 scaling: VWC = p01 + cutoff × (p99 − p01).

| Site | Full-data cutoff (index) | % VWC | Days below / above | Share of fitted days from one sensor | Fold cutoffs (held-out year: cutoff) |
|---|---|---|---|---|---|
| US-Wkg | 0.59 |  | 4820 / 1363 | 0.000 | 2008: 0.62; 2009: 0.59; 2010: 0.61; 2011: 0.59; 2012: 0.59; 2013: 0.59; 2014: 0.61; 2015: 0.59; 2016: 0.59; 2017: 0.59; 2018: 0.59; 2019: 0.59; 2020: 0.59; 2021: 0.59; 2022: 0.59; 2023: 0.59; 2024: 0.59 |
| US-Whs | 0.17 |  | 1640 / 2896 | 0.030 | 2007: 0.17; 2008: 0.17; 2009: 0.17; 2010: 0.17; 2011: 0.17; 2012: 0.17; 2013: 0.17; 2014: 0.17; 2015: 0.17; 2016: 0.17; 2017: 0.22; 2018: 0.17; 2019: 0.17 |
| US-SRG | 0.11 | 4.21 | 792 / 2103 | 1.000 | 2008: 0.14; 2009: 0.11; 2010: 0.11; 2011: 0.11; 2012: 0.11; 2013: 0.11; 2014: 0.11; 2015: 0.11; 2016: 0.11 |
| US-SRM | 0.45 | 5.64 | 5060 / 2164 | 1.000 | 2004: 0.45; 2005: 0.45; 2006: 0.47; 2007: 0.45; 2008: 0.45; 2009: 0.45; 2010: 0.45; 2011: 0.45; 2012: 0.45; 2013: 0.45; 2014: 0.45; 2015: 0.45; 2016: 0.45; 2019: 0.45; 2020: 0.45; 2021: 0.45; 2022: 0.45; 2023: 0.45; 2024: 0.45; 2025: 0.45 |
| US-LS1 | 0.83 | 20.29 | 1555 / 80 | 1.000 | 2003: 0.83; 2004: 0.83; 2005: 0.75; 2006: 0.83; 2007: 0.92 |
| US-LS2 | 0.42 | 7.78 | 1053 / 584 | 1.000 | 2003: 0.42; 2004: 0.42; 2005: 0.19; 2006: 0.23; 2007: 0.17 |

## Pulse share, pooled over each site's years (`pulse_share.csv`)

- **Day set:** fitted days.
- **Pulse day:** `max_pulse_duration > 0`.
- **Observed share ratio:** the share of Reco divided by the share of days. Its 95% CI is the vendored year-block bootstrap (R/19, 2000 resamples, seed 2026).
- **Predicted shares** use each model's predicted Reco on the same days.
- **By year and by season:** in `pulse_share.csv` and `pulse_share_seasons_pooled.csv`.

| Site | Days | Pulse days (%) | Observed share of Reco (%) | Observed share ratio (95% CI) | Mean (%) | P-NP (%) | Threshold (%) |
|---|---|---|---|---|---|---|---|
| US-Wkg | 6183 | 35.0 | 64.7 | 1.852 (1.662–2.065) | 61.8 | 66.0 | 63.7 |
| US-Whs | 4536 | 34.0 | 64.6 | 1.902 (1.669–2.166) | 63.2 | 65.6 | 63.1 |
| US-SRG | 2895 | 42.5 | 72.2 | 1.701 (1.541–1.877) | 68.2 | 73.0 | 69.8 |
| US-SRM | 7224 | 39.7 | 62.8 | 1.582 (1.452–1.713) | 60.5 | 63.5 | 61.1 |
| US-LS1 | 1635 | 32.5 | 55.6 | 1.709 (1.405–2.072) | 54.8 | 56.1 | 55.1 |
| US-LS2 | 1637 | 33.4 | 53.1 | 1.591 (1.266–1.983) | 53.9 | 53.0 | 53.9 |
| US-CMW | 7406 | 29.3 | 51.8 | 1.765 (1.596–1.941) | 45.0 | 51.7 |  |
| US-Mpj | 6395 | 42.7 | 59.5 | 1.392 (1.303–1.505) | 53.3 | 59.6 |  |
| US-Seg | 6629 | 28.9 | 55.6 | 1.923 (1.700–2.165) | 47.5 | 56.2 |  |
| US-Ses | 6348 | 28.6 | 47.5 | 1.660 (1.468–1.901) | 38.6 | 47.4 |  |
| US-Vcp | 6391 | 48.0 | 57.0 | 1.188 (1.110–1.273) | 55.1 | 57.1 |  |
| US-Wjs | 6425 | 40.9 | 64.3 | 1.573 (1.475–1.683) | 58.5 | 64.7 |  |

## Parameters (`params.csv`)

- **Bounds:** the vendored ones (Fref [0, 10], a [0, 3], b4 [0, 0.2], n [1e-4, ∞)).
- **SEs:** standard errors are not meaningful for a parameter at a bound.
- **Secondary sites:** a is fixed at 0 (shown as "0 (fixed)").

| Site | Model | Fit | Days | Fref (SE) | a (SE) | b4 (SE) | n (SE) | At a bound |
|---|---|---|---|---|---|---|---|---|
| US-Wkg | Mean | All | 6183 | 1.3373 (0.0577) | 0.2123 (0.0122) | 0.0446 (0.0014) | 0.1227 (0.0047) | none |
| US-Wkg | P-NP switch | NonPulse | 4022 | 1.0881 (0.0445) | 0.2213 (0.0150) | 0.0608 (0.0014) | 0.0685 (0.0028) | none |
| US-Wkg | P-NP switch | Pulse | 2161 | 1.4553 (0.1156) | 0.1969 (0.0266) | 0.0398 (0.0024) | 0.1806 (0.0107) | none |
| US-Wkg | Threshold switch | Below (H < 0.59) | 4820 | 1.4661 (0.0599) | 0.1431 (0.0146) | 0.0457 (0.0014) | 0.0797 (0.0034) | none |
| US-Wkg | Threshold switch | Above (H >= 0.59) | 1363 | 0.7268 (0.0882) | 0.4584 (0.0670) | 0.0546 (0.0032) | 0.2735 (0.0200) | none |
| US-Whs | Mean | All | 4536 | 0.6176 (0.0290) | 0.3359 (0.0136) | 0.0474 (0.0013) | 0.1804 (0.0063) | none |
| US-Whs | P-NP switch | NonPulse | 2996 | 0.5836 (0.0304) | 0.0000 (0.0197) | 0.0583 (0.0016) | 0.0971 (0.0046) | a |
| US-Whs | P-NP switch | Pulse | 1540 | 0.6499 (0.0550) | 0.3931 (0.0267) | 0.0429 (0.0023) | 0.2132 (0.0117) | none |
| US-Whs | Threshold switch | Below (H < 0.17) | 1640 | 0.4317 (0.0339) | 0.0000 (0.0307) | 0.0737 (0.0021) | 0.0796 (0.0046) | a |
| US-Whs | Threshold switch | Above (H >= 0.17) | 2896 | 0.5967 (0.0350) | 0.4298 (0.0192) | 0.0451 (0.0016) | 0.1835 (0.0078) | none |
| US-SRG | Mean | All | 2895 | 0.6237 (0.0340) | 0.4428 (0.0103) | 0.0847 (0.0019) | 0.3217 (0.0136) | none |
| US-SRG | P-NP switch | NonPulse | 1666 | 2.4530 (0.1572) | 0.0940 (0.0214) | 0.0495 (0.0032) | 0.0385 (0.0025) | none |
| US-SRG | P-NP switch | Pulse | 1229 | 0.6625 (0.0536) | 0.3800 (0.0170) | 0.0821 (0.0028) | 0.4085 (0.0237) | none |
| US-SRG | Threshold switch | Below (H < 0.11) | 792 | 2.2377 (0.2452) | 0.0880 (0.0257) | 0.0617 (0.0048) | 0.0176 (0.0020) | none |
| US-SRG | Threshold switch | Above (H >= 0.11) | 2103 | 0.5452 (0.0311) | 0.4117 (0.0132) | 0.0894 (0.0020) | 0.3982 (0.0184) | none |
| US-SRM | Mean | All | 7224 | 0.7144 (0.0282) | 0.3440 (0.0084) | 0.0611 (0.0012) | 0.2182 (0.0059) | none |
| US-SRM | P-NP switch | NonPulse | 4357 | 1.0218 (0.0581) | 0.0000 (0.0121) | 0.0521 (0.0019) | 0.0964 (0.0040) | a |
| US-SRM | P-NP switch | Pulse | 2867 | 0.7011 (0.0421) | 0.4175 (0.0168) | 0.0584 (0.0017) | 0.2828 (0.0102) | none |
| US-SRM | Threshold switch | Below (H < 0.45) | 5060 | 0.9632 (0.0453) | 0.0840 (0.0096) | 0.0577 (0.0014) | 0.0987 (0.0035) | none |
| US-SRM | Threshold switch | Above (H >= 0.45) | 2164 | 0.3688 (0.0259) | 0.6718 (0.0301) | 0.0702 (0.0018) | 0.3740 (0.0150) | none |
| US-LS1 | Mean | All | 1635 | 1.2543 (0.0692) | 0.3390 (0.0075) | 0.0634 (0.0020) | 0.3053 (0.0200) | none |
| US-LS1 | P-NP switch | NonPulse | 1103 | 1.0018 (0.0745) | 0.2937 (0.0121) | 0.0695 (0.0029) | 0.3276 (0.0263) | none |
| US-LS1 | P-NP switch | Pulse | 532 | 1.5149 (0.1490) | 0.3534 (0.0192) | 0.0554 (0.0036) | 0.3081 (0.0374) | none |
| US-LS1 | Threshold switch | Below (H < 0.83) | 1555 | 0.9013 (0.0488) | 0.3560 (0.0078) | 0.0744 (0.0019) | 0.4278 (0.0271) | none |
| US-LS1 | Threshold switch | Above (H >= 0.83) | 80 | 4.7916 (1.7108) | 0.0000 (0.2125) | 0.0291 (0.0132) | 0.1590 (0.0672) | a |
| US-LS2 | Mean | All | 1637 | 2.0459 (0.1281) | 0.2345 (0.0082) | 0.0456 (0.0021) | 0.0893 (0.0089) | none |
| US-LS2 | P-NP switch | NonPulse | 1091 | 2.5221 (0.2302) | 0.1676 (0.0138) | 0.0367 (0.0033) | 0.0739 (0.0093) | none |
| US-LS2 | P-NP switch | Pulse | 546 | 1.6350 (0.1707) | 0.3558 (0.0222) | 0.0516 (0.0035) | 0.0945 (0.0181) | none |
| US-LS2 | Threshold switch | Below (H < 0.42) | 1053 | 2.4123 (0.1711) | 0.1525 (0.0101) | 0.0369 (0.0024) | 0.0687 (0.0095) | none |
| US-LS2 | Threshold switch | Above (H >= 0.42) | 584 | 1.7097 (0.2023) | 0.2543 (0.0523) | 0.0529 (0.0038) | 0.1172 (0.0171) | none |
| US-CMW | Mean | All | 7406 | 5.0147 (0.2355) | 0 (fixed) | 0.0200 (0.0018) | 0.0625 (0.0049) | none |
| US-CMW | P-NP switch | NonPulse | 5233 | 1.8009 (0.0856) | 0 (fixed) | 0.0448 (0.0016) | 0.2494 (0.0130) | none |
| US-CMW | P-NP switch | Pulse | 2173 | 7.5688 (0.7417) | 0 (fixed) | 0.0090 (0.0038) | 0.0542 (0.0116) | none |
| US-Mpj | Mean | All | 6395 | 1.8434 (0.0317) | 0 (fixed) | 0.0532 (0.0009) | 0.0430 (0.0037) | none |
| US-Mpj | P-NP switch | NonPulse | 3662 | 1.6548 (0.0294) | 0 (fixed) | 0.0475 (0.0010) | 0.0607 (0.0047) | none |
| US-Mpj | P-NP switch | Pulse | 2733 | 2.0296 (0.0574) | 0 (fixed) | 0.0495 (0.0014) | 0.0997 (0.0079) | none |
| US-Seg | Mean | All | 6629 | 1.5210 (0.0503) | 0 (fixed) | 0.0300 (0.0014) | 0.0656 (0.0025) | none |
| US-Seg | P-NP switch | NonPulse | 4712 | 1.3602 (0.0495) | 0 (fixed) | 0.0256 (0.0015) | 0.0671 (0.0028) | none |
| US-Seg | P-NP switch | Pulse | 1917 | 1.5693 (0.0891) | 0 (fixed) | 0.0287 (0.0023) | 0.1415 (0.0083) | none |
| US-Ses | Mean | All | 6348 | 1.1856 (0.0501) | 0 (fixed) | 0.0229 (0.0017) | 0.1351 (0.0067) | none |
| US-Ses | P-NP switch | NonPulse | 4533 | 0.8829 (0.0501) | 0 (fixed) | 0.0120 (0.0017) | 0.2497 (0.0191) | none |
| US-Ses | P-NP switch | Pulse | 1815 | 1.0655 (0.0832) | 0 (fixed) | 0.0303 (0.0030) | 0.2300 (0.0200) | none |
| US-Vcp | Mean | All | 6391 | 4.0199 (0.0713) | 0 (fixed) | 0.0564 (0.0011) | 0.0615 (0.0051) | none |
| US-Vcp | P-NP switch | NonPulse | 3322 | 3.1851 (0.0771) | 0 (fixed) | 0.0635 (0.0014) | 0.1183 (0.0087) | none |
| US-Vcp | P-NP switch | Pulse | 3069 | 4.9624 (0.1284) | 0 (fixed) | 0.0470 (0.0015) | 0.0244 (0.0071) | none |
| US-Wjs | Mean | All | 6425 | 1.9344 (0.0406) | 0 (fixed) | 0.0512 (0.0009) | 0.0229 (0.0025) | none |
| US-Wjs | P-NP switch | NonPulse | 3800 | 1.5296 (0.0379) | 0 (fixed) | 0.0533 (0.0011) | 0.0325 (0.0035) | none |
| US-Wjs | P-NP switch | Pulse | 2625 | 2.0426 (0.0664) | 0 (fixed) | 0.0477 (0.0014) | 0.0844 (0.0060) | none |

## Figures

- `figures/fig_summary.png`: pooled pulse share of Reco (observed and predicted per model) and CV RMSE per model, by site.
- `figures/fig_pulse_share_<SITE>.png`: observed and predicted annual pulse share by year, Fsoil Fig. 9 style (12 sites).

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

![US-Vcp](figures/fig_pulse_share_US-Vcp.png)

![US-Wjs](figures/fig_pulse_share_US-Wjs.png)

