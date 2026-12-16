# Plan: multi-site replication of the Fsoil pulse-respiration analysis

Status: approved to start, 16 December 2026. Written for David Moore (PI). The PI decisions of 16 December, listed next, override anything marked "PI decision" further down.

## PI decisions, 16 December 2026

1. **Location:** a new repository, set up from the lab-principles templates.
2. **Sites:**
   - core sites for all three models: US-Wkg, US-Whs, US-SRG and US-SRM;
   - US-CMW and the six Litvak sites as a secondary set;
   - US-LS1 and US-LS2 as a sensitivity case only;
   - US-MtB out.
3. **Measured-day threshold:** 50%. A day counts as measured for a variable when at least 50% of its half-hours are measured (HH QC = 0). Soil moisture and soil temperature also keep Kendall's at least 24 of 48 half-hours (Rule 16).
4. **ERA5-filled rain, a test rather than a rule:**
   - First assume ERA5 is fine, and define pulses from `P_F` as distributed.
   - Then compare pulses from measured rain only with pulses from `P_F` (and from `P_ERA`) where the two overlap.
   - Report how many pulse days and pulse shares differ, by site and year, and how the model results change. The PI then decides whether ERA5-filled rain can be kept.
5. **Best available soil moisture:** chosen unsupervised. The agent makes the simplest, most defensible choice at each site and documents it in a table for later review.
6. **Site exclusions approved:**
   - US-Wkg soil moisture 2004 to 2007;
   - US-SRM soil moisture 2017 to 2018;
   - US-SRG 4 cm soil temperature 2017 to 2024.
   - The US-Wkg SWC5 and SWC15 corrections follow Fsoil Rules 11 and 12.
7. **VUT and CUT:** run both as separate analyses. Analysis A uses VUT, with the annual paper's per-site fallback to CUT at US-Whs. Analysis B uses CUT at every site. Compare them.
8. **Period:** the full record at every site, as far as the data allow. The Kendall bridge test also runs on 2013 to 2020, against the frozen result.
9. **Partitioning:** run nighttime (NT) and daytime (DT) as separate analyses and compare them. DT is missing at US-MtB and US-Vcm; both are low-importance sites, so NT only there.

The primary analysis, against which the others are compared, is NT RECO, VUT with the US-Whs fallback, and `P_F` pulses.

## Purpose

Replicate the Fsoil_aridlands pulse-respiration analysis (US-Wkg) at other dryland flux sites run by Russ Scott, using one consistent download, processing and QA/QC path. The analysis compares three models of ecosystem respiration: a lumped model, a rainfall-event pulse/non-pulse (P-NP) switch, and a soil-water threshold switch.

## Where things are

- **Fsoil repo:** github.com/davidjpmoore/Fsoil_aridlands, branch `bug-fixes` (master is out of date and has no CLAUDE.md). The mini clone is the only one that edits it.
- **Fsoil site inventory** (read-only, commits `0d42c09` to `12e70ac`, 15 Dec 2026): `side_projects/fluxnet_pulse_sites/01_inventory/` (README plus item0 to item7 CSVs).
- **Independent soil-moisture check:** `side_projects/swrc_soil_moisture/` on `bug-fixes`.
- **FLUXNET annual-paper repo:** EcosystemEcologyLab/fluxnet-annual-2026, at `~/Research/R/fluxnet-annual-2026` on the mini. It is the source of the download machinery and conventions. Read it only; never write to it from this project.
- **Locked manifest:** `data/snapshots/fluxnet_shuttle_snapshot_20260920T102211.csv` in the FLUXNET repo (781 sites).
- **Lab principles and templates:** github.com/EcosystemEcologyLab/lab-principles.

## What the inventory found (20 Sep 2026 snapshot)

**Sites.** Fourteen sites list Russ Scott or Marcy Litvak as PI, all with AmeriFlux FLUXNET (ONEFlux) v1.3_r1 products.
- Scott (8): US-CMW, US-LS1, US-LS2, US-MtB (co-PI with Barron-Gafford), US-SRG, US-SRM, US-Whs, US-Wkg.
- Litvak (6): US-Mpj, US-Seg, US-Ses, US-Vcm, US-Vcp, US-Wjs.

**Limits that apply to all 14:**
- The FLUXNET repo kept only daily (DD), monthly and yearly files and deleted the zips. Nothing is half-hourly (HH).
- Precipitation is `P_F` only. On days with `P_F_QC = 0` it equals ERA5 (`P_ERA`).
  - The filled share is small at most Scott sites (up to about 1 to 19% per year).
  - It is high in some Litvak years: US-Vcm is 77 to 97% filled in 2013, 2014 and 2025, and the first one to three years at several sites are entirely ERA5.
- Daily `_QC` is the fraction of half-hours that were measured or good-quality gap-filled. It cannot separate the two; that needs HH.
- Units: daily RECO and GPP are in g C m-2 d-1. The Fsoil pipeline uses umol m-2 s-1.

**Drivers by site:**
- The 8 Scott sites have `P_F`, RECO, GPP, soil temperature (`TS_F_MDS_1`) and soil water (`SWC_F_MDS_1`), so all three models can in principle be fitted.
- The 6 Litvak sites have no soil temperature or soil water in any file. Only the P-NP split (rain only) can run there without another driver.

**Site-specific problems:**
- **US-Whs:** every VUT column is empty; only CUT is populated.
- **US-SRG:** the 4 cm soil temperature is gap-filled on almost every day from 2017 to 2024.
- **US-SRM:** soil water is gap-filled for most of 2017 and 2018, with a repeating weekly plateau.
- **US-CMW:** the only soil-water probe is at 65 cm, and its floor shifts about +2 points from 2016.
- **US-Wkg, 2004 to 2007:** soil water reads about 0%, including 100 days at exactly 0.
- **US-Wkg, 2017 to 2018:** the SWC5 offset. The SWRC comparison shows the tower 5 cm series equals the SWRC rain gauge 82 sensor with exactly +8.00 percentage points added from 2017-03-01 00:00 to 2018-12-31. The independent Kendall met-station sensor, 3 m from the tower, shows no step. The step is in the tower record, not in the soil.
- **US-Wkg, units:** SWC is in whole percent from 2008 to 2018.
- **US-MtB:** no daytime-partitioned (DT) RECO/GPP, few fully measured days, and no flux data in 2009.
- **US-Vcm:** no DT RECO/GPP.

**Questions the inventory flagged:**
- what counts as a "measured" day;
- whether CUT can stand in for VUT at US-Whs;
- its own soil-water screens, which missed the US-CMW and US-SRM problems;
- the 65 cm probe depth at US-CMW.

A QA/QC follow-up prompt was written but has not been run. Its results bear on the measured-day question.

## Decisions already taken in Fsoil (15 and 16 Dec 2026; SESSION_LOG.md and CLAUDE.md on `bug-fixes`)

**The Kendall analysis is frozen.** The annotated tag is `analysis-freeze-2026-12-16`, "Kendall analysis frozen before FLUXNET record expansion". It is not merged to master. Rule 7 (site and period fixed) still stands, and production reproduces 70 of 70 outputs byte for byte.

**Rules that now define the Kendall analysis** (CLAUDE.md Rules 2, 6 and 11 to 20):
- **Rule 11, SWC5:** minus 8.00 percentage points on `TIMESTAMP_END` 2017-03-01 00:00 to 2018-12-31 23:30 inclusive, applied to half-hours before daily aggregation. This settles the "correct or exclude" question below.
- **Rule 12, SWC15:** masked from 2018-08-06 21:30 to 2018-12-31; 2019 minus 2.00; 2020 flagged.
- **Rule 17:** SWC30 is dropped.
- **Rule 16:** tower daily means need at least 24 of 48 half-hours. This needs half-hourly data.
- **Reco moisture driver (Rule 19):** the two-probe index H, built from the tower SWC5 and Russ Scott's met-station 5 cm series, each rescaled by its own 1st to 99th percentiles. The moisture term is (H/H_ref)^a, monotonic, with H_ref the median of H.
- **Reco threshold (Rule 2):** selected from the data on H (grid 0.05 to 0.95), re-selected inside each leave-one-year-out fold. The nested CV is the headline.
- **Bounds (Rule 6):** no upper bound on n. The c4 bound applies to the Rsoil form only.
- **Chambers (Rules 13 to 15, 18 and 20):** Kendall only; no other site has chambers.

**Fsoil's tower input is not the FLUXNET product.** `R/01_read_eddy.R` reads site-supplied half-hourly files (`AddedPartionedCflux_US-Wkg_HH_*`, `GapfilledPartitionedFluxes_US-Wkg_HH_*`) with their own partitioned RECO. A US-Wkg run on the FLUXNET product will therefore differ in RECO by design.

**Still open in Fsoil:**
- Rsoil free optimum;
- the H choices in the diagnostics;
- figure approvals;
- tracked raw data;
- the merge to master.

The inventory's QA/QC follow-up has not been run.

**What this means for the expansion:**
1. **Reco only.** Rsoil cannot be extended to other sites.
2. **Best available soil moisture at each site (PI decision, 16 Dec 2026).**
   - **What it means:** each site uses its best near-surface soil-moisture record. That is the shallowest reliable tower probe, plus any independent co-located sensor, such as an SWRC station.
   - **How it is built:** the same way as Rule 19. Each sensor is rescaled by its own 1st to 99th percentiles, the available sensors are averaged into an index, and the moisture term is (index/index_ref)^a.
   - **Kendall** keeps H, as frozen.
   - **Record the choice per site** as a named rule: the sensors used, their depths and sources, the screens applied, and why.
   - **Cross-site comparison:** thresholds are in rescaled index units, so they compare across sites, but sensor depth and count differ. Report both.
3. **The bridge test.** Rerun US-Wkg on the FLUXNET product with the multi-site code, keeping H, and compare with the frozen Kendall result. The change being isolated is product RECO against site-supplied RECO.
4. **Kendall rules carried over.** Rule 11 and the SWC15 part of Rule 12 apply to US-Wkg in the FLUXNET product too, on the same `TIMESTAMP_END` windows (confirm the FLUXNET HH series is the same sensor, as the SWRC side project found for daily values). The 24-of-48 half-hour rule (Rule 16) applies at every site.

## The plan

### Step 1. Decide where the project lives (PI decision)

- **Recommended:** a new repository, set up from the lab-principles templates, with its own CLAUDE.md. Fsoil's Scientific Rule 7 fixes the site and the period, so a multi-site analysis inside Fsoil cuts against its own rules. The model code is used from a pinned Fsoil commit, not copied.
- **Alternative:** keep it in Fsoil's `side_projects/` for now and move it once the multi-site rules start to differ from US-Wkg's.

### Step 2. Use one retrieval path, the one the annual paper uses

- Use the `fluxnet` R package (`flux_listall`, `flux_download`, `flux_extract`), the 20 Sep 2026 snapshot as the locked manifest, and the same pinned Shuttle version as the FLUXNET repo.
- Adopt the FLUXNET CLAUDE.md conventions for the QC flag systems, default QC thresholds and unit conversions. Reference them by FLUXNET repo commit rather than restating them loosely.
- The project keeps its own download and extraction. Raw zips and extracted files are gitignored, and nothing is written into the FLUXNET repo.
- Extract HH as well as DD for the chosen sites. The FLUXNET pipeline's resolution setting (`FLUXNET_EXTRACT_RESOLUTIONS`) accepts `h` (checked in `R/pipeline_config.R`, 16 Dec 2026).

### Step 3. Half-hourly QA/QC first

- Run the pending QA/QC follow-up, pointed at the HH files for the chosen sites.
- Compute, per day and per variable (RECO/NEE, P, SWC, TS), the fraction of half-hours that are measured as opposed to gap-filled.
- Check whether any measured-only precipitation exists in the HH files below the daily `P_F`.
- Output a per-site-year table, with no choices made, for the PI to set thresholds from.

### Step 4. Fix site choice and data rules in writing before any fitting (PI decisions)

**Suggested core set** (long dryland records with soil drivers): US-Wkg, US-Whs, US-SRG, US-SRM.

**The other sites:**
- **US-CMW:** P-NP comparison only (rain-only split); not the moisture models, because its probe is at 65 cm.
- **US-LS1 and US-LS2:** 2003 to 2007 only; a sensitivity case at most.
- **US-MtB:** exclude. It is a montane conifer forest with poor flux coverage and does not fit the question.
- **Litvak sites:** P-NP only, unless soil data are found in AmeriFlux BASE or obtained from Marcy Litvak.

**Data rules to set as named, dated constants in a config file:**
- the measured-day thresholds (from step 3);
- **the best available soil-moisture record per site,** with its sensors, depths, sources and screens. Look for independent sensors before settling on the tower probe alone; for example, the SWRC Lucky Hills station for US-Whs, if its data are on the SWRC server;
- **US-Wkg SWC5:** decided. Apply Fsoil Rule 11 (minus 8.00 on `TIMESTAMP_END` 2017-03-01 00:00 to 2018-12-31 23:30), and the SWC15 part of Rule 12;
- **US-Wkg:** exclude soil water for 2004 to 2007;
- **US-SRM:** exclude soil water in 2017 and 2018;
- **US-SRG:** exclude the 4 cm soil temperature from 2017 to 2024, or name another temperature driver;
- **US-Whs:** use CUT, and decide whether CUT is used at every site for consistency;
- soil-water screens that catch the US-CMW and US-SRM patterns.

Every excluded record goes into an exclusion log with its reason, and anything that cannot be assessed goes into an unknown log.

### Step 5. Prove the pipeline on US-Wkg before scaling

- Run US-Wkg through the new retrieval and QC path.
- Compare its daily drivers (SWC5, SWC15, ST5, P) with the frozen Fsoil inputs (tag `analysis-freeze-2026-12-16`) over 2013 to 2020. These should agree once Rules 11, 12 and 16 are applied. Report every difference.
- Compare RECO with Fsoil's site-supplied RECO. The two will differ, because of the different partitioning, so report the size of the difference by year and season rather than requiring a match.
- Then the bridge test: rerun the Kendall Reco models with the multi-site code and compare with the frozen metrics (see "What this means for the expansion" above).
- Do not process other sites until this passes and the PI has reviewed it.

### Step 6. Fit the existing models per site, unchanged

Reco only. Apply Fsoil's Scientific Rules site by site:
- GPPmax is the global maximum for each site;
- cross-validation refits inside the loop;
- rainfall-event and moisture classifications are never mixed;
- the moisture term is the Rule 19 form (index/index_ref)^a on each site's best available, rescaled soil-moisture index (H at Kendall);
- the threshold is selected per site and re-selected inside each fold (Rule 2), with the nested CV as the headline;
- there is no upper bound on n.

Convert units in one place. Outputs go to versioned folders with a committed report and a `.meta.json` for every output.

## Working conventions

- Claude Code on the Mac mini is the only machine that edits the repo or runs analyses. Planning and review happen in a Claude chat that reads the repo from GitHub.
- Each prompt states the goal, inputs, outputs and checks, and ends: "Write SESSION_LOG entries at the start, if anything goes wrong, and at the end, committing and pushing each. Save this prompt as logs/prompts/<date>_<name>.md. Commit and push per CLAUDE.md."
- An agent never makes a scientific judgment call (site inclusion, thresholds, corrections, interpretation). It records the question and stops or marks the result UNKNOWN.
- No data files and no credentials are committed.

## Next action

The decisions of 16 December are taken. The respiration agent evaluates this plan, reports any concerns, then runs P1 to P3 and stops for PI review before P4.

## Execution order (added 16 Dec 2026)

The respiration agent runs the work. The FLUXNET chat reviews each checkpoint against the conventions in the appendix below. Run one prompt at a time, each ending at a committed report:

1. **P1, setup and retrieval.** Create the repo or folder (step 1). Download and extract HH and DD for the core sites with the FLUXNET pipeline's own functions (step 2). Report files, years and variables per site.
2. **P2, half-hourly QA table** (step 3), then the 16 December rules applied (measured day at 50% or more measured half-hours, the approved exclusions, and the soil-moisture choice documented per site). No PI stop is needed here.
3. **P3, daily driver tables and the US-Wkg reproduction test** (step 5).
   - *PI checkpoint:* accept the reproduction.
4. **P4, model fits per site** (step 6), using the Fsoil model code at a pinned commit.

## Appendix: FLUXNET conventions to adopt

All of these come from the FLUXNET annual-paper repo (EcosystemEcologyLab/fluxnet-annual-2026). Cite its CLAUDE.md and code by commit rather than copying them loosely. Read that repo; never write to it, and never use or alter its DuckDB.

**Retrieval**
- Use the `fluxnet` R package: `flux_listall`, `flux_download`, `flux_extract` and `flux_discover_files`, then `flux_read`, `flux_varinfo` and `flux_badm`.
- Pin `FLUXNET_SHUTTLE_VERSION` to the same value as the annual-paper repo, and lock the manifest to `fluxnet_shuttle_snapshot_20260920T102211.csv`.
- Set `FLUXNET_EXTRACT_RESOLUTIONS` to include `h`. The valid codes are y, m, w, d and h, and the default `"y m d"` skips HH.
- Call `check_pipeline_config()`, or an equivalent, at the top of every script, and print its warnings.
- Raw and extracted files are gitignored.

**Temporal resolution**
- Read each site at its native resolution, HH or HR (from the manifest's `temporal_resolution`).
- Aggregate explicitly:
  - instantaneous variables (fluxes, TA, SWC, TS) are averaged;
  - precipitation is summed;
  - QC flags carry the minimum.
- Stop with an error if HH and HR are mixed without explicit aggregation.

**QC flags: two systems, never confused**
- `*_QC` on gap-filled fluxes:
  - HH/HR integer: 0 = measured, 1 = good MDS fill, 2 = medium, 3 = poor.
  - DD/WW/MM/YY fraction (0 to 1): the share of records measured *or* good fill. It cannot separate measured from filled, which is why this plan uses HH.
- `*_F_QC` on consolidated meteorology: 0 = measured, 1 = MDS fill, 2 = reanalysis fill. In these v1.3 products the reanalysis is ERA5; the annual-paper CLAUDE.md still says ERA-Interim.
- RECO and GPP have no QC of their own. Gate them on `NEE_*_REF_QC`.
- Thresholds are named constants. The annual paper uses 0.50 at DD to YY and `_QC <= 1` at HH, compared with `qc_passes()`, never `(1 - QC) <= threshold`.

**VUT and CUT**
- The annual paper chooses per site, not per row: `NEE_VUT_REF_QC` where any VUT value exists, and `NEE_CUT_REF_QC` only where VUT is entirely missing.
- Under that rule US-Whs uses CUT and the other sites use VUT. The alternative is CUT at every site. **PI decision.**
- u* filtering is already applied in the distributed data. Do not re-apply it.

**Precipitation**
- `P_F` on days or half-hours with `P_F_QC = 2` (daily QC 0) is ERA5. Report its share per site-year.
- None of the 14 Scott and Litvak sites is on the annual paper's ERA5 precipitation flag list (Shuttle snapshot 20 Sep 2026), but filled precipitation should still be flagged when defining pulses.

**Units**
- Convert in one place, using `fluxnet_convert_units()` in `R/units.R` or a documented equivalent.
- Carbon uses 12 g mol-1 (C, not CO2). HH carbon is umol CO2 m-2 s-1; DD is gC m-2 d-1.
- To compare with Fsoil's daily means in umol m-2 s-1: umol m-2 s-1 = gC m-2 d-1 / (12e-6 x 86400), that is x 0.9645. This should live in one function, with a test.

**Provenance**
- Every output gets a `.meta.json` with `run_datetime_utc`, `pipeline_version` (commit), `input_sources` (snapshot path plus per-site DOIs), `r_session_info` and `notes`.
- Every exclusion goes to an exclusion log with its reason, threshold and script; anything that cannot be assessed goes to a separate unknown log.
- Cite each site's DOI from the snapshot's `product_id` (CC-BY-4.0).

**Known FLUXNET issues relevant here**
- Annual `NEE_*_NIGHT_QC` and `_DAY_QC` take impossible negative values at high-latitude sites. That is reported to the ONEFlux team and is not relevant to these sites, but do not use those flags without a range check.
- In the annual paper's runs the energy-balance-corrected variables (`LE_CORR`, `H_CORR`) had no 25th and 75th percentile columns at coarse resolution. That doesn't matter for respiration.
