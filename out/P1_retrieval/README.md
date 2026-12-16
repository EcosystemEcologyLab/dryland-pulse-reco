# P1 report: repository setup and FLUXNET retrieval (2026-12-16)

Prompt: `logs/prompts/2026-12-16_P1-setup-retrieval.md`. This report contains metadata only, with
no data values. The data are in `data/raw/` (13 ZIPs, 2.2 GB) and `data/extracted/` (91 files,
6.3 GB), both gitignored.

## Summary

- **All 13 sites downloaded and extracted on the first attempt**, with no retries. Each site
  has 7 files: BIF, BIFVARINFO_HH, BIFVARINFO_DD, FLUXMET_HH, FLUXMET_DD, ERA5_HH and ERA5_DD.
- **Product:** FLUXNET-1F `v1.3_r1` from AmeriFlux (AMP) for every site.
- **ONEFlux version:** 1.3.5-rc for 12 sites; **1.3.6-rc for US-LS2**.
- **Native resolution:** half-hourly (HH) at every site; none is hourly (HR).
- **Live listing:** the live `flux_listall()` (785 sites) shows the same product name and year range as the
  pinned manifest for all 13 sites. The downloads used the pinned manifest's links.
- **Unexpected findings**, all logged in `logs/unknown_log.csv`, uncorrected:
  - **US-Whs** has no `NEE_VUT_*` columns at HH or DD, so `NEE_VUT_REF_QC` is missing too.
    Yet `RECO_*_VUT_*` and `GPP_*_VUT_*` are present.
  - **US-Vcm** has no daytime-partitioned `RECO_DT_*` or `GPP_DT_*`.
  - The **six Litvak sites** (US-Mpj, US-Seg, US-Ses, US-Vcm, US-Vcp, US-Wjs) have **no
    `TS_*` or `SWC_*` columns** at HH.
  - **US-CMW** has a single soil-moisture series, at −0.65 m.
  - **US-Wkg** runs to 2025, but Rule 12 ends Kendall's run in 2024.
  - No site has raw (non-gap-filled) `SWC_*` or `TS_*` columns; FLUXNET-1F carries only
    `*_F_MDS_*`.
- **Plan (P1 addendum).** At first P1 found no plan. The P1 addendum named
  `~/Research/R/fluxnet_pulse_sites_plan_20261215.md`, which does not exist either. The file was found
  only in `~/Downloads/` and copied to `docs/plan.md`. Its "PI decisions, 16 December 2026"
  are now Scientific Rules 1–9 in CLAUDE.md. Rule 7 (CUT fallback at US-Whs) and Rule 9 (NT only at
  US-Vcm) answer two of the findings above, and Rules 8 and 12 answer the US-Wkg 2025 question
  (see `logs/unknown_log.csv`).

## Sites

The HH and DD columns give the calendar years with rows, from the timestamp columns. Every HH year
present has a full year of rows. The MB columns are file sizes.

| Site | Group | Product (v1.3_r1) | ONEFlux | DOI | Res. | HH years | DD years | ZIP MB | Extracted MB |
|---|---|---|---|---|---|---|---|---|---|
| US-Wkg | core | AMF_US-Wkg_FLUXNET_2004-2025 | 1.3.5-rc | 10.17190/AMF/1984575 | HH | 2004–2025 (22) | 2004–2025 | 230.7 | 675.4 |
| US-Whs | core | AMF_US-Whs_FLUXNET_2007-2025 | 1.3.5-rc | 10.17190/AMF/1984574 | HH | 2007–2025 (19) | 2007–2025 | 141.0 | 510.0 |
| US-SRG | core | AMF_US-SRG_FLUXNET_2008-2025 | 1.3.5-rc | 10.17190/AMF/2204877 | HH | 2008–2025 (18) | 2008–2025 | 200.9 | 568.7 |
| US-SRM | core | AMF_US-SRM_FLUXNET_2004-2025 | 1.3.5-rc | 10.17190/AMF/2475756 | HH | 2004–2025 (22) | 2004–2025 | 250.5 | 702.3 |
| US-CMW | secondary | AMF_US-CMW_FLUXNET_2001-2021 | 1.3.5-rc | 10.17190/AMF/3028957 | HH | 2001–2021 (21) | 2001–2021 | 220.5 | 631.7 |
| US-Mpj | secondary | AMF_US-Mpj_FLUXNET_2008-2025 | 1.3.5-rc | 10.17190/AMF/1832161 | HH | 2008–2025 (18) | 2008–2025 | 181.4 | 536.5 |
| US-Seg | secondary | AMF_US-Seg_FLUXNET_2007-2025 | 1.3.5-rc | 10.17190/AMF/1984572 | HH | 2007–2025 (19) | 2007–2025 | 195.1 | 581.2 |
| US-Ses | secondary | AMF_US-Ses_FLUXNET_2007-2025 | 1.3.5-rc | 10.17190/AMF/1984573 | HH | 2007–2025 (19) | 2007–2025 | 187.9 | 579.1 |
| US-Vcm | secondary | AMF_US-Vcm_FLUXNET_2007-2025 | 1.3.5-rc | 10.17190/AMF/2229391 | HH | 2007–2025 (19) | 2007–2025 | 144.6 | 447.6 |
| US-Vcp | secondary | AMF_US-Vcp_FLUXNET_2007-2025 | 1.3.5-rc | 10.17190/AMF/2229392 | HH | 2007–2025 (19) | 2007–2025 | 177.5 | 548.6 |
| US-Wjs | secondary | AMF_US-Wjs_FLUXNET_2007-2025 | 1.3.5-rc | 10.17190/AMF/1871146 | HH | 2007–2025 (19) | 2007–2025 | 184.6 | 563.6 |
| US-LS1 | sensitivity | AMF_US-LS1_FLUXNET_2003-2007 | 1.3.5-rc | 10.17190/AMF/3027342 | HH | 2003–2007 (5) | 2003–2007 | 66.1 | 197.7 |
| US-LS2 | sensitivity | AMF_US-LS2_FLUXNET_2003-2007 | **1.3.6-rc** | 10.17190/AMF/2204870 | HH | 2003–2007 (5) | 2003–2007 | 67.2 | 198.6 |

**Native resolution:** the manifest has no resolution column; neither does the annual repo's snapshot. Resolution is taken
from `PRODUCT_TIME_RESOLUTION` in each site's BIFVARINFO_HH file, which agrees with the file names
(`_HH_`) at all 13 sites.

The ERA5 files cover 1981–2025 at every site; FLUXMET follows the product years. The years above
are the years with rows. Coverage of individual variables within those years is a P2 question.

## Variables at HH

The full table is in `hh_variables.csv`. "Present" means the column exists in FLUXMET_HH.

**Flux variables (`*_REF`)**

| Site | NEE VUT / CUT (+QC) | RECO NT VUT / CUT | RECO DT VUT / CUT | GPP NT VUT / CUT | GPP DT VUT / CUT |
|---|---|---|---|---|---|
| US-Whs | **missing** / yes | yes / yes | yes / yes | yes / yes | yes / yes |
| US-Vcm | yes / yes | yes / yes | **missing** / **missing** | yes / yes | **missing** / **missing** |
| other 11 sites | yes / yes | yes / yes | yes / yes | yes / yes | yes / yes |

FLUXNET has no QC column for RECO or GPP. Their quality follows the NEE QC of the same USTAR
method (`NEE_VUT_REF_QC` or `NEE_CUT_REF_QC`). At US-Whs there is therefore no QC for the
VUT-based RECO and GPP. `_USTAR50`, `_MEAN`, `_SE` and percentile versions are also in the files; they were not checked
one by one.

**Meteorological variables:** `P_F`, `P_F_QC`, `P_ERA`, `TA_F`, `TA_F_QC`, `TA_F_MDS` and
`TA_F_MDS_QC` are present at all 13 sites. `P_ERA` has no QC column; it is in both FLUXMET_HH and
ERA5_HH.

**Soil variables:** gap-filled (`TS_F_MDS_n`, `SWC_F_MDS_n`, each with `_QC`), with depths in metres
from BIFVARINFO_HH `VAR_INFO_HEIGHT` (negative = below the surface). Each variable has one
BIFVARINFO entry, so no depth or instrument change is recorded.

| Site | TS_F_MDS depths (m) | SWC_F_MDS depths (m) |
|---|---|---|
| US-Wkg | 0.05, 0.15, 0.30 | 0.05, 0.15, 0.30 |
| US-Whs | 0.05, 0.12, 0.30, 0.50, 0.75, 1.0 | 0.05, 0.12, 0.30, 0.50, 0.75, 1.0 |
| US-SRG | 0.04, 0.08, 0.18, 0.28, 0.45, 0.75 | 0.05, 0.10, 0.20, 0.30, 0.45, 0.75 |
| US-SRM | 0.05, 0.10, 0.20, 0.30, 0.50, 0.70, 1.0, 1.3 | 0.05, 0.10, 0.20, 0.30, 0.50, 0.70, 1.0, 1.3 |
| US-CMW | 0.05, 0.12, 0.22, 0.325, 0.475, 0.65 | **0.65 only** |
| US-Mpj, US-Seg, US-Ses, US-Vcm, US-Vcp, US-Wjs | **none** | **none** |
| US-LS1 | 0.05, 0.10, 0.20, 0.30, 0.50, 0.80 | 0.05, 0.10, 0.20, 0.30, 0.50, 0.80 |
| US-LS2 | 0.05, 0.10, 0.20, 0.30, 0.50, 0.80 | 0.05, 0.10, 0.20, 0.30, 0.50, 0.80 |

The table above lists absolute depths. At US-Whs, layers 4–6 have a `VAR_INFO_DATE` of 2019-06-30,
so the deep sensors start in mid-2019. Some entries list several instruments, for example
`SWC-TDR;SWC-TDR;SWC-TDR`, which suggests replicate sensors combined into one series. Instrument
and date for every series are in `soil_sensor_depths.csv`.

**Raw soil columns:** no site has `SWC_*` or `TS_*` columns other than `*_F_MDS_*`. Rule 15
compares measured soil moisture on QC = 0 half-hours, so P2 will use `SWC_F_MDS_n` where
`SWC_F_MDS_n_QC == 0`.

## Software

| Component | Version |
|---|---|
| R | 4.6.0 (2026-04-24), renv 1.2.3, lockfile `renv.lock` (60 packages) |
| fluxnet (R) | 0.3.2.9000, `EcosystemEcologyLab/fluxnet-package@d824d13f1f9ec4b637f795eb4f403f6edd4c96e6` |
| reticulate, readr, dplyr, jsonlite, vroom, processx | 1.48.0, 2.2.0, 1.2.1, 2.0.0, 1.7.1, 3.10.0 |
| Python | 3.12.13 (Homebrew), in this repo's virtualenv `.venv-fluxnet-shuttle/` |
| fluxnet-shuttle | 0.3.7 (git tag `0.3.7`, commit `3f3bd7670ca9bd95fd30282dbea3f08d6aa0fa7e`) |

The fluxnet package version comes from fluxnet-annual-2026's macOS renv lockfile
(`renv/profiles/macos/renv.lock`; the repo has no top-level `renv.lock`). That repo's
codespace profile pins v0.3.1 instead. Because this machine runs macOS, the macOS pin was used.

`FLUXNET_SHUTTLE_VERSION` is pinned to `0.3.7.post0+dirty`, the value in
fluxnet-annual-2026 `R/pipeline_config.R`. The tag-0.3.7 build reports `0.3.7`, so
`check_pipeline_config()` prints a mismatch warning on every run (`check_pipeline_config.txt`).
The annual repo's own virtualenv (`~/.virtualenvs/fluxnet_annual_2026`) also reports `0.3.7`.
The shared `~/.virtualenvs/fluxnet` has 0.3.8 and was not used: `config/pipeline_config.R`
points `RETICULATE_PYTHON` at this repo's virtualenv, overriding `~/.Renviron`.

## Conventions and sources

- **Conventions** follow fluxnet-annual-2026 at commit `b9895555f20f69febe0ee30f7c7430bd39b4ce01`:
  `R/pipeline_config.R` and `scripts/01_download.R`, `scripts/02_extract.R`.
- **Manifest:** `config/site_manifest.csv` holds the 13 rows of
  `data/snapshots/fluxnet_shuttle_snapshot_20260920T102211.csv` (same commit), with
  `site_group`, `source_path` and `source_commit` added.
- **Credentials** were read from the environment (`AMERIFLUX_USER_NAME`, `AMERIFLUX_USER_EMAIL`,
  `AMERIFLUX_INTENDED_USE`, set in `~/.Renviron`). They were never printed, written or logged.
- **Choices differing from the annual repo** (conservative): ZIPs are kept after extraction
  (`FLUXNET_DELETE_ZIPS = FALSE`); the `flux_listall()` cache is in `data/raw/listall_cache/`
  rather than the shared user cache; and every path is fixed inside this repo
  (`FLUXNET_DATA_ROOT` is ignored).

## Files in this folder

Every file has a `.meta.json` with `run_datetime_utc`, `pipeline_version`, `input_sources`
(snapshot path and site DOIs), `r_session_info` and `notes`.

| File | Content | Script |
|---|---|---|
| `retrieval_status.csv` | per site: download and extract result, attempts, ZIP bytes, extracted bytes, file count | R/01 |
| `listall_vs_manifest.csv` | live `flux_listall()` vs pinned manifest (product, years) | R/01 |
| `file_inventory.csv` | `flux_discover_files()` output for the 13 sites, relative paths, bytes | R/01 |
| `check_pipeline_config.txt` | config check messages and warnings | R/01 |
| `site_summary.csv` | one row per site: product, version, DOI, resolution, years, sizes, notes | R/02 |
| `hh_variables.csv` | site × checked HH variable: present, QC column, QC present, depth | R/02 |
| `soil_sensor_depths.csv` | BIFVARINFO_HH entries for TS/SWC: depth, date, instrument, unit | R/02 |
| `sites/<SITE>.csv` | per-site inventory (long form: product items, variables, files) | R/02 |
| `session_info_01.txt`, `session_info_02.txt` | `sessionInfo()` | R/01, R/02 |

**Reproduce:** run `Rscript R/00_install_shuttle.R`, then `Rscript R/01_retrieve.R`, then
`Rscript R/02_inventory.R`.
