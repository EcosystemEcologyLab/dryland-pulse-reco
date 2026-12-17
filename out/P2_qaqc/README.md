# P2 report: half-hourly QA/QC, data rules and per-site drivers (2026-12-16)

Prompt: `logs/prompts/2026-12-16_P2-qaqc-drivers.md`. This report gives results only. It contains
no daily or half-hourly values; those are in `data/processed/` (gitignored). No model was fitted.

Scripts, run in order at commit `74552a7` (`R/06` rerun at `44818e4` after a change to the wording of its unknown-log entry):
- `R/03_hh_qa.R`
- `R/04_rules_wkg_identity.R`
- `R/05_soil_moisture.R`
- `R/06_temperature.R`
- `R/07_drivers.R`

The unit test `tests/test_unit_conversion.R` passes (7 checks).

> **Rule 3 amended (PI, 2026-12-16 afternoon; applied in P3, commit `0c702d4`).** The 50%
> measured-day requirement is **suspended for RECO, GPP and rain**: they use all days, gap-filled
> values included, as the frozen Kendall run did. Soil moisture and soil temperature keep at least
> 24 measured (QC = 0) half-hours per day; TA_F (secondary sites) is unchanged.
> - **What was rebuilt:** `R/03` and `R/07` were rerun at `0c702d4`. No daily value changed: the
>   flux means and the rain sums were already over all half-hours, and the soil rules are the same.
> - **Renamed flags:** the RECO, GPP (from NEE QC) and rain flags are renamed from `_rule3` /
>   `_measured` / `P_F_measured_day` to `<v>_qc50` and `P_F_qc50`, in both the daily QA tables and
>   the driver files. They are informational only, kept for a later sensitivity test, and are
>   applied nowhere.
> - **Summary tables:** `measured_days_by_site_year.csv` has a new `rule3_status` column ("applied"
>   for TA, TS, SWC; "suspended: informational only" for NEE and P_F). `driver_file_summary.csv`
>   lists the renamed columns. The NEE and P_F coverage percentages below are therefore
>   informational, not a filter.
> - **Later PI decisions:** Rule 16 (US-SRG core analysis 2008-01-01 to 2016-12-31) and Rule 17
>   (US-Whs analysis ends 2019-12-31) set analysis periods. The driver files keep the full record;
>   the periods are applied when models are fitted.

## Summary

- **QA table:** a daily table for each of the 13 sites, with half-hours present and counted by
  QC class, means, sums and Rule 3 flags (`data/processed/qa_daily_<SITE>.csv`).
  - **Site-year summaries:** `measured_days_by_site_year.csv` and `rain_sources_by_site_year.csv`.
  - **Rain QC classes:** `P_F_QC = 1` (MDS fill) never occurs at any site; rain is either
    measured (0) or ERA5 (2). This matches the BIFVARINFO definition, "0 = measured;
    2 = downscaled from ERA".
- **Rule 3 measured days:** at least 24 of 48 half-hours with QC = 0 (TS and SWC also need at
  least 24 present).
  - **NEE:** the 50% rule is strict for NEE. The share of measured days ranges from 16–19% at
    US-CMW to 71% at US-Whs (CUT); US-Wkg is 31%.
  - **Meteorological and soil variables:** mostly 90–100% of days.
  - **Exception:** TS_F_MDS_1 at US-SRG is measured on 44% of days, and on none in 2017–2024.
- **Exclusions:** Rule 6 and Rule 12 produce 14 rows in `logs/exclusion_log.csv`, summarised in
  `exclusions_applied.csv`.
  - "Soil moisture" was taken to mean every SWC depth at the site; the PI decision does not
    name a depth, so all depths is the conservative reading.
  - US-Wkg 2025 is dropped from its driver file (Rule 12).
- **US-Wkg sensor identity, 2013–2020:**
  - FLUXNET `SWC_F_MDS_1` and `SWC_F_MDS_2` on QC = 0 half-hours equal Fsoil's raw `SWC_1_1_1`
    and `SWC_1_2_1` to within 0.05 points on 100% of matched half-hours (107,676 and 113,167
    outside the windows), and also inside the windows.
  - Inside the Rule 11 window, FLUXNET is +8.00 relative to both Fsoil's corrected series and
    SWRC rain gauge 82, on 100% of half-hours.
  - **The Fsoil Rule 11 and 12 corrections were applied.**
- **Soil moisture** (core and sensitivity sites):
  - **Default:** the 5 cm tower probe at every site.
  - **US-Whs:** the SWRC Lucky Hills met station (LHMet, 5 cm, 2 m from the tower) passed the
    screens and is in the index. It ends in 2019, so from 2020 the US-Whs index is the tower
    probe alone.
  - **US-Wkg H:** H with the frozen Fsoil scaling reproduces Fsoil's `meanH` on all 2,921 days
    of 2013–2020 (maximum difference 0.00025).
- **Temperature:**
  - TS_F_MDS_1 at core and sensitivity sites; TA_F at secondary sites.
  - US-SRG 2017–2024 has no temperature driver (Rule 6). Its next depth, TS_F_MDS_2 at 8 cm, is
    measured on 0 days in those years.
- **Driver files:** `data/processed/drivers_<SITE>.csv` for all 13 sites.
  - **u\* method:** Analysis A uses VUT, except CUT at US-Whs; Analysis B uses CUT.
  - **Partitioning:** US-Vcm has NT only.
- **Unknown log:** 19 entries raised; listed at the end.

## 1. Half-hourly QA table

**Variables per site and day:**
- `NEE_VUT_REF_QC` and `NEE_CUT_REF_QC`, by class 0–3.
- RECO and GPP (NT and DT; VUT and CUT): no QC of their own; they take the NEE QC of the same
  u\* method.
- `P_F_QC`, by class 0–2.
- `TA_F_QC`, and every `TS_F_MDS_n_QC` and `SWC_F_MDS_n_QC` (0 = measured).

**Aggregation:**
- Fluxes, TA, TS and SWC are averaged. `<v>_mean` uses all present half-hours; `<v>_mean_qc0`
  uses QC = 0 half-hours only.
- P is summed: `P_F_sum`, `P_ERA_sum`, and `P_F_measured_sum` (P_F over QC = 0 half-hours).

**US-Whs** has no `NEE_VUT_REF_QC`, so its VUT flags are NA rather than FALSE. US-Whs is therefore
absent from the NEE VUT column below.

**Measured-day coverage and ERA5 share of rain, by site and year.** The coverage columns are the
percentage of days meeting Rule 3. The full table, with every TS and SWC depth, is
`measured_days_by_site_year.csv`. "ERA5 % of P_F" and "MDS %" are shares of the annual P_F amount
(`rain_sources_by_site_year.csv`, which also gives half-hour shares).
- **Coverage is computed before exclusions.** The Rule 6 and Rule 12 periods still appear here.
- **n/a** means the variable does not exist at the site.
- **TS 1 and SWC 1** are the shallowest depths.

#### US-Wkg

| Year | NEE VUT | NEE CUT | P_F | TA_F | TS 1 | SWC 1 | P_F mm | ERA5 % of P_F | MDS % |
|---|---|---|---|---|---|---|---|---|---|
| 2004 | 13 | 15 | 66 | 66 | 65 | 65 | 306 | 38 | 0 |
| 2005 | 42 | 36 | 100 | 99 | 100 | 100 | 162 | 0 | 0 |
| 2006 | 60 | 41 | 100 | 100 | 100 | 100 | 274 | 0 | 0 |
| 2007 | 54 | 42 | 100 | 100 | 99 | 100 | 313 | 0 | 0 |
| 2008 | 43 | 40 | 100 | 100 | 96 | 96 | 312 | 0 | 0 |
| 2009 | 39 | 38 | 100 | 99 | 100 | 100 | 246 | 0 | 0 |
| 2010 | 28 | 27 | 100 | 100 | 100 | 100 | 336 | 0 | 0 |
| 2011 | 27 | 27 | 100 | 99 | 100 | 100 | 290 | 0 | 0 |
| 2012 | 21 | 22 | 100 | 99 | 100 | 100 | 315 | 0 | 0 |
| 2013 | 25 | 27 | 100 | 99 | 100 | 100 | 264 | 0 | 0 |
| 2014 | 16 | 22 | 100 | 100 | 99 | 99 | 415 | 0 | 0 |
| 2015 | 26 | 31 | 100 | 100 | 100 | 100 | 386 | 0 | 0 |
| 2016 | 24 | 26 | 100 | 99 | 100 | 100 | 376 | 0 | 0 |
| 2017 | 18 | 18 | 100 | 100 | 99 | 99 | 358 | 0 | 0 |
| 2018 | 24 | 25 | 100 | 100 | 99 | 99 | 396 | 0 | 0 |
| 2019 | 24 | 30 | 100 | 95 | 100 | 100 | 426 | 0 | 0 |
| 2020 | 24 | 29 | 100 | 100 | 100 | 100 | 176 | 0 | 0 |
| 2021 | 36 | 42 | 100 | 100 | 100 | 100 | 286 | 0 | 0 |
| 2022 | 37 | 42 | 100 | 100 | 100 | 100 | 520 | 0 | 0 |
| 2023 | 37 | 40 | 100 | 99 | 100 | 100 | 228 | 0 | 0 |
| 2024 | 33 | 31 | 100 | 100 | 100 | 100 | 254 | 0 | 0 |
| 2025 | 37 | 34 | 100 | 100 | 100 | 100 | 302 | 0 | 0 |

#### US-Whs

| Year | NEE VUT | NEE CUT | P_F | TA_F | TS 1 | SWC 1 | P_F mm | ERA5 % of P_F | MDS % |
|---|---|---|---|---|---|---|---|---|---|
| 2007 | – | 42 | 49 | 0 | 49 | 49 | 312 | 35 | 0 |
| 2008 | – | 72 | 100 | 0 | 100 | 100 | 265 | 0 | 0 |
| 2009 | – | 63 | 100 | 100 | 100 | 100 | 212 | 0 | 0 |
| 2010 | – | 58 | 100 | 100 | 100 | 100 | 339 | 0 | 0 |
| 2011 | – | 62 | 100 | 99 | 100 | 100 | 238 | 0 | 0 |
| 2012 | – | 55 | 100 | 96 | 99 | 99 | 240 | 0 | 0 |
| 2013 | – | 78 | 100 | 100 | 100 | 100 | 287 | 0 | 0 |
| 2014 | – | 81 | 100 | 99 | 99 | 99 | 411 | 0 | 0 |
| 2015 | – | 82 | 100 | 100 | 95 | 95 | 273 | 0 | 0 |
| 2016 | – | 87 | 100 | 100 | 99 | 72 | 301 | 0 | 0 |
| 2017 | – | 88 | 100 | 100 | 100 | 100 | 363 | 0 | 0 |
| 2018 | – | 91 | 100 | 100 | 99 | 100 | 305 | 0 | 0 |
| 2019 | – | 89 | 100 | 100 | 100 | 100 | 390 | 0 | 0 |
| 2020 | – | 89 | 100 | 100 | 100 | 100 | 190 | 0 | 0 |
| 2021 | – | 65 | 100 | 100 | 100 | 100 | 302 | 0 | 0 |
| 2022 | – | 62 | 100 | 100 | 100 | 100 | 488 | 0 | 0 |
| 2023 | – | 69 | 100 | 100 | 100 | 100 | 228 | 0 | 0 |
| 2024 | – | 59 | 100 | 100 | 100 | 100 | 206 | 0 | 0 |
| 2025 | – | 62 | 100 | 100 | 100 | 100 | 218 | 0 | 0 |

#### US-SRG

| Year | NEE VUT | NEE CUT | P_F | TA_F | TS 1 | SWC 1 | P_F mm | ERA5 % of P_F | MDS % |
|---|---|---|---|---|---|---|---|---|---|
| 2008 | 56 | 50 | 79 | 79 | 82 | 82 | 461 | 10 | 0 |
| 2009 | 68 | 68 | 91 | 99 | 99 | 99 | 257 | 19 | 0 |
| 2010 | 64 | 64 | 98 | 98 | 98 | 98 | 536 | 2 | 0 |
| 2011 | 70 | 61 | 100 | 100 | 100 | 100 | 351 | 0 | 0 |
| 2012 | 85 | 59 | 100 | 100 | 100 | 100 | 387 | 0 | 0 |
| 2013 | 79 | 60 | 98 | 100 | 100 | 99 | 309 | 0 | 0 |
| 2014 | 75 | 59 | 100 | 100 | 100 | 100 | 395 | 0 | 0 |
| 2015 | 62 | 59 | 98 | 98 | 90 | 90 | 551 | 1 | 0 |
| 2016 | 41 | 66 | 98 | 98 | 26 | 98 | 451 | 1 | 0 |
| 2017 | 74 | 65 | 98 | 98 | 0 | 98 | 367 | 0 | 0 |
| 2018 | 82 | 63 | 100 | 100 | 0 | 92 | 586 | 0 | 0 |
| 2019 | 79 | 62 | 99 | 99 | 0 | 100 | 500 | 0 | 0 |
| 2020 | 86 | 73 | 100 | 100 | 0 | 100 | 196 | 0 | 0 |
| 2021 | 65 | 57 | 100 | 98 | 0 | 98 | 462 | 0 | 0 |
| 2022 | 43 | 62 | 100 | 98 | 0 | 95 | 605 | 0 | 0 |
| 2023 | 25 | 73 | 100 | 99 | 0 | 99 | 307 | 0 | 0 |
| 2024 | 19 | 68 | 100 | 100 | 0 | 91 | 371 | 0 | 0 |
| 2025 | 19 | 62 | 94 | 94 | 0 | 95 | 230 | 1 | 0 |

#### US-SRM

| Year | NEE VUT | NEE CUT | P_F | TA_F | TS 1 | SWC 1 | P_F mm | ERA5 % of P_F | MDS % |
|---|---|---|---|---|---|---|---|---|---|
| 2004 | 40 | 44 | 100 | 100 | 100 | 100 | 285 | 0 | 0 |
| 2005 | 42 | 55 | 100 | 100 | 100 | 100 | 335 | 0 | 0 |
| 2006 | 36 | 58 | 100 | 96 | 100 | 100 | 289 | 0 | 0 |
| 2007 | 33 | 60 | 100 | 97 | 100 | 100 | 330 | 0 | 0 |
| 2008 | 47 | 60 | 100 | 100 | 100 | 100 | 402 | 0 | 0 |
| 2009 | 45 | 45 | 100 | 99 | 100 | 100 | 230 | 0 | 0 |
| 2010 | 71 | 33 | 100 | 100 | 100 | 100 | 405 | 0 | 0 |
| 2011 | 70 | 33 | 100 | 99 | 100 | 97 | 404 | 0 | 0 |
| 2012 | 50 | 22 | 100 | 100 | 100 | 100 | 307 | 0 | 0 |
| 2013 | 31 | 28 | 99 | 100 | 99 | 99 | 320 | 1 | 0 |
| 2014 | 36 | 30 | 100 | 100 | 100 | 100 | 359 | 0 | 0 |
| 2015 | 38 | 31 | 100 | 99 | 100 | 100 | 474 | 0 | 0 |
| 2016 | 52 | 43 | 100 | 98 | 100 | 100 | 407 | 0 | 0 |
| 2017 | 50 | 49 | 100 | 100 | 100 | 51 | 225 | 0 | 0 |
| 2018 | 37 | 41 | 98 | 99 | 97 | 0 | 582 | 0 | 0 |
| 2019 | 27 | 46 | 100 | 100 | 100 | 100 | 448 | 0 | 0 |
| 2020 | 30 | 58 | 100 | 100 | 96 | 99 | 151 | 0 | 0 |
| 2021 | 28 | 52 | 100 | 100 | 98 | 100 | 472 | 0 | 0 |
| 2022 | 32 | 45 | 100 | 100 | 96 | 96 | 419 | 0 | 0 |
| 2023 | 53 | 47 | 100 | 91 | 92 | 92 | 320 | 0 | 0 |
| 2024 | 63 | 42 | 100 | 100 | 100 | 100 | 353 | 0 | 0 |
| 2025 | 75 | 38 | 100 | 100 | 100 | 100 | 267 | 0 | 0 |

#### US-CMW

| Year | NEE VUT | NEE CUT | P_F | TA_F | TS 1 | SWC 1 | P_F mm | ERA5 % of P_F | MDS % |
|---|---|---|---|---|---|---|---|---|---|
| 2001 | 11 | 6 | 100 | 64 | 75 | 75 | 253 | 0 | 0 |
| 2002 | 22 | 10 | 100 | 80 | 94 | 94 | 293 | 0 | 0 |
| 2003 | 18 | 15 | 100 | 97 | 92 | 92 | 232 | 0 | 0 |
| 2004 | 21 | 20 | 100 | 100 | 98 | 98 | 227 | 0 | 0 |
| 2005 | 16 | 17 | 100 | 100 | 100 | 100 | 236 | 0 | 0 |
| 2006 | 18 | 18 | 100 | 100 | 98 | 98 | 272 | 0 | 0 |
| 2007 | 19 | 20 | 100 | 100 | 100 | 100 | 255 | 0 | 0 |
| 2008 | 24 | 24 | 100 | 100 | 99 | 99 | 242 | 0 | 0 |
| 2009 | 22 | 19 | 100 | 100 | 99 | 99 | 133 | 0 | 0 |
| 2010 | 19 | 18 | 96 | 99 | 45 | 100 | 291 | 9 | 0 |
| 2011 | 21 | 18 | 100 | 100 | 100 | 100 | 232 | 0 | 0 |
| 2012 | 14 | 13 | 100 | 100 | 100 | 100 | 276 | 0 | 0 |
| 2013 | 22 | 18 | 100 | 100 | 100 | 98 | 212 | 0 | 0 |
| 2014 | 15 | 14 | 99 | 98 | 99 | 99 | 338 | 0 | 0 |
| 2015 | 22 | 20 | 100 | 99 | 84 | 100 | 321 | 0 | 0 |
| 2016 | 18 | 14 | 100 | 100 | 99 | 100 | 243 | 0 | 0 |
| 2017 | 21 | 14 | 100 | 100 | 98 | 100 | 313 | 0 | 0 |
| 2018 | 14 | 14 | 100 | 93 | 100 | 100 | 321 | 0 | 0 |
| 2019 | 18 | 17 | 100 | 100 | 56 | 100 | 321 | 4 | 0 |
| 2020 | 14 | 14 | 100 | 97 | 98 | 98 | 193 | 0 | 0 |
| 2021 | 22 | 19 | 100 | 100 | 100 | 100 | 325 | 0 | 0 |

#### US-Mpj

| Year | NEE VUT | NEE CUT | P_F | TA_F | TS 1 | SWC 1 | P_F mm | ERA5 % of P_F | MDS % |
|---|---|---|---|---|---|---|---|---|---|
| 2008 | 51 | 59 | 96 | 96 | n/a | n/a | 452 | 23 | 0 |
| 2009 | 51 | 58 | 100 | 99 | n/a | n/a | 362 | 0 | 0 |
| 2010 | 54 | 59 | 100 | 100 | n/a | n/a | 362 | 0 | 0 |
| 2011 | 56 | 57 | 100 | 98 | n/a | n/a | 301 | 0 | 0 |
| 2012 | 33 | 35 | 100 | 97 | n/a | n/a | 198 | 0 | 0 |
| 2013 | 50 | 53 | 100 | 99 | n/a | n/a | 374 | 0 | 0 |
| 2014 | 47 | 49 | 99 | 96 | n/a | n/a | 421 | 1 | 0 |
| 2015 | 40 | 41 | 98 | 94 | n/a | n/a | 506 | 2 | 0 |
| 2016 | 50 | 46 | 93 | 89 | n/a | n/a | 331 | 16 | 0 |
| 2017 | 58 | 53 | 100 | 98 | n/a | n/a | 343 | 0 | 0 |
| 2018 | 52 | 49 | 96 | 95 | n/a | n/a | 347 | 0 | 0 |
| 2019 | 59 | 54 | 100 | 98 | n/a | n/a | 331 | 0 | 0 |
| 2020 | 55 | 51 | 100 | 98 | n/a | n/a | 249 | 0 | 0 |
| 2021 | 65 | 54 | 100 | 99 | n/a | n/a | 320 | 0 | 0 |
| 2022 | 52 | 45 | 100 | 100 | n/a | n/a | 464 | 0 | 0 |
| 2023 | 56 | 50 | 100 | 99 | n/a | n/a | 327 | 0 | 0 |
| 2024 | 52 | 45 | 100 | 98 | n/a | n/a | 373 | 0 | 0 |
| 2025 | 54 | 46 | 100 | 99 | n/a | n/a | 437 | 0 | 0 |

#### US-Seg

| Year | NEE VUT | NEE CUT | P_F | TA_F | TS 1 | SWC 1 | P_F mm | ERA5 % of P_F | MDS % |
|---|---|---|---|---|---|---|---|---|---|
| 2007 | 37 | 32 | 0 | 99 | n/a | n/a | 237 | 100 | 0 |
| 2008 | 56 | 50 | 34 | 99 | n/a | n/a | 235 | 68 | 0 |
| 2009 | 32 | 35 | 94 | 92 | n/a | n/a | 263 | 2 | 0 |
| 2010 | 34 | 35 | 99 | 92 | n/a | n/a | 199 | 0 | 0 |
| 2011 | 33 | 35 | 93 | 88 | n/a | n/a | 138 | 1 | 0 |
| 2012 | 41 | 41 | 95 | 93 | n/a | n/a | 169 | 3 | 0 |
| 2013 | 33 | 46 | 100 | 100 | n/a | n/a | 285 | 0 | 0 |
| 2014 | 40 | 45 | 98 | 99 | n/a | n/a | 242 | 3 | 0 |
| 2015 | 24 | 36 | 100 | 100 | n/a | n/a | 293 | 0 | 0 |
| 2016 | 20 | 37 | 97 | 95 | n/a | n/a | 207 | 13 | 0 |
| 2017 | 28 | 41 | 100 | 94 | n/a | n/a | 259 | 0 | 0 |
| 2018 | 38 | 39 | 93 | 92 | n/a | n/a | 268 | 0 | 0 |
| 2019 | 48 | 47 | 98 | 96 | n/a | n/a | 249 | 0 | 0 |
| 2020 | 39 | 39 | 100 | 98 | n/a | n/a | 167 | 10 | 0 |
| 2021 | 52 | 44 | 99 | 98 | n/a | n/a | 198 | 0 | 0 |
| 2022 | 64 | 40 | 100 | 99 | n/a | n/a | 280 | 0 | 0 |
| 2023 | 64 | 39 | 100 | 93 | n/a | n/a | 130 | 0 | 0 |
| 2024 | 53 | 41 | 100 | 92 | n/a | n/a | 208 | 0 | 0 |
| 2025 | 56 | 42 | 96 | 96 | n/a | n/a | 242 | 5 | 0 |

#### US-Ses

| Year | NEE VUT | NEE CUT | P_F | TA_F | TS 1 | SWC 1 | P_F mm | ERA5 % of P_F | MDS % |
|---|---|---|---|---|---|---|---|---|---|
| 2007 | 30 | 26 | 10 | 95 | n/a | n/a | 221 | 87 | 0 |
| 2008 | 38 | 31 | 95 | 94 | n/a | n/a | 287 | 1 | 0 |
| 2009 | 36 | 35 | 97 | 99 | n/a | n/a | 223 | 8 | 0 |
| 2010 | 34 | 32 | 100 | 100 | n/a | n/a | 206 | 0 | 0 |
| 2011 | 23 | 28 | 100 | 99 | n/a | n/a | 107 | 0 | 0 |
| 2012 | 35 | 28 | 100 | 99 | n/a | n/a | 138 | 0 | 0 |
| 2013 | 30 | 28 | 96 | 96 | n/a | n/a | 270 | 2 | 0 |
| 2014 | 36 | 29 | 73 | 97 | n/a | n/a | 232 | 9 | 0 |
| 2015 | 18 | 24 | 100 | 90 | n/a | n/a | 278 | 0 | 0 |
| 2016 | 19 | 33 | 100 | 98 | n/a | n/a | 206 | 0 | 0 |
| 2017 | 20 | 35 | 100 | 96 | n/a | n/a | 234 | 0 | 0 |
| 2018 | 18 | 29 | 98 | 95 | n/a | n/a | 229 | 2 | 0 |
| 2019 | 21 | 34 | 99 | 99 | n/a | n/a | 230 | 0 | 0 |
| 2020 | 25 | 36 | 97 | 99 | n/a | n/a | 160 | 9 | 0 |
| 2021 | 26 | 35 | 100 | 99 | n/a | n/a | 221 | 0 | 0 |
| 2022 | 0 | 0 | 100 | 98 | n/a | n/a | 300 | 0 | 0 |
| 2023 | 24 | 31 | 99 | 96 | n/a | n/a | 210 | 0 | 0 |
| 2024 | 33 | 29 | 98 | 89 | n/a | n/a | 266 | 5 | 0 |
| 2025 | 30 | 25 | 94 | 97 | n/a | n/a | 248 | 7 | 0 |

#### US-Vcm

| Year | NEE VUT | NEE CUT | P_F | TA_F | TS 1 | SWC 1 | P_F mm | ERA5 % of P_F | MDS % |
|---|---|---|---|---|---|---|---|---|---|
| 2007 | 20 | 35 | 0 | 96 | n/a | n/a | 557 | 100 | 0 |
| 2008 | 25 | 39 | 0 | 93 | n/a | n/a | 552 | 100 | 0 |
| 2009 | 25 | 33 | 0 | 91 | n/a | n/a | 478 | 100 | 0 |
| 2010 | 18 | 27 | 23 | 76 | n/a | n/a | 495 | 86 | 0 |
| 2011 | 29 | 38 | 100 | 94 | n/a | n/a | 722 | 0 | 0 |
| 2012 | 18 | 24 | 83 | 80 | n/a | n/a | 400 | 20 | 0 |
| 2013 | 14 | 19 | 33 | 43 | n/a | n/a | 515 | 77 | 0 |
| 2014 | 28 | 35 | 17 | 95 | n/a | n/a | 414 | 89 | 0 |
| 2015 | 14 | 21 | 100 | 95 | n/a | n/a | 594 | 0 | 0 |
| 2016 | 22 | 28 | 98 | 89 | n/a | n/a | 375 | 6 | 0 |
| 2017 | 22 | 25 | 91 | 87 | n/a | n/a | 494 | 31 | 0 |
| 2018 | 20 | 16 | 71 | 99 | n/a | n/a | 490 | 31 | 0 |
| 2019 | 16 | 10 | 100 | 93 | n/a | n/a | 587 | 0 | 0 |
| 2020 | 15 | 12 | 80 | 98 | n/a | n/a | 315 | 29 | 0 |
| 2021 | 10 | 8 | 88 | 94 | n/a | n/a | 388 | 18 | 0 |
| 2022 | 14 | 10 | 89 | 98 | n/a | n/a | 722 | 3 | 0 |
| 2023 | 13 | 3 | 100 | 90 | n/a | n/a | 370 | 0 | 0 |
| 2024 | 11 | 3 | 79 | 96 | n/a | n/a | 481 | 23 | 0 |
| 2025 | 8 | 3 | 22 | 97 | n/a | n/a | 411 | 96 | 0 |

#### US-Vcp

| Year | NEE VUT | NEE CUT | P_F | TA_F | TS 1 | SWC 1 | P_F mm | ERA5 % of P_F | MDS % |
|---|---|---|---|---|---|---|---|---|---|
| 2007 | 19 | 21 | 0 | 93 | n/a | n/a | 485 | 100 | 0 |
| 2008 | 25 | 25 | 0 | 93 | n/a | n/a | 581 | 100 | 0 |
| 2009 | 30 | 28 | 0 | 97 | n/a | n/a | 438 | 100 | 0 |
| 2010 | 29 | 27 | 37 | 93 | n/a | n/a | 506 | 65 | 0 |
| 2011 | 30 | 30 | 97 | 95 | n/a | n/a | 420 | 0 | 0 |
| 2012 | 32 | 33 | 99 | 90 | n/a | n/a | 358 | 0 | 0 |
| 2013 | 20 | 23 | 73 | 73 | n/a | n/a | 513 | 30 | 0 |
| 2014 | 39 | 36 | 98 | 98 | n/a | n/a | 353 | 4 | 0 |
| 2015 | 18 | 16 | 77 | 77 | n/a | n/a | 654 | 21 | 0 |
| 2016 | 27 | 24 | 90 | 90 | n/a | n/a | 404 | 10 | 0 |
| 2017 | 25 | 22 | 92 | 90 | n/a | n/a | 468 | 3 | 0 |
| 2018 | 23 | 22 | 93 | 97 | n/a | n/a | 435 | 7 | 0 |
| 2019 | 20 | 22 | 84 | 86 | n/a | n/a | 573 | 14 | 0 |
| 2020 | 27 | 32 | 95 | 93 | n/a | n/a | 295 | 4 | 0 |
| 2021 | 29 | 31 | 95 | 94 | n/a | n/a | 387 | 3 | 0 |
| 2022 | 30 | 31 | 100 | 99 | n/a | n/a | 681 | 0 | 0 |
| 2023 | 27 | 28 | 99 | 96 | n/a | n/a | 477 | 0 | 0 |
| 2024 | 27 | 31 | 99 | 99 | n/a | n/a | 497 | 0 | 0 |
| 2025 | 28 | 35 | 99 | 97 | n/a | n/a | 191 | 0 | 0 |

#### US-Wjs

| Year | NEE VUT | NEE CUT | P_F | TA_F | TS 1 | SWC 1 | P_F mm | ERA5 % of P_F | MDS % |
|---|---|---|---|---|---|---|---|---|---|
| 2007 | 24 | 28 | 45 | 55 | n/a | n/a | 404 | 46 | 0 |
| 2008 | 61 | 61 | 80 | 95 | n/a | n/a | 392 | 19 | 0 |
| 2009 | 42 | 50 | 94 | 94 | n/a | n/a | 266 | 1 | 0 |
| 2010 | 52 | 59 | 95 | 95 | n/a | n/a | 327 | 6 | 0 |
| 2011 | 46 | 56 | 100 | 99 | n/a | n/a | 230 | 0 | 0 |
| 2012 | 50 | 55 | 100 | 95 | n/a | n/a | 236 | 0 | 0 |
| 2013 | 55 | 53 | 100 | 94 | n/a | n/a | 350 | 2 | 0 |
| 2014 | 67 | 62 | 99 | 98 | n/a | n/a | 414 | 1 | 0 |
| 2015 | 53 | 51 | 97 | 97 | n/a | n/a | 535 | 4 | 0 |
| 2016 | 56 | 55 | 98 | 97 | n/a | n/a | 308 | 3 | 0 |
| 2017 | 52 | 52 | 91 | 90 | n/a | n/a | 324 | 10 | 0 |
| 2018 | 56 | 61 | 100 | 99 | n/a | n/a | 310 | 0 | 0 |
| 2019 | 57 | 61 | 100 | 98 | n/a | n/a | 304 | 0 | 0 |
| 2020 | 56 | 58 | 100 | 98 | n/a | n/a | 232 | 0 | 0 |
| 2021 | 67 | 62 | 100 | 100 | n/a | n/a | 333 | 0 | 0 |
| 2022 | 55 | 50 | 100 | 100 | n/a | n/a | 383 | 0 | 0 |
| 2023 | 66 | 53 | 93 | 88 | n/a | n/a | 285 | 11 | 0 |
| 2024 | 52 | 48 | 89 | 92 | n/a | n/a | 290 | 14 | 0 |
| 2025 | 51 | 44 | 75 | 75 | n/a | n/a | 318 | 21 | 0 |

#### US-LS1

| Year | NEE VUT | NEE CUT | P_F | TA_F | TS 1 | SWC 1 | P_F mm | ERA5 % of P_F | MDS % |
|---|---|---|---|---|---|---|---|---|---|
| 2003 | 35 | 28 | 87 | 87 | 52 | 52 | 256 | 13 | 0 |
| 2004 | 43 | 37 | 100 | 100 | 100 | 100 | 261 | 1 | 0 |
| 2005 | 37 | 37 | 98 | 100 | 100 | 99 | 292 | 1 | 0 |
| 2006 | 26 | 33 | 100 | 100 | 100 | 100 | 353 | 0 | 0 |
| 2007 | 25 | 34 | 100 | 100 | 100 | 97 | 289 | 0 | 0 |

#### US-LS2

| Year | NEE VUT | NEE CUT | P_F | TA_F | TS 1 | SWC 1 | P_F mm | ERA5 % of P_F | MDS % |
|---|---|---|---|---|---|---|---|---|---|
| 2003 | 19 | 21 | 82 | 82 | 50 | 51 | 242 | 16 | 0 |
| 2004 | 30 | 34 | 100 | 100 | 100 | 100 | 261 | 0 | 0 |
| 2005 | 24 | 27 | 100 | 100 | 100 | 100 | 312 | 0 | 0 |
| 2006 | 31 | 31 | 100 | 100 | 100 | 100 | 342 | 0 | 0 |
| 2007 | 28 | 28 | 93 | 93 | 100 | 99 | 313 | 16 | 0 |

## 2. Rules applied

**Rule 3:** flags are in the daily QA table (`<v>_rule3` for TA, TS, SWC; `<v>_qc50` for NEE, RECO, GPP and P_F) and in the driver files (`<flux>_qc50`, `P_F_qc50`, `temp_measured`). RECO and GPP carry the NEE flag of the same u\* method. Since the Rule 3 amendment (see the note at the top) the `_qc50` flags are informational only.

**Rule 6 and Rule 12 exclusions** (`config/exclusions.csv`, written to `logs/exclusion_log.csv` by `R/04`):

| Site | Variable | From | To | Rule | Days | Half-hours |
|---|---|---|---|---|---|---|
| US-Wkg | SWC_F_MDS_1 | 2004-01-01 | 2007-12-31 | Rule 6 | 1461 | 70128 |
| US-Wkg | SWC_F_MDS_2 | 2004-01-01 | 2007-12-31 | Rule 6 | 1461 | 70128 |
| US-Wkg | SWC_F_MDS_3 | 2004-01-01 | 2007-12-31 | Rule 6 | 1461 | 70128 |
| US-SRM | SWC_F_MDS_1 | 2017-01-01 | 2018-12-31 | Rule 6 | 730 | 35040 |
| US-SRM | SWC_F_MDS_2 | 2017-01-01 | 2018-12-31 | Rule 6 | 730 | 35040 |
| US-SRM | SWC_F_MDS_3 | 2017-01-01 | 2018-12-31 | Rule 6 | 730 | 35040 |
| US-SRM | SWC_F_MDS_4 | 2017-01-01 | 2018-12-31 | Rule 6 | 730 | 35040 |
| US-SRM | SWC_F_MDS_5 | 2017-01-01 | 2018-12-31 | Rule 6 | 730 | 35040 |
| US-SRM | SWC_F_MDS_6 | 2017-01-01 | 2018-12-31 | Rule 6 | 730 | 35040 |
| US-SRM | SWC_F_MDS_7 | 2017-01-01 | 2018-12-31 | Rule 6 | 730 | 35040 |
| US-SRM | SWC_F_MDS_8 | 2017-01-01 | 2018-12-31 | Rule 6 | 730 | 35040 |
| US-SRG | TS_F_MDS_1 | 2017-01-01 | 2024-12-31 | Rule 6 | 2922 | 140256 |
| US-Wkg | ALL | 2025-01-01 | 2025-12-31 | Rule 12 | 365 | 17520 |

The correction step added one more row to the exclusion log: the Fsoil Rule 12 SWC15 mask at US-Wkg (`SWC_F_MDS_2`, TIMESTAMP_END 2018-08-06 21:30 to 2018-12-31 23:30).

**US-Wkg sensor-identity test** (`wkg_swc_identity.csv`).

- **Matching:** on TIMESTAMP_END, 2013–2020, FLUXNET QC = 0 half-hours only.
- **Tolerance:** 0.05 percentage points; the pass fraction is 99%.
- **RG82 rows:** SWRC rain gauge 82, read only from Fsoil `side_projects/swrc_soil_moisture/`, covering 2016–2019.

| Sensor | Period | Comparison | Expected | Half-hours | Within tolerance | Median diff | Passes |
|---|---|---|---|---|---|---|---|
| SWC5 | outside window, 2013-2020 | FLUXNET - Fsoil raw | +0.00 | 107676 | 100.00% | +0.00 | TRUE |
| SWC5 | inside Rule 11 window | FLUXNET - Fsoil raw | +0.00 | 32052 | 100.00% | +0.00 | TRUE |
| SWC5 | inside Rule 11 window | FLUXNET - (Fsoil raw - 8.00) | +8.00 | 32052 | 100.00% | +8.00 | TRUE |
| SWC15 | outside windows, 2013-2020 | FLUXNET - Fsoil raw | +0.00 | 113167 | 100.00% | +0.00 | TRUE |
| SWC15 | inside Rule 12 mask window | FLUXNET - Fsoil raw | +0.00 | 6216 | 100.00% | +0.00 | TRUE |
| SWC15 | inside Rule 12 2019 window | FLUXNET - Fsoil raw | +0.00 | 17371 | 100.00% | +0.00 | TRUE |
| SWC5 | outside window, 2016-2019 | FLUXNET - RG82 5 cm | +0.00 | 37772 | 100.00% | +0.00 | TRUE |
| SWC5 | inside Rule 11 window | FLUXNET - RG82 5 cm | +8.00 | 31956 | 100.00% | +8.00 | TRUE |
| SWC15 | outside windows, 2016-2019 | FLUXNET - RG82 15 cm | +0.00 | 45298 | 100.00% | +0.00 | TRUE |
| SWC15 | inside Rule 12 2019 window | FLUXNET - RG82 15 cm | +2.00 | 17370 | 100.00% | +2.00 | TRUE |

**Decision: corrections applied = TRUE.**

- **Criteria:** outside_SWC5=TRUE; outside_SWC15=TRUE; plus8_vs_fsoil_corrected=TRUE; plus8_vs_RG82=TRUE.
- **Applied:** SWC_F_MDS_1 -8.00 on TIMESTAMP_END 2017-03-01 00:00..2018-12-31 23:30; SWC_F_MDS_2 masked 2018-08-06 21:30..2018-12-31 23:30 and -2.00 on 2019-01-01 00:00..2019-12-31 23:30.
- **Required:** the identity outside the windows for both sensors, and the +8.00 against both the corrected Fsoil series and RG82 5 cm. Both +8.00 tests were required as the conservative choice.
- **Reported, not required:** the SWC15 checks. FLUXNET − RG82 15 cm in 2019 is 2.00 ± 0.05 on 100% of half-hours, measured to the 0.1-point RG82 resolution.

## 3. Soil moisture per site (Rule 5)

- **Sites:** core and sensitivity only. Secondary sites have no moisture term (Rule 14).
- **Tower probe:** the shallowest `SWC_F_MDS_n` (5 cm everywhere), QC = 0 half-hours only (Rule 15). The daily mean is used on Rule 3 days, after the exclusions and, at US-Wkg, after the Rule 11 and 12 corrections.

**Independent sensors**
- **US-Wkg:** the Kendall met-station 5 cm series (Russ Scott, `data/external/met_station/`).
- **US-Whs:** SWRC Lucky Hills met station LHMet (site 3001, SM5 column).
  - **Download:** `MeteorologicalSiteData/ls0107.out` to `ls19.out` from https://www.tucson.ars.ag.gov/metDAP/, on 2026-12-16, into `data/external/swrc/` (gitignored).
  - **Time taken:** found and downloaded in about 2 minutes of the 30 allowed.
  - **Location:** SWRC Table 1 places LHMet at UTM 589773 E, 3512434 N. US-Whs (31.7438 N, 110.0522 W) is at 589775 E, 3512429 N, so about 2–5 m apart.
  - **Sensor:** whole-percent readings, 20- to 30-minute intervals depending on the year, 2001–2019. No file for 2020 or later is on the server.
  - **Other Lucky Hills sources** exist but were not used: TDR profiles L1 and L2 (2003–2018) and rain gauge 83 (15 and 30 cm only).
- **Inclusion rule** (my choice; recorded in SESSION_LOG): an independent sensor enters the index if it overlaps the tower record and shows no floor step of 3 points or more and no value outside 0–60%. Runs of identical values and whole-percent resolution are reported but do not exclude a sensor, because the Kendall MET sensor in the frozen H is itself whole-percent.

**Screens** (report only; usable record, i.e. Rule 3 days after exclusions):
- **Runs:** runs of identical daily means lasting 5 days or more.
- **Floor steps:** steps of 3 points or more between consecutive years in the dry-season floor, the 5th percentile of May–June daily means, for years with at least 30 such days.
- **Range:** measured values outside 0–60%.
- **Resolution:** years in which at least 95% of measured readings are whole numbers.

The yearly floors and resolution are in `soil_moisture_screens_by_year.csv`.

| Site | Sensor | Depth m | Usable days | Period | Runs ≥5 d (longest) | Floor steps ≥3 | Outside 0–60 | Whole-% years | In index | Scaling (p01, p99) |
|---|---|---|---|---|---|---|---|---|---|---|
| US-Wkg | tower SWC_F_MDS_1 | 0.05 | 6183 | 2008-01-16 to 2024-12-31 | 0 (4) | 2016->2017: -4.3 | 43 | 2016 2017 2018 | TRUE | before 2017-02-28: p01 2.942, p99 23.154; from 2017-02-28: p01 0.984, p99 18.522 |
| US-Wkg | MET Kendall met station SM 5 cm | 0.05 | 7671 | 2004-01-01 to 2024-12-31 | 0 (2) | 2006->2007: +3.5 | 0 | none | TRUE | p01 2.781, p99 28.084 |
| US-Whs | tower SWC_F_MDS_1 | 0.05 | 6630 | 2007-06-30 to 2025-12-31 | 13 (35) | 2019->2020: -3.4 | 529 | 2008 2009 2010 2011 2012 2013 2014 2015 2016 2017 | TRUE | p01 0.000, p99 14.915 |
| US-Whs | LHMet SWRC Lucky Hills met station SM 5 cm | 0.05 | 6685 | 2001-07-22 to 2019-12-31 | 6 (8) | none | 0 | 2001 2002 2003 2004 2005 2006 2007 2008 2009 2010 2011 2012 2013 2014 2015 2016 2017 2018 2019 | TRUE | p01 3.278, p99 18.812 |
| US-SRG | tower SWC_F_MDS_1 | 0.05 | 6327 | 2008-03-08 to 2025-12-31 | 0 (2) | none | 0 | none | TRUE | p01 2.565, p99 17.499 |
| US-SRM | tower SWC_F_MDS_1 | 0.05 | 7241 | 2004-01-01 to 2025-12-31 | 0 (1) | none | 0 | none | TRUE | p01 1.549, p99 10.637 |
| US-LS1 | tower SWC_F_MDS_1 | 0.05 | 1635 | 2003-06-27 to 2007-12-21 | 0 (2) | none | 0 | none | TRUE | p01 2.916, p99 23.843 |
| US-LS2 | tower SWC_F_MDS_1 | 0.05 | 1643 | 2003-06-28 to 2007-12-31 | 0 (1) | none | 0 | none | TRUE | p01 2.214, p99 15.455 |

**Out-of-range values**
- **US-Whs:** the 529 values are 528 negative readings (minimum −0.38%: 72 in 2019, 446 in 2020, 10 in 2021) and one above 60%.
- **US-Wkg:** the 43 values are negative readings in 2020.
- These remain in the record, uncorrected.

**Index:** each sensor is rescaled to its own 1st–99th percentiles, the sensors are averaged (not clipped), and `index_ref` is the median of the index.

| Site | Index | Sensors | index_ref (median) |
|---|---|---|---|
| US-Wkg | H (full record 2008-2024); also H_frozen (Fsoil 2013-2020 scaling) | tower SWC_F_MDS_1; MET Kendall met station SM 5 cm | 0.3079 |
| US-Whs | sm_index | tower SWC_F_MDS_1; LHMet SWRC Lucky Hills met station SM 5 cm | 0.2129 |
| US-SRG | sm_index | tower SWC_F_MDS_1 | 0.2334 |
| US-SRM | sm_index | tower SWC_F_MDS_1 | 0.2665 |
| US-LS1 | sm_index | tower SWC_F_MDS_1 | 0.2759 |
| US-LS2 | sm_index | tower SWC_F_MDS_1 | 0.2882 |

**US-Wkg H:**
- **Tower SWC5:** after the Rule 11 correction, scaled separately before and from 2017-02-28, the one regime split Rule 11 allows.
- **Second sensor:** the met-station 5 cm series.
- **Full-record H:** percentiles over 2008–2024; 6,210 days; median 0.3079.
- **`H_frozen` for P3:** the Fsoil percentiles and H_ref (0.3135) from Fsoil `out/derived/reco_moisture_index_scaling.csv`, read only.
  - **Agreement with Fsoil:** over 2013–2020 it matches Fsoil's `meanH` on all 2,921 days; maximum absolute difference 0.00025, median about 1e-17.
  - **Source of the small differences:** Fsoil averages all finite half-hours, whereas this uses QC = 0 half-hours only.
  - **Coverage:** both H series run 2008–2024.

**US-Whs: tower vs LHMet** (`whs_lhmet_vs_tower.csv`; yearly statistics of paired Rule 3 days)

| Year | Paired days | r | Mean tower − LHMet | Median |
|---|---|---|---|---|
| 2007 | 179 | 0.959 | -5.37 | -5.10 |
| 2008 | 364 | 0.915 | -4.47 | -4.15 |
| 2009 | 365 | 0.869 | -4.88 | -4.67 |
| 2010 | 365 | 0.946 | -4.76 | -4.75 |
| 2011 | 353 | 0.864 | -4.75 | -4.06 |
| 2012 | 361 | 0.870 | -5.58 | -5.44 |
| 2013 | 364 | 0.730 | -6.22 | -5.77 |
| 2014 | 356 | 0.909 | -5.62 | -5.66 |
| 2015 | 344 | 0.820 | -5.48 | -5.59 |
| 2016 | 264 | 0.644 | -3.44 | -3.33 |
| 2017 | 365 | 0.940 | -3.72 | -3.83 |
| 2018 | 360 | 0.795 | -2.52 | -2.44 |
| 2019 | 362 | 0.885 | -3.77 | -3.75 |

## 4. Temperature driver per site

| Site | Group | Driver | Height/depth m | Measured days | Excluded days | Usable days | Usable period | Exclusion |
|---|---|---|---|---|---|---|---|---|
| US-Wkg | core | TS_F_MDS_1 | 0.05 | 7877 | 365 | 7512 | 2004-05-06 to 2024-12-31 | Kendall full-record run ends in 2024 (met-station series ends then) |
| US-Whs | core | TS_F_MDS_1 | 0.05 | 6728 | 0 | 6728 | 2007-06-30 to 2025-12-31 | none |
| US-SRG | core | TS_F_MDS_1 | 0.04 | 2899 | 2922 | 2899 | 2008-03-08 to 2016-04-04 | US-SRG 4 cm soil temperature 2017 to 2024 (PI-approved exclusion; gap-filled on almost every day) |
| US-SRM | core | TS_F_MDS_1 | 0.05 | 7955 | 0 | 7955 | 2004-01-01 to 2025-12-31 | none |
| US-CMW | secondary | TA_F | 14 | 7406 | 0 | 7406 | 2001-03-28 to 2021-12-31 | none |
| US-Mpj | secondary | TA_F | 8.2 | 6406 | 0 | 6406 | 2008-01-01 to 2025-12-30 | none |
| US-Seg | secondary | TA_F | 3.2 | 6629 | 0 | 6629 | 2007-01-02 to 2025-12-30 | none |
| US-Ses | secondary | TA_F | 3.2 | 6706 | 0 | 6706 | 2007-01-08 to 2025-12-30 | none |
| US-Vcm | secondary | TA_F | 23.9 | 6227 | 0 | 6227 | 2007-01-01 to 2025-12-30 | none |
| US-Vcp | secondary | TA_F | 28.2 | 6391 | 0 | 6391 | 2007-01-01 to 2025-12-30 | none |
| US-Wjs | secondary | TA_F | 10 | 6425 | 0 | 6425 | 2007-05-05 to 2025-09-30 | none |
| US-LS1 | sensitivity | TS_F_MDS_1 | 0.05 | 1648 | 0 | 1648 | 2003-06-27 to 2007-12-31 | none |
| US-LS2 | sensitivity | TS_F_MDS_1 | 0.05 | 1640 | 0 | 1640 | 2003-07-04 to 2007-12-31 | none |

- **Basis of the daily values:**
  - **TS:** the daily mean of QC = 0 half-hours, on Rule 3 days only.
  - **TA_F** (secondary sites): the mean of all half-hours, flagged by Rule 3.
  - **Rule 3 basis:** the share of half-hours with QC = 0; for TA_F that share uses `TA_F_QC`.
- **No substitution was made.**
- **US-SRG, 2017–2024:** `srg_ts_next_depth_availability.csv`.
  - Neither the 4 cm nor the 8 cm sensor (TS_F_MDS_2) has a measured day in 2017–2024.
  - The substitution question is in the unknown log.
  - US-SRG therefore has temperature only for 2008-03-08 to 2016-04-04, with no measured TS_F_MDS_1 day after 2016-04-04 even before the exclusion; the 2025 TS days are also unmeasured.

## 5. Daily driver files

Each file is `data/processed/drivers_<SITE>.csv` (gitignored). Columns:
- **`date`, `year`.**
- **RECO and GPP:** `RECO_<NT|DT>_<VUT|CUT>` and `GPP_…` in µmol m⁻² s⁻¹, each with `_qc50` (informational since the Rule 3 amendment).
- **Rain:** `P_F`, `P_ERA`, `P_measured`, `P_F_qc50` (informational).
- **Temperature:** `temp`, `temp_variable`, `temp_measured`, `temp_excluded`.
- **Soil moisture** (core and sensitivity sites): `sm_index`, `sm_index_n_sensors`, `sm_index_ref`; US-Wkg also has `H_frozen` and `H_frozen_ref`.

Row and column counts are in `driver_file_summary.csv`. The US-Wkg file ends on 2024-12-31 (Rule 12).

**Units**
- **Conversion:** `to_umol_m2_s()` in `R/units.R` converts every flux. The HH units (µmol CO2 m⁻² s⁻¹, from BIFVARINFO_HH) pass through unchanged; gC m⁻² d⁻¹ is multiplied by 10⁶/(12.011 × 86400).
- **Test:** `tests/test_unit_conversion.R` passes.
- **Cross-check** against the FLUXNET DD files, which are converted from gC m⁻² d⁻¹ with the same function (`unit_check_dd_vs_hh.csv`):
  - **Units confirmed:** RECO_NT_CUT agrees to within 0.001 µmol m⁻² s⁻¹ on 100% of days at 9 sites, with median differences of about 1e-5.
  - **Where they differ:** RECO at US-CMW, US-Mpj, US-Wjs and US-LS1, and GPP at most sites. These differences are not a constant factor; they are in the unknown log.

**u\* method and partitioning** (`ustar_method_by_analysis.csv`; Rules 7 and 9):

| Site | Analysis A | Analysis B | NEE VUT QC available | Partitioning |
|---|---|---|---|---|
| US-Wkg | VUT | CUT | TRUE | NT and DT |
| US-Whs | CUT | CUT | FALSE | NT and DT |
| US-SRG | VUT | CUT | TRUE | NT and DT |
| US-SRM | VUT | CUT | TRUE | NT and DT |
| US-CMW | VUT | CUT | TRUE | NT and DT |
| US-Mpj | VUT | CUT | TRUE | NT and DT |
| US-Seg | VUT | CUT | TRUE | NT and DT |
| US-Ses | VUT | CUT | TRUE | NT and DT |
| US-Vcm | VUT | CUT | TRUE | NT only (no DT in the product; Rule 9) |
| US-Vcp | VUT | CUT | TRUE | NT and DT |
| US-Wjs | VUT | CUT | TRUE | NT and DT |
| US-LS1 | VUT | CUT | TRUE | NT and DT |
| US-LS2 | VUT | CUT | TRUE | NT and DT |

## 6. Unknown-log entries raised in P2

| Site | Item | Question | Script |
|---|---|---|---|
| US-Wkg | tower SWC_F_MDS_1 | Suspected step in the dry-season floor (5th percentile of May-June daily means) of >= 3 points: 2016->2017: -4.3. Not corrected (Rule 11). Is it a sensor change? It coincides with the rain gauge 82 break at 2017-02-28, which H already scales separately (the one split Rule 11 allows). | R/05_soil_moisture.R |
| US-Wkg | MET Kendall met station SM 5 cm | Suspected step in the dry-season floor (5th percentile of May-June daily means) of >= 3 points: 2006->2007: +3.5. Not corrected (Rule 11). Is it a sensor change? H uses 2008-2024 only. | R/05_soil_moisture.R |
| US-Whs | tower SWC_F_MDS_1 | Suspected step in the dry-season floor (5th percentile of May-June daily means) of >= 3 points: 2019->2020: -3.4. Not corrected (Rule 11). Is it a sensor change? | R/05_soil_moisture.R |
| US-Wkg | GPP_NT_CUT_REF DD vs HH | The FLUXNET DD value differs from the mean of the HH values by more than 0.001 umol m-2 s-1 on 94% of days (median |diff| 0.0140, max 2.304 umol m-2 s-1). Not a unit factor: RECO agrees to ~1e-5 at most sites. Drivers use the HH mean; is the DD product computed differently (e.g. negative GPP handling, day coverage)? | R/07_drivers.R |
| US-SRM | GPP_NT_CUT_REF DD vs HH | The FLUXNET DD value differs from the mean of the HH values by more than 0.001 umol m-2 s-1 on 94% of days (median |diff| 0.0127, max 0.666 umol m-2 s-1). Not a unit factor: RECO agrees to ~1e-5 at most sites. Drivers use the HH mean; is the DD product computed differently (e.g. negative GPP handling, day coverage)? | R/07_drivers.R |
| US-CMW | RECO_NT_CUT_REF DD vs HH | The FLUXNET DD value differs from the mean of the HH values by more than 0.001 umol m-2 s-1 on 99% of days (median |diff| 0.0896, max 2.455 umol m-2 s-1). Not a unit factor: RECO agrees to ~1e-5 at most sites. Drivers use the HH mean; is the DD product computed differently (e.g. negative GPP handling, day coverage)? | R/07_drivers.R |
| US-CMW | GPP_NT_CUT_REF DD vs HH | The FLUXNET DD value differs from the mean of the HH values by more than 0.001 umol m-2 s-1 on 99% of days (median |diff| 0.0597, max 4.145 umol m-2 s-1). Not a unit factor: RECO agrees to ~1e-5 at most sites. Drivers use the HH mean; is the DD product computed differently (e.g. negative GPP handling, day coverage)? | R/07_drivers.R |
| US-Mpj | RECO_NT_CUT_REF DD vs HH | The FLUXNET DD value differs from the mean of the HH values by more than 0.001 umol m-2 s-1 on 88% of days (median |diff| 0.0072, max 0.324 umol m-2 s-1). Not a unit factor: RECO agrees to ~1e-5 at most sites. Drivers use the HH mean; is the DD product computed differently (e.g. negative GPP handling, day coverage)? | R/07_drivers.R |
| US-Mpj | GPP_NT_CUT_REF DD vs HH | The FLUXNET DD value differs from the mean of the HH values by more than 0.001 umol m-2 s-1 on 95% of days (median |diff| 0.0157, max 1.259 umol m-2 s-1). Not a unit factor: RECO agrees to ~1e-5 at most sites. Drivers use the HH mean; is the DD product computed differently (e.g. negative GPP handling, day coverage)? | R/07_drivers.R |
| US-Seg | GPP_NT_CUT_REF DD vs HH | The FLUXNET DD value differs from the mean of the HH values by more than 0.001 umol m-2 s-1 on 92% of days (median |diff| 0.0103, max 0.310 umol m-2 s-1). Not a unit factor: RECO agrees to ~1e-5 at most sites. Drivers use the HH mean; is the DD product computed differently (e.g. negative GPP handling, day coverage)? | R/07_drivers.R |
| US-Ses | GPP_NT_CUT_REF DD vs HH | The FLUXNET DD value differs from the mean of the HH values by more than 0.001 umol m-2 s-1 on 92% of days (median |diff| 0.0103, max 0.541 umol m-2 s-1). Not a unit factor: RECO agrees to ~1e-5 at most sites. Drivers use the HH mean; is the DD product computed differently (e.g. negative GPP handling, day coverage)? | R/07_drivers.R |
| US-Vcm | GPP_NT_CUT_REF DD vs HH | The FLUXNET DD value differs from the mean of the HH values by more than 0.001 umol m-2 s-1 on 88% of days (median |diff| 0.0139, max 1.282 umol m-2 s-1). Not a unit factor: RECO agrees to ~1e-5 at most sites. Drivers use the HH mean; is the DD product computed differently (e.g. negative GPP handling, day coverage)? | R/07_drivers.R |
| US-Vcp | GPP_NT_CUT_REF DD vs HH | The FLUXNET DD value differs from the mean of the HH values by more than 0.001 umol m-2 s-1 on 91% of days (median |diff| 0.0249, max 3.094 umol m-2 s-1). Not a unit factor: RECO agrees to ~1e-5 at most sites. Drivers use the HH mean; is the DD product computed differently (e.g. negative GPP handling, day coverage)? | R/07_drivers.R |
| US-Wjs | RECO_NT_CUT_REF DD vs HH | The FLUXNET DD value differs from the mean of the HH values by more than 0.001 umol m-2 s-1 on 92% of days (median |diff| 0.0113, max 0.429 umol m-2 s-1). Not a unit factor: RECO agrees to ~1e-5 at most sites. Drivers use the HH mean; is the DD product computed differently (e.g. negative GPP handling, day coverage)? | R/07_drivers.R |
| US-Wjs | GPP_NT_CUT_REF DD vs HH | The FLUXNET DD value differs from the mean of the HH values by more than 0.001 umol m-2 s-1 on 85% of days (median |diff| 0.0065, max 0.486 umol m-2 s-1). Not a unit factor: RECO agrees to ~1e-5 at most sites. Drivers use the HH mean; is the DD product computed differently (e.g. negative GPP handling, day coverage)? | R/07_drivers.R |
| US-LS1 | RECO_NT_CUT_REF DD vs HH | The FLUXNET DD value differs from the mean of the HH values by more than 0.001 umol m-2 s-1 on 70% of days (median |diff| 0.0041, max 0.527 umol m-2 s-1). Not a unit factor: RECO agrees to ~1e-5 at most sites. Drivers use the HH mean; is the DD product computed differently (e.g. negative GPP handling, day coverage)? | R/07_drivers.R |
| US-LS1 | GPP_NT_CUT_REF DD vs HH | The FLUXNET DD value differs from the mean of the HH values by more than 0.001 umol m-2 s-1 on 96% of days (median |diff| 0.0277, max 0.741 umol m-2 s-1). Not a unit factor: RECO agrees to ~1e-5 at most sites. Drivers use the HH mean; is the DD product computed differently (e.g. negative GPP handling, day coverage)? | R/07_drivers.R |
| US-LS2 | GPP_NT_CUT_REF DD vs HH | The FLUXNET DD value differs from the mean of the HH values by more than 0.001 umol m-2 s-1 on 85% of days (median |diff| 0.0104, max 1.375 umol m-2 s-1). Not a unit factor: RECO agrees to ~1e-5 at most sites. Drivers use the HH mean; is the DD product computed differently (e.g. negative GPP handling, day coverage)? | R/07_drivers.R |
| US-SRG | temperature driver 2017-2024 | TS_F_MDS_1 (4 cm) is excluded 2017-2024 (Rule 6) and no depth was substituted. The next depth, TS_F_MDS_2 (0.08 m), is measured on 0 of 2922 days in 2017-2024. TS_F_MDS_1 has no measured day after 2016-04-04, so 2016 and 2025 are also unmeasured outside the Rule 6 window. Substitute another depth (or another driver) for those years, or leave them without a temperature driver? | R/06_temperature.R |

## Files in this folder

Every file has a `.meta.json` (run time, commit, script, inputs with snapshot and DOIs, session info, notes).

| File | Content | Script |
|---|---|---|
| `measured_days_by_site_year.csv` | fraction of Rule 3 days per site, variable (every depth), year | R/03 |
| `rain_sources_by_site_year.csv` | annual P_F, P_ERA, measured, MDS and ERA5 amounts and shares | R/03 |
| `exclusions_applied.csv` | Rule 6 / Rule 12 exclusions with days and half-hours | R/04 |
| `wkg_swc_identity.csv` | US-Wkg sensor-identity statistics | R/04 |
| `wkg_corrections_decision.csv` | whether Fsoil Rules 11/12 were applied, and why | R/04 |
| `soil_moisture_choice.csv` | sensors, depths, sources, periods, screens, percentiles, inclusion, reason | R/05 |
| `soil_moisture_screens_by_year.csv` | yearly usable days, dry-season floor, whole-percent fraction | R/05 |
| `whs_lhmet_vs_tower.csv` | US-Whs tower vs LHMet, yearly | R/05 |
| `temperature_driver_choice.csv` | temperature driver per site | R/06 |
| `srg_ts_next_depth_availability.csv` | US-SRG TS_F_MDS_1 and TS_F_MDS_2 measured days, 2017-2024 | R/06 |
| `ustar_method_by_analysis.csv` | u* method for Analyses A and B; partitioning | R/07 |
| `driver_file_summary.csv` | driver-file columns, rows, non-missing counts | R/07 |
| `unit_check_dd_vs_hh.csv` | HH daily mean vs DD (converted) agreement | R/07 |
| `session_info_03.txt … session_info_07.txt` | sessionInfo() | R/03–R/07 |
