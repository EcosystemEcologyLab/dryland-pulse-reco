# P4 fits: comparison of analyses

Prompt: `logs/prompts/2026-12-16_P4-fits.md`. Results only.
Each variant changes one thing from the primary. Differences are variant minus primary, for sites in both.
Per-analysis reports: `<analysis>/README.md`.

| Analysis | Definition | Sites |
|---|---|---|
| `primary` | Primary: NT, Analysis A u* (VUT; CUT at US-Whs), P_F pulses | 13 |
| `a_cut` | Variant (a): Analysis B, CUT at every site | 13 |
| `b_dt` | Variant (b): DT RECO and GPP (not US-Vcm, Rule 9) | 12 |
| `c_measured` | Variant (c): pulses from measured-only rain (P_F over QC = 0 half-hours) | 13 |
| `d_era` | Variant (d): pulses from P_ERA | 13 |

## Check: primary US-Wkg 2013–2020 with H_frozen vs P3 step 3 (`checks/`, `R/14_p4_check_wkg.R`)

| Run | Quantities within 1e-8 | Largest RMSE difference | Largest parameter difference (Fref, a, b4, n) | Check passes |
|---|---|---|---|---|
| (1) as specified | 2 of 20 | 4.33e-05 | 0.000299 | FALSE |
| (2) diagnostic: step 3 inputs | 20 of 20 | 0 | 2.78e-17 | TRUE |

Inputs of run (1) that differ from P3 step 3 (`checks/input_differences.csv`):

| Difference | Value | Detail |
|---|---|---|
| days in (1) but not in step 3 | 1 | 2020-12-31 |
| days where H differs (\|diff\| > 1e-12) | 3 | 2013-09-08 2013-09-20 2020-12-30 |
| max \|H diff\| | 0.000251 |  |
| days where the pulse label differs | 0 |  |
| days where the pulse window length differs | 0 |  |

Largest difference by quantity (`checks/wkg_2013_2020_vs_p3_step3.csv`):

| Run | Table | Quantity | Max abs diff | Pass |
|---|---|---|---|---|
| (1) as specified | metrics | N | 1 | FALSE |
| (1) as specified | metrics | RMSE | 4.33e-05 | FALSE |
| (1) as specified | metrics | R2 | 3.62e-05 | FALSE |
| (1) as specified | metrics | MBE | 1.77e-05 | FALSE |
| (1) as specified | metrics | AIC | 3.37 | FALSE |
| (1) as specified | metrics | CV_RMSE | 3.98e-05 | FALSE |
| (1) as specified | metrics | cutoff | 0 | TRUE |
| (1) as specified | params | n_obs | 1 | FALSE |
| (1) as specified | params | Fref | 0.000299 | FALSE |
| (1) as specified | params | Fref_se | 2.54e-05 | FALSE |
| (1) as specified | params | a | 5.87e-05 | FALSE |
| (1) as specified | params | a_se | 3.38e-06 | FALSE |
| (1) as specified | params | b4 | 1.31e-05 | FALSE |
| (1) as specified | params | b4_se | 4.63e-07 | FALSE |
| (1) as specified | params | n | 3.14e-05 | FALSE |
| (1) as specified | params | n_se | 2.91e-06 | FALSE |
| (1) as specified | params | RSS | 0.0235 | FALSE |
| (1) as specified | params | AIC | 4 | FALSE |
| (1) as specified | cutoffs | fold cutoffs | 1.39e-17 | TRUE |
| (1) as specified | cutoffs | fold test RMSE (threshold) | 0.000224 | FALSE |
| (2) diagnostic: step 3 inputs | metrics | N | 0 | TRUE |
| (2) diagnostic: step 3 inputs | metrics | RMSE | 0 | TRUE |
| (2) diagnostic: step 3 inputs | metrics | R2 | 0 | TRUE |
| (2) diagnostic: step 3 inputs | metrics | MBE | 8.67e-18 | TRUE |
| (2) diagnostic: step 3 inputs | metrics | AIC | 0 | TRUE |
| (2) diagnostic: step 3 inputs | metrics | CV_RMSE | 0 | TRUE |
| (2) diagnostic: step 3 inputs | metrics | cutoff | 0 | TRUE |
| (2) diagnostic: step 3 inputs | params | n_obs | 0 | TRUE |
| (2) diagnostic: step 3 inputs | params | Fref | 0 | TRUE |
| (2) diagnostic: step 3 inputs | params | Fref_se | 6.94e-18 | TRUE |
| (2) diagnostic: step 3 inputs | params | a | 1.39e-17 | TRUE |
| (2) diagnostic: step 3 inputs | params | a_se | 6.94e-18 | TRUE |
| (2) diagnostic: step 3 inputs | params | b4 | 6.94e-18 | TRUE |
| (2) diagnostic: step 3 inputs | params | b4_se | 6.29e-18 | TRUE |
| (2) diagnostic: step 3 inputs | params | n | 2.78e-17 | TRUE |
| (2) diagnostic: step 3 inputs | params | n_se | 3.47e-18 | TRUE |
| (2) diagnostic: step 3 inputs | params | RSS | 0 | TRUE |
| (2) diagnostic: step 3 inputs | params | AIC | 0 | TRUE |
| (2) diagnostic: step 3 inputs | cutoffs | fold cutoffs | 1.39e-17 | TRUE |
| (2) diagnostic: step 3 inputs | cutoffs | fold test RMSE (threshold) | 2.78e-17 | TRUE |

Replication of R/19's by-year and pooled blocks against the vendored R/19 (`checks/r19_replication.csv`):

| Output | Max abs diff | Pass |
|---|---|---|
| pulse_share_by_season (by year and season) | 0 | TRUE |
| pulse_share_by_season_pooled (with bootstrap CI) | 0 | TRUE |

## Variant (a): Analysis B, CUT at every site (`a_cut`) minus primary

- **Units:** CV RMSE in µmol m⁻² s⁻¹; cutoff in index units.
- **Pulse shares:** pooled over each site's fitted days, in percentage points (pp).

| Site | Group | ΔCV RMSE Mean | ΔCV RMSE P-NP | ΔCV RMSE Threshold | Cutoff, primary | Cutoff, variant | Cutoff change | Δ pulse days (pp) | Δ observed share (pp) | Δ Mean share (pp) | Δ P-NP share (pp) | Δ Threshold share (pp) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| US-Wkg | core | +0.0052 | +0.0038 | +0.0040 | 0.53 | 0.62 | +0.09 | +0.0 | -0.1 | -0.1 | -0.1 | -0.3 |
| US-Whs | core | +0.0000 | +0.0000 | +0.0000 | 0.34 | 0.34 | +0.00 | +0.0 | +0.0 | +0.0 | +0.0 | +0.0 |
| US-SRG | core | +0.0047 | -0.0004 | +0.0070 | 0.16 | 0.19 | +0.03 | +0.0 | -0.5 | -0.4 | -0.5 | -0.3 |
| US-SRM | core | -0.0027 | -0.0044 | -0.0053 | 0.44 | 0.44 | +0.00 | +0.0 | +0.0 | -0.0 | -0.0 | -0.1 |
| US-LS1 | sensitivity | -0.0110 | -0.0018 | -0.0239 | 0.75 | 0.75 | +0.00 | +0.0 | -0.6 | -0.4 | -0.6 | -0.3 |
| US-LS2 | sensitivity | -0.0078 | -0.0086 | -0.0084 | 0.53 | 0.53 | +0.00 | +0.0 | -0.1 | -0.2 | -0.1 | -0.2 |
| US-CMW | secondary | -0.0268 | -0.0276 |  |  |  |  | +0.0 | -0.6 | -0.1 | -0.6 |  |
| US-Mpj | secondary | -0.0044 | -0.0046 |  |  |  |  | +0.0 | +0.0 | +0.0 | +0.0 |  |
| US-Seg | secondary | -0.0013 | -0.0021 |  |  |  |  | +0.0 | +0.4 | +0.2 | +0.4 |  |
| US-Ses | secondary | -0.0023 | -0.0032 |  |  |  |  | +0.0 | +0.2 | +0.0 | +0.1 |  |
| US-Vcm | secondary | +0.0040 | +0.0120 |  |  |  |  | +0.0 | -0.9 | -0.1 | -0.9 |  |
| US-Vcp | secondary | +0.0023 | +0.0061 |  |  |  |  | -0.1 | -0.9 | -0.7 | -0.8 |  |
| US-Wjs | secondary | +0.0004 | +0.0000 |  |  |  |  | +0.0 | -0.0 | -0.1 | -0.0 |  |

## Variant (b): DT RECO and GPP (not US-Vcm, Rule 9) (`b_dt`) minus primary

- **Units:** CV RMSE in µmol m⁻² s⁻¹; cutoff in index units.
- **Pulse shares:** pooled over each site's fitted days, in percentage points (pp).

| Site | Group | ΔCV RMSE Mean | ΔCV RMSE P-NP | ΔCV RMSE Threshold | Cutoff, primary | Cutoff, variant | Cutoff change | Δ pulse days (pp) | Δ observed share (pp) | Δ Mean share (pp) | Δ P-NP share (pp) | Δ Threshold share (pp) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| US-Wkg | core | +0.1206 | +0.1317 | +0.1228 | 0.53 | 0.59 | +0.06 | +0.0 | -1.6 | +0.6 | -0.4 | +0.7 |
| US-Whs | core | +0.1410 | +0.1495 | +0.1459 | 0.34 | 0.17 | -0.17 | -2.2 | -11.1 | -4.7 | -9.6 | -8.3 |
| US-SRG | core | +0.0582 | +0.0751 | +0.0609 | 0.16 | 0.11 | -0.05 | +0.0 | +2.1 | +2.7 | +2.6 | +2.5 |
| US-SRM | core | +0.0978 | +0.1042 | +0.0888 | 0.44 | 0.45 | +0.01 | +0.0 | -0.5 | -0.1 | -0.0 | -0.2 |
| US-LS1 | sensitivity | +0.1049 | +0.1002 | +0.0117 | 0.75 | 0.83 | +0.08 | +0.0 | +1.1 | +1.3 | +1.4 | +1.6 |
| US-LS2 | sensitivity | +0.1947 | +0.1862 | +0.1770 | 0.53 | 0.42 | -0.11 | +0.0 | +4.2 | +5.2 | +4.1 | +5.1 |
| US-CMW | secondary | +0.3559 | +0.3696 |  |  |  |  | +0.0 | -0.2 | +0.5 | -0.1 |  |
| US-Mpj | secondary | +0.1125 | +0.1231 |  |  |  |  | +0.0 | +1.5 | +2.2 | +1.5 |  |
| US-Seg | secondary | +0.0736 | +0.0776 |  |  |  |  | +0.0 | +1.6 | +2.6 | +1.9 |  |
| US-Ses | secondary | +0.1251 | +0.1315 |  |  |  |  | +0.0 | -3.9 | -0.5 | -3.9 |  |
| US-Vcp | secondary | +0.2374 | +0.2283 |  |  |  |  | +0.0 | +3.4 | +2.8 | +3.5 |  |
| US-Wjs | secondary | +0.0813 | +0.0904 |  |  |  |  | +0.0 | +3.5 | +3.7 | +3.6 |  |

## Variant (c): pulses from measured-only rain (P_F over QC = 0 half-hours) (`c_measured`) minus primary

- **Units:** CV RMSE in µmol m⁻² s⁻¹; cutoff in index units.
- **Pulse shares:** pooled over each site's fitted days, in percentage points (pp).

| Site | Group | ΔCV RMSE Mean | ΔCV RMSE P-NP | ΔCV RMSE Threshold | Cutoff, primary | Cutoff, variant | Cutoff change | Δ pulse days (pp) | Δ observed share (pp) | Δ Mean share (pp) | Δ P-NP share (pp) | Δ Threshold share (pp) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| US-Wkg | core | +0.0000 | +0.0000 | +0.0000 | 0.53 | 0.53 | +0.00 | +0.0 | +0.0 | +0.0 | +0.0 | +0.0 |
| US-Whs | core | +0.0000 | +0.0000 | +0.0000 | 0.34 | 0.34 | +0.00 | +0.0 | +0.0 | +0.0 | +0.0 | +0.0 |
| US-SRG | core | +0.0000 | -0.0013 | +0.0000 | 0.16 | 0.16 | +0.00 | -0.8 | -0.3 | -0.5 | -0.3 | -0.5 |
| US-SRM | core | +0.0000 | +0.0000 | +0.0000 | 0.44 | 0.44 | +0.00 | +0.0 | +0.0 | +0.0 | +0.0 | +0.0 |
| US-LS1 | sensitivity | +0.0000 | +0.0000 | +0.0000 | 0.75 | 0.75 | +0.00 | +0.0 | +0.0 | +0.0 | +0.0 | +0.0 |
| US-LS2 | sensitivity | +0.0000 | -0.0002 | +0.0000 | 0.53 | 0.53 | +0.00 | -0.7 | -0.2 | -0.2 | -0.2 | -0.2 |
| US-CMW | secondary | +0.0000 | +0.0007 |  |  |  |  | -0.1 | -0.1 | -0.1 | -0.1 |  |
| US-Mpj | secondary | +0.0000 | +0.0011 |  |  |  |  | -0.2 | -0.3 | -0.3 | -0.3 |  |
| US-Seg | secondary | +0.0000 | +0.0002 |  |  |  |  | -2.4 | -3.1 | -2.9 | -3.2 |  |
| US-Ses | secondary | +0.0000 | +0.0006 |  |  |  |  | -1.7 | -2.3 | -2.2 | -2.3 |  |
| US-Vcm | secondary | +0.0000 | +0.0018 |  |  |  |  | -16.4 | -19.3 | -19.0 | -19.4 |  |
| US-Vcp | secondary | +0.0000 | +0.0081 |  |  |  |  | -10.6 | -12.7 | -11.4 | -12.7 |  |
| US-Wjs | secondary | +0.0000 | +0.0048 |  |  |  |  | -1.4 | -2.1 | -1.8 | -2.1 |  |

Pulse days that differ from the primary (all days of the period; by year in the file):

| Site | Days that differ | Primary only | Variant only |
|---|---|---|---|
| US-Wkg | 0 | 0 | 0 |
| US-Whs | 55 | 55 | 0 |
| US-SRG | 57 | 57 | 0 |
| US-SRM | 0 | 0 | 0 |
| US-LS1 | 13 | 13 | 0 |
| US-LS2 | 19 | 19 | 0 |
| US-CMW | 4 | 4 | 0 |
| US-Mpj | 28 | 28 | 0 |
| US-Seg | 171 | 171 | 0 |
| US-Ses | 117 | 117 | 0 |
| US-Vcm | 1308 | 1308 | 0 |
| US-Vcp | 853 | 853 | 0 |
| US-Wjs | 224 | 224 | 0 |

## Variant (d): pulses from P_ERA (`d_era`) minus primary

- **Units:** CV RMSE in µmol m⁻² s⁻¹; cutoff in index units.
- **Pulse shares:** pooled over each site's fitted days, in percentage points (pp).

| Site | Group | ΔCV RMSE Mean | ΔCV RMSE P-NP | ΔCV RMSE Threshold | Cutoff, primary | Cutoff, variant | Cutoff change | Δ pulse days (pp) | Δ observed share (pp) | Δ Mean share (pp) | Δ P-NP share (pp) | Δ Threshold share (pp) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| US-Wkg | core | +0.0000 | +0.0189 | +0.0000 | 0.53 | 0.53 | +0.00 | -3.5 | -21.8 | -18.3 | -22.1 | -19.2 |
| US-Whs | core | +0.0000 | +0.0122 | +0.0000 | 0.34 | 0.34 | +0.00 | -5.4 | -26.7 | -22.1 | -27.5 | -23.9 |
| US-SRG | core | +0.0000 | +0.0351 | +0.0000 | 0.16 | 0.16 | +0.00 | -2.8 | -10.3 | -8.6 | -10.7 | -9.2 |
| US-SRM | core | +0.0000 | +0.0159 | +0.0000 | 0.44 | 0.44 | +0.00 | -5.7 | -12.5 | -11.6 | -12.7 | -11.6 |
| US-LS1 | sensitivity | +0.0000 | +0.0100 | +0.0000 | 0.75 | 0.75 | +0.00 | -2.3 | -8.7 | -8.0 | -8.7 | -7.8 |
| US-LS2 | sensitivity | +0.0000 | +0.0008 | +0.0000 | 0.53 | 0.53 | +0.00 | -3.1 | -7.8 | -8.3 | -7.7 | -8.3 |
| US-CMW | secondary | +0.0000 | +0.0390 |  |  |  |  | -4.0 | -14.1 | -12.8 | -14.0 |  |
| US-Mpj | secondary | +0.0000 | +0.0204 |  |  |  |  | -5.3 | -11.7 | -10.3 | -11.6 |  |
| US-Seg | secondary | +0.0000 | +0.0126 |  |  |  |  | -3.6 | -18.0 | -14.7 | -18.2 |  |
| US-Ses | secondary | +0.0000 | +0.0143 |  |  |  |  | -3.7 | -15.9 | -12.0 | -15.8 |  |
| US-Vcm | secondary | +0.0000 | +0.0043 |  |  |  |  | -1.0 | -3.5 | -3.6 | -3.5 |  |
| US-Vcp | secondary | +0.0000 | -0.0014 |  |  |  |  | -3.8 | -4.8 | -5.1 | -4.8 |  |
| US-Wjs | secondary | +0.0000 | +0.0223 |  |  |  |  | -6.1 | -16.1 | -14.2 | -16.2 |  |

Pulse days that differ from the primary (all days of the period; by year in the file):

| Site | Days that differ | Primary only | Variant only |
|---|---|---|---|
| US-Wkg | 1311 | 764 | 547 |
| US-Whs | 901 | 522 | 379 |
| US-SRG | 606 | 365 | 241 |
| US-SRM | 1455 | 938 | 517 |
| US-LS1 | 309 | 181 | 128 |
| US-LS2 | 332 | 196 | 136 |
| US-CMW | 1416 | 842 | 574 |
| US-Mpj | 1429 | 876 | 553 |
| US-Seg | 1408 | 839 | 569 |
| US-Ses | 1381 | 824 | 557 |
| US-Vcm | 1140 | 590 | 550 |
| US-Vcp | 1328 | 789 | 539 |
| US-Wjs | 1539 | 978 | 561 |

## Checks (P4 prompt)

| Check | Result |
|---|---|
| Primary US-Wkg 2013–2020 with H_frozen reproduces P3 step 3 (within 1e-8) | **FAIL as specified** (2 of 20 quantities within 1e-8; RMSE 4.3e-5, Fref 3.0e-4; cutoffs identical). The inputs differ from step 3: 2020-12-31 is added, and H_frozen differs from the frozen meanH on 3 days. The same code path on the exact step 3 inputs reproduces it (20 of 20, ≤ 3e-17). Logged in the unknown log for the PI. |
| Vendored code byte-identical to the Fsoil tag | **PASS** (6 of 6, `tests/test_vendor_integrity.R`) |
| `git ls-files data/` lists only README files | **PASS** (`data/external/README.md`) |
| No daily or half-hourly values in `out/` | **PASS** (no output table has a date column; per-year and pooled values only) |
| Fsoil_aridlands and fluxnet-annual-2026: `git status --porcelain` and HEAD unchanged | **PASS** (`e7e9284`, 3 untracked; `b989555`, 90 untracked) |
| No DuckDB path in any config or script | **PASS** (only the guard in `config/pipeline_config.R`) |
| Every output in `out/` has a `.meta.json` | **PASS** |

## Choices made without the PI (also in SESSION_LOG)

1. **X_ref** is the P2 index reference (`sm_index_ref`, the median of the site's index). In the
   vendored form it rescales Fref only. Predictions, cutoffs and fit quality would not depend on it,
   except through Fref's bounds [0, 10] and its start range of 0.2–2. No Fref is at a bound in any
   fit.
2. **Pulses** are computed from the rain series over each site's whole driver record and then
   restricted to the analysis period. Rain before the period can open a window that runs into it.
3. **Pulse share** (observed and predicted) uses the fitted days. The observed share ratio CI is
   R/19's year-block bootstrap: its `share()` and `boot_ratio()` with seed 2026 and the season
   order of R/19. Its 2013–2020 year filter is Kendall-specific, so the by-year and pooled blocks
   are re-run per site; they reproduce the vendored R/19 exactly (`checks/r19_replication.csv`).
4. **CV with the 90-day rule** is the mean of the vendored leave-one-year-out fold RMSEs over test
   years with ≥ 90 fitted days. The vendored fold for a year already trains on every other year,
   short years included. Years of the period with no fitted days are listed as skipped.
5. **a = 0 at the secondary sites:** `a` is supplied to the vendored formula as a data constant of
   0, so Fref, b4 and n are the free parameters. The vendored start draws are used with `a` dropped,
   and the coefficients get `a = 0` back for the vendored prediction. AIC therefore uses k = 3
   (Mean) and 6 (P-NP) there.
6. **Cutoff in % VWC** is given only where one sensor gives the index on ≥ 90% of fitted days, using
   that sensor's P2 scaling: US-SRG, US-SRM, US-LS1 and US-LS2. US-Wkg (tower in two regimes, plus
   MET) and US-Whs (tower plus LHMet) are index units only.
