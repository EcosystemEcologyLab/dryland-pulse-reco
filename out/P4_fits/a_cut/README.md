# P4 fits: Variant (a): Analysis B, CUT at every site

Prompt: `logs/prompts/2026-12-16_P4-fits.md`. Results only. Tables are in this folder; no daily values.

Fits: `R/12_p4_fits.R a_cut`. Report and figures: `R/13_p4_reports.R a_cut`. All models were fitted by the vendored Fsoil code (`R/vendor/`, unchanged) through `R/fsoil_adapter.R` and `R/p4_engine.R`.

## Settings by site (`inputs.csv`)

- **Fitted days:** RECO, GPP, the temperature driver and (core and sensitivity sites) the moisture index are all present, after exclusions.
- **X_ref:** the P2 index reference (`sm_index_ref`). GPPmax is the maximum of the GPP series over the period.
- **Pulses:** computed from the rain series on the whole driver record, then restricted to the period.

| Site | Group | Period | RECO | GPP | T | Moisture | X_ref | Pulse rain | Fitted days | GPPmax |
|---|---|---|---|---|---|---|---|---|---|---|
| US-Wkg | core | 2008-01-01 to 2024-12-31 | RECO_NT_CUT | GPP_NT_CUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.3079 | P_F | 6183 | 7.052 |
| US-Whs | core | 2007-01-01 to 2019-12-31 | RECO_NT_CUT | GPP_NT_CUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2129 | P_F | 3626 | 3.376 |
| US-SRG | core | 2008-01-01 to 2016-12-31 | RECO_NT_CUT | GPP_NT_CUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2334 | P_F | 2895 | 9.511 |
| US-SRM | core | 2004-01-01 to 2025-12-31 | RECO_NT_CUT | GPP_NT_CUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2665 | P_F | 7224 | 9.217 |
| US-LS1 | sensitivity | 2003-01-01 to 2007-12-31 | RECO_NT_CUT | GPP_NT_CUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2759 | P_F | 1635 | 10.709 |
| US-LS2 | sensitivity | 2003-01-01 to 2007-12-31 | RECO_NT_CUT | GPP_NT_CUT | TS_F_MDS_1 (P2 temp) | P2 sm_index | 0.2882 | P_F | 1637 | 7.813 |
| US-CMW | secondary | 2001-01-01 to 2021-12-31 | RECO_NT_CUT | GPP_NT_CUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_F | 7406 | 12.263 |
| US-Mpj | secondary | 2008-01-01 to 2025-12-31 | RECO_NT_CUT | GPP_NT_CUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_F | 6395 | 5.368 |
| US-Seg | secondary | 2007-01-01 to 2025-12-31 | RECO_NT_CUT | GPP_NT_CUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_F | 6629 | 4.806 |
| US-Ses | secondary | 2007-01-01 to 2025-12-31 | RECO_NT_CUT | GPP_NT_CUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_F | 6348 | 3.281 |
| US-Vcm | secondary | 2007-01-01 to 2025-12-31 | RECO_NT_CUT | GPP_NT_CUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_F | 6227 | 7.129 |
| US-Vcp | secondary | 2007-01-01 to 2025-12-31 | RECO_NT_CUT | GPP_NT_CUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_F | 6038 | 10.238 |
| US-Wjs | secondary | 2007-01-01 to 2025-12-31 | RECO_NT_CUT | GPP_NT_CUT | TA_F (P2 temp) | none (a fixed at 0) | 1.0000 | P_F | 6425 | 6.399 |

## Fit problems (`fit_problems.csv`; also in `logs/unknown_log.csv`)

Bounds and sites were not changed (prompt item 6).

| Site | Problem | Detail |
|---|---|---|
| US-SRM | site-year with < 90 fitted days (not a CV test fold; any fitted days stay in training) | 2017: 0 fitted of 365 days (days present: moisture_index 0); 2018: 0 fitted of 365 days (days present: temperature 354, moisture_index 0) |
| US-Whs | site-year with < 90 fitted days (not a CV test fold; any fitted days stay in training) | 2007: 0 fitted of 365 days (days present: RECO 0, GPP 0, temperature 180); 2008: 0 fitted of 366 days (days present: RECO 0, GPP 0, temperature 365); 2017: 0 fitted of 365 days (days present: RECO 0, GPP 0) |
| US-LS1 | parameter at a bound | Threshold switch Above (H >= 0.75): a |
| US-Ses | site-year with < 90 fitted days (not a CV test fold; any fitted days stay in training) | 2022: 0 fitted of 365 days (days present: RECO 0, GPP 0, temperature 358) |
| US-Vcp | site-year with < 90 fitted days (not a CV test fold; any fitted days stay in training) | 2018: 0 fitted of 365 days (days present: GPP 0, temperature 353) |

## Core sites: metrics (`metrics.csv`)

- **R²** is the Nash–Sutcliffe form; **MBE** is predicted minus observed (µmol m⁻² s⁻¹).
- **AIC:** least squares with k = 4 (Mean), 8 (P-NP) and 9 (threshold; on the switch RSS).
- **CV RMSE:** the mean of the leave-one-year-out fold RMSEs over test years with ≥ 90 fitted days; nested for the threshold.
- **Skipped years** stay in every training set.

| Site | Model | N | RMSE | R² | MBE | AIC | k | CV RMSE | Folds used | Years skipped (fitted days) |
|---|---|---|---|---|---|---|---|---|---|---|
| US-Wkg | Mean | 6183 | 0.3221 | 0.8356 | 0.0269 | -14000.3 | 4 | 0.3184 | 17 |  |
| US-Wkg | P-NP switch | 6183 | 0.2973 | 0.8599 | 0.0111 | -14982.9 | 8 | 0.2969 | 17 |  |
| US-Wkg | Threshold switch | 6183 | 0.3038 | 0.8538 | 0.0201 | -14714.8 | 9 | 0.3086 | 17 |  |
| US-Whs | Mean | 3626 | 0.1675 | 0.8554 | 0.0201 | -12913.3 | 4 | 0.1716 | 10 | 2007 (0 d); 2008 (0 d); 2017 (0 d) |
| US-Whs | P-NP switch | 3626 | 0.1549 | 0.8764 | 0.0089 | -13507.8 | 8 | 0.1593 | 10 | 2007 (0 d); 2008 (0 d); 2017 (0 d) |
| US-Whs | Threshold switch | 3626 | 0.1582 | 0.8711 | 0.0119 | -13355.6 | 9 | 0.1654 | 10 | 2007 (0 d); 2008 (0 d); 2017 (0 d) |
| US-SRG | Mean | 2895 | 0.4372 | 0.8556 | 0.0330 | -4781.9 | 4 | 0.4463 | 9 |  |
| US-SRG | P-NP switch | 2895 | 0.3968 | 0.8811 | 0.0125 | -5336.0 | 8 | 0.4075 | 9 |  |
| US-SRG | Threshold switch | 2895 | 0.4114 | 0.8721 | 0.0220 | -5124.4 | 9 | 0.4321 | 9 |  |
| US-SRM | Mean | 7224 | 0.3559 | 0.8237 | 0.0159 | -14916.4 | 4 | 0.3550 | 20 | 2017 (0 d); 2018 (0 d) |
| US-SRM | P-NP switch | 7224 | 0.3366 | 0.8424 | 0.0084 | -15715.7 | 8 | 0.3358 | 20 | 2017 (0 d); 2018 (0 d) |
| US-SRM | Threshold switch | 7224 | 0.3392 | 0.8400 | 0.0120 | -15603.8 | 9 | 0.3416 | 20 | 2017 (0 d); 2018 (0 d) |

## Sensitivity sites (US-LS1, US-LS2): metrics (`metrics.csv`)

- **R²** is the Nash–Sutcliffe form; **MBE** is predicted minus observed (µmol m⁻² s⁻¹).
- **AIC:** least squares with k = 4 (Mean), 8 (P-NP) and 9 (threshold; on the switch RSS).
- **CV RMSE:** the mean of the leave-one-year-out fold RMSEs over test years with ≥ 90 fitted days; nested for the threshold.
- **Skipped years** stay in every training set.

| Site | Model | N | RMSE | R² | MBE | AIC | k | CV RMSE | Folds used | Years skipped (fitted days) |
|---|---|---|---|---|---|---|---|---|---|---|
| US-LS1 | Mean | 1635 | 0.5165 | 0.9151 | 0.0208 | -2152.2 | 4 | 0.5288 | 5 |  |
| US-LS1 | P-NP switch | 1635 | 0.5065 | 0.9183 | 0.0159 | -2208.3 | 8 | 0.5495 | 5 |  |
| US-LS1 | Threshold switch | 1635 | 0.4941 | 0.9223 | 0.0195 | -2287.4 | 9 | 0.5936 | 5 |  |
| US-LS2 | Mean | 1637 | 0.4035 | 0.8654 | 0.0085 | -2963.3 | 4 | 0.4066 | 5 |  |
| US-LS2 | P-NP switch | 1637 | 0.3989 | 0.8685 | 0.0067 | -2992.9 | 8 | 0.4087 | 5 |  |
| US-LS2 | Threshold switch | 1637 | 0.3915 | 0.8733 | 0.0069 | -3052.1 | 9 | 0.4248 | 5 |  |

## Secondary sites (Rule 14: Mean and P-NP; T = TA_F; a fixed at 0): metrics (`metrics.csv`)

- **R²** is the Nash–Sutcliffe form; **MBE** is predicted minus observed (µmol m⁻² s⁻¹).
- **AIC:** least squares with k = 3 (Mean) and 6 (P-NP), since a is fixed at 0.
- **CV RMSE:** the mean of the leave-one-year-out fold RMSEs over test years with ≥ 90 fitted days; nested for the threshold.
- **Skipped years** stay in every training set.

| Site | Model | N | RMSE | R² | MBE | AIC | k | CV RMSE | Folds used | Years skipped (fitted days) |
|---|---|---|---|---|---|---|---|---|---|---|
| US-CMW | Mean | 7406 | 0.8588 | 0.7772 | 0.0007 | -2238.4 | 3 | 0.8492 | 21 |  |
| US-CMW | P-NP switch | 7406 | 0.7511 | 0.8295 | 0.0084 | -4226.6 | 6 | 0.7484 | 21 |  |
| US-Mpj | Mean | 6395 | 0.4092 | 0.7589 | -0.0112 | -11418.0 | 3 | 0.4024 | 18 |  |
| US-Mpj | P-NP switch | 6395 | 0.3630 | 0.8103 | -0.0069 | -12949.8 | 6 | 0.3598 | 18 |  |
| US-Seg | Mean | 6629 | 0.2008 | 0.8016 | 0.0025 | -21092.7 | 3 | 0.1988 | 19 |  |
| US-Seg | P-NP switch | 6629 | 0.1785 | 0.8432 | 0.0015 | -22832.5 | 6 | 0.1780 | 19 |  |
| US-Ses | Mean | 6348 | 0.2046 | 0.5488 | -0.0006 | -19948.3 | 3 | 0.2000 | 18 | 2022 (0 d) |
| US-Ses | P-NP switch | 6348 | 0.1834 | 0.6376 | 0.0005 | -21524.0 | 6 | 0.1792 | 18 | 2022 (0 d) |
| US-Vcm | Mean | 6227 | 0.6355 | 0.5822 | -0.0060 | -5639.9 | 3 | 0.6101 | 19 |  |
| US-Vcm | P-NP switch | 6227 | 0.6244 | 0.5967 | -0.0054 | -5854.0 | 6 | 0.6003 | 19 |  |
| US-Vcp | Mean | 6038 | 0.9075 | 0.6367 | -0.0136 | -1165.8 | 3 | 0.9052 | 18 | 2018 (0 d) |
| US-Vcp | P-NP switch | 6038 | 0.9040 | 0.6394 | -0.0127 | -1206.2 | 6 | 0.9045 | 18 | 2018 (0 d) |
| US-Wjs | Mean | 6425 | 0.3394 | 0.8465 | -0.0001 | -13875.2 | 3 | 0.3371 | 19 |  |
| US-Wjs | P-NP switch | 6425 | 0.3026 | 0.8780 | -0.0006 | -15349.9 | 6 | 0.3024 | 19 |  |

## Threshold cutoffs (`cutoffs.csv`)

The cutoff is in index units. It is converted to % VWC only where one sensor gives the index on ≥ 90% of fitted days, using that sensor's P2 scaling: VWC = p01 + cutoff × (p99 − p01).

| Site | Full-data cutoff (index) | % VWC | Days below / above | Share of fitted days from one sensor | Fold cutoffs (held-out year: cutoff) |
|---|---|---|---|---|---|
| US-Wkg | 0.62 |  | 4970 / 1213 | 0.000 | 2008: 0.62; 2009: 0.62; 2010: 0.62; 2011: 0.62; 2012: 0.62; 2013: 0.62; 2014: 0.66; 2015: 0.62; 2016: 0.62; 2017: 0.47; 2018: 0.62; 2019: 0.62; 2020: 0.62; 2021: 0.62; 2022: 0.62; 2023: 0.62; 2024: 0.62 |
| US-Whs | 0.34 |  | 2279 / 1347 | 0.037 | 2009: 0.34; 2010: 0.33; 2011: 0.34; 2012: 0.34; 2013: 0.34; 2014: 0.34; 2015: 0.39; 2016: 0.34; 2018: 0.34; 2019: 0.34 |
| US-SRG | 0.19 | 5.40 | 1213 / 1682 | 1.000 | 2008: 0.17; 2009: 0.19; 2010: 0.19; 2011: 0.16; 2012: 0.19; 2013: 0.19; 2014: 0.19; 2015: 0.19; 2016: 0.19 |
| US-SRM | 0.44 | 5.55 | 4993 / 2231 | 1.000 | 2004: 0.44; 2005: 0.44; 2006: 0.44; 2007: 0.44; 2008: 0.44; 2009: 0.44; 2010: 0.44; 2011: 0.45; 2012: 0.44; 2013: 0.44; 2014: 0.44; 2015: 0.44; 2016: 0.44; 2019: 0.44; 2020: 0.44; 2021: 0.44; 2022: 0.44; 2023: 0.44; 2024: 0.44; 2025: 0.29 |
| US-LS1 | 0.75 | 18.61 | 1510 / 125 | 1.000 | 2003: 0.75; 2004: 0.74; 2005: 0.73; 2006: 0.82; 2007: 0.74 |
| US-LS2 | 0.53 | 9.23 | 1202 / 435 | 1.000 | 2003: 0.53; 2004: 0.08; 2005: 0.66; 2006: 0.09; 2007: 0.53 |

## Pulse share, pooled over each site's years (`pulse_share.csv`)

- **Day set:** fitted days.
- **Pulse day:** `max_pulse_duration > 0`.
- **Observed share ratio:** the share of Reco divided by the share of days. Its 95% CI is the vendored year-block bootstrap (R/19, 2000 resamples, seed 2026).
- **Predicted shares** use each model's predicted Reco on the same days.
- **By year and by season:** in `pulse_share.csv` and `pulse_share_seasons_pooled.csv`.

| Site | Days | Pulse days (%) | Observed share of Reco (%) | Observed share ratio (95% CI) | Mean (%) | P-NP (%) | Threshold (%) |
|---|---|---|---|---|---|---|---|
| US-Wkg | 6183 | 35.0 | 66.2 | 1.894 (1.684–2.141) | 61.1 | 66.3 | 62.7 |
| US-Whs | 3626 | 36.2 | 75.6 | 2.090 (1.734–2.527) | 68.0 | 75.2 | 71.4 |
| US-SRG | 2895 | 42.5 | 69.7 | 1.641 (1.515–1.776) | 65.0 | 70.0 | 67.0 |
| US-SRM | 7224 | 39.7 | 63.3 | 1.596 (1.477–1.709) | 60.6 | 63.5 | 61.3 |
| US-LS1 | 1635 | 32.5 | 54.0 | 1.659 (1.317–2.050) | 53.1 | 54.0 | 53.2 |
| US-LS2 | 1637 | 33.4 | 48.7 | 1.461 (1.180–1.814) | 48.5 | 48.8 | 48.6 |
| US-CMW | 7406 | 29.3 | 51.3 | 1.749 (1.575–1.929) | 44.3 | 51.1 |  |
| US-Mpj | 6395 | 42.7 | 58.0 | 1.357 (1.279–1.462) | 51.1 | 58.2 |  |
| US-Seg | 6629 | 28.9 | 54.4 | 1.882 (1.650–2.133) | 45.1 | 54.8 |  |
| US-Ses | 6348 | 28.6 | 51.5 | 1.802 (1.571–2.096) | 39.2 | 51.4 |  |
| US-Vcm | 6227 | 45.6 | 54.4 | 1.192 (1.121–1.271) | 51.6 | 54.6 |  |
| US-Vcp | 6038 | 47.9 | 52.8 | 1.102 (1.041–1.177) | 51.7 | 52.8 |  |
| US-Wjs | 6425 | 40.9 | 60.8 | 1.488 (1.398–1.589) | 54.7 | 61.0 |  |

## Parameters (`params.csv`)

- **Bounds:** the vendored ones (Fref [0, 10], a [0, 3], b4 [0, 0.2], n [1e-4, ∞)).
- **SEs:** standard errors are not meaningful for a parameter at a bound.
- **Secondary sites:** a is fixed at 0 (shown as "0 (fixed)").

| Site | Model | Fit | Days | Fref (SE) | a (SE) | b4 (SE) | n (SE) | At a bound |
|---|---|---|---|---|---|---|---|---|
| US-Wkg | Mean | All | 6183 | 0.8798 (0.0285) | 0.3521 (0.0097) | 0.0487 (0.0010) | 0.2270 (0.0060) | none |
| US-Wkg | P-NP switch | NonPulse | 4022 | 1.2155 (0.0399) | 0.2780 (0.0132) | 0.0490 (0.0012) | 0.0915 (0.0026) | none |
| US-Wkg | P-NP switch | Pulse | 2161 | 1.0228 (0.0552) | 0.2190 (0.0193) | 0.0440 (0.0016) | 0.3249 (0.0126) | none |
| US-Wkg | Threshold switch | Below (H < 0.62) | 4970 | 1.3239 (0.0418) | 0.2631 (0.0122) | 0.0408 (0.0010) | 0.1279 (0.0038) | none |
| US-Wkg | Threshold switch | Above (H >= 0.62) | 1213 | 0.4518 (0.0411) | 0.4516 (0.0582) | 0.0636 (0.0022) | 0.5178 (0.0273) | none |
| US-Whs | Mean | All | 3626 | 0.2237 (0.0085) | 0.5792 (0.0126) | 0.0586 (0.0011) | 0.2947 (0.0075) | none |
| US-Whs | P-NP switch | NonPulse | 2314 | 0.2157 (0.0106) | 0.5334 (0.0245) | 0.0690 (0.0017) | 0.1355 (0.0044) | none |
| US-Whs | P-NP switch | Pulse | 1312 | 0.2897 (0.0172) | 0.4205 (0.0211) | 0.0534 (0.0017) | 0.3894 (0.0146) | none |
| US-Whs | Threshold switch | Below (H < 0.34) | 2279 | 0.2317 (0.0120) | 0.6452 (0.0332) | 0.0666 (0.0017) | 0.1563 (0.0051) | none |
| US-Whs | Threshold switch | Above (H >= 0.34) | 1347 | 0.2420 (0.0142) | 0.4968 (0.0260) | 0.0565 (0.0016) | 0.3852 (0.0148) | none |
| US-SRG | Mean | All | 2895 | 0.5863 (0.0225) | 0.4637 (0.0077) | 0.0774 (0.0013) | 0.6332 (0.0226) | none |
| US-SRG | P-NP switch | NonPulse | 1666 | 1.4135 (0.0913) | 0.3685 (0.0207) | 0.0619 (0.0028) | 0.1512 (0.0085) | none |
| US-SRG | P-NP switch | Pulse | 1229 | 0.7333 (0.0389) | 0.3308 (0.0124) | 0.0707 (0.0018) | 0.7479 (0.0343) | none |
| US-SRG | Threshold switch | Below (H < 0.19) | 1213 | 0.6373 (0.0468) | 0.5943 (0.0202) | 0.0911 (0.0027) | 0.3319 (0.0210) | none |
| US-SRG | Threshold switch | Above (H >= 0.19) | 1682 | 0.5780 (0.0250) | 0.3800 (0.0143) | 0.0786 (0.0014) | 0.7637 (0.0328) | none |
| US-SRM | Mean | All | 7224 | 0.6357 (0.0183) | 0.4335 (0.0066) | 0.0602 (0.0008) | 0.2967 (0.0058) | none |
| US-SRM | P-NP switch | NonPulse | 4357 | 1.4875 (0.0576) | 0.2224 (0.0116) | 0.0439 (0.0013) | 0.1032 (0.0028) | none |
| US-SRM | P-NP switch | Pulse | 2867 | 0.6551 (0.0288) | 0.3968 (0.0129) | 0.0583 (0.0012) | 0.3695 (0.0098) | none |
| US-SRM | Threshold switch | Below (H < 0.44) | 4993 | 1.0604 (0.0368) | 0.2736 (0.0094) | 0.0517 (0.0010) | 0.1485 (0.0038) | none |
| US-SRM | Threshold switch | Above (H >= 0.44) | 2231 | 0.4255 (0.0216) | 0.5418 (0.0238) | 0.0672 (0.0013) | 0.4335 (0.0128) | none |
| US-LS1 | Mean | All | 1635 | 1.4608 (0.0648) | 0.3412 (0.0060) | 0.0606 (0.0016) | 0.3428 (0.0165) | none |
| US-LS1 | P-NP switch | NonPulse | 1103 | 1.3994 (0.0872) | 0.2993 (0.0103) | 0.0616 (0.0023) | 0.3078 (0.0194) | none |
| US-LS1 | P-NP switch | Pulse | 532 | 1.6073 (0.1249) | 0.3708 (0.0155) | 0.0552 (0.0027) | 0.3773 (0.0320) | none |
| US-LS1 | Threshold switch | Below (H < 0.75) | 1510 | 1.5711 (0.0659) | 0.3142 (0.0063) | 0.0575 (0.0015) | 0.3108 (0.0138) | none |
| US-LS1 | Threshold switch | Above (H >= 0.75) | 125 | 1.7730 (0.3626) | 0.0000 (0.1218) | 0.0689 (0.0077) | 0.5339 (0.1198) | a |
| US-LS2 | Mean | All | 1637 | 1.6470 (0.0844) | 0.1657 (0.0071) | 0.0335 (0.0018) | 0.2139 (0.0130) | none |
| US-LS2 | P-NP switch | NonPulse | 1091 | 1.5880 (0.1194) | 0.1614 (0.0117) | 0.0354 (0.0027) | 0.1992 (0.0163) | none |
| US-LS2 | P-NP switch | Pulse | 546 | 1.5655 (0.1330) | 0.2246 (0.0195) | 0.0338 (0.0029) | 0.2533 (0.0260) | none |
| US-LS2 | Threshold switch | Below (H < 0.53) | 1202 | 2.2283 (0.1276) | 0.1154 (0.0086) | 0.0221 (0.0020) | 0.1564 (0.0123) | none |
| US-LS2 | Threshold switch | Above (H >= 0.53) | 435 | 0.8297 (0.0953) | 0.2027 (0.0721) | 0.0588 (0.0032) | 0.3811 (0.0369) | none |
| US-CMW | Mean | All | 7406 | 4.8659 (0.1548) | 0 (fixed) | 0.0192 (0.0012) | 0.0876 (0.0037) | none |
| US-CMW | P-NP switch | NonPulse | 5233 | 2.2411 (0.0698) | 0 (fixed) | 0.0381 (0.0011) | 0.2088 (0.0069) | none |
| US-CMW | P-NP switch | Pulse | 2173 | 6.6450 (0.4141) | 0 (fixed) | 0.0104 (0.0024) | 0.1204 (0.0098) | none |
| US-Mpj | Mean | All | 6395 | 1.6923 (0.0240) | 0 (fixed) | 0.0506 (0.0007) | 0.1091 (0.0041) | none |
| US-Mpj | P-NP switch | NonPulse | 3662 | 1.4492 (0.0211) | 0 (fixed) | 0.0464 (0.0007) | 0.1408 (0.0055) | none |
| US-Mpj | P-NP switch | Pulse | 2733 | 1.9264 (0.0420) | 0 (fixed) | 0.0454 (0.0010) | 0.1783 (0.0080) | none |
| US-Seg | Mean | All | 6629 | 1.4075 (0.0348) | 0 (fixed) | 0.0294 (0.0010) | 0.0909 (0.0021) | none |
| US-Seg | P-NP switch | NonPulse | 4712 | 1.2520 (0.0355) | 0 (fixed) | 0.0306 (0.0012) | 0.0733 (0.0020) | none |
| US-Seg | P-NP switch | Pulse | 1917 | 1.3757 (0.0521) | 0 (fixed) | 0.0285 (0.0015) | 0.2047 (0.0071) | none |
| US-Ses | Mean | All | 6348 | 0.9002 (0.0279) | 0 (fixed) | 0.0287 (0.0013) | 0.1327 (0.0041) | none |
| US-Ses | P-NP switch | NonPulse | 4533 | 0.8209 (0.0288) | 0 (fixed) | 0.0185 (0.0015) | 0.1441 (0.0054) | none |
| US-Ses | P-NP switch | Pulse | 1815 | 0.9089 (0.0453) | 0 (fixed) | 0.0297 (0.0020) | 0.2681 (0.0133) | none |
| US-Vcm | Mean | All | 6227 | 1.2532 (0.0325) | 0 (fixed) | 0.0620 (0.0012) | 1.2257 (0.0780) | none |
| US-Vcm | P-NP switch | NonPulse | 3387 | 1.3060 (0.0507) | 0 (fixed) | 0.0550 (0.0017) | 1.0453 (0.0931) | none |
| US-Vcm | P-NP switch | Pulse | 2840 | 1.1135 (0.0402) | 0 (fixed) | 0.0695 (0.0018) | 1.9432 (0.2188) | none |
| US-Vcp | Mean | All | 6038 | 3.0147 (0.0434) | 0 (fixed) | 0.0468 (0.0008) | 0.3918 (0.0144) | none |
| US-Vcp | P-NP switch | NonPulse | 3146 | 2.7921 (0.0547) | 0 (fixed) | 0.0476 (0.0010) | 0.4602 (0.0230) | none |
| US-Vcp | P-NP switch | Pulse | 2892 | 3.2058 (0.0717) | 0 (fixed) | 0.0449 (0.0012) | 0.3588 (0.0217) | none |
| US-Wjs | Mean | All | 6425 | 1.8893 (0.0298) | 0 (fixed) | 0.0441 (0.0007) | 0.0780 (0.0030) | none |
| US-Wjs | P-NP switch | NonPulse | 3800 | 1.5922 (0.0278) | 0 (fixed) | 0.0452 (0.0007) | 0.0796 (0.0038) | none |
| US-Wjs | P-NP switch | Pulse | 2625 | 1.9838 (0.0472) | 0 (fixed) | 0.0407 (0.0010) | 0.1683 (0.0067) | none |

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

