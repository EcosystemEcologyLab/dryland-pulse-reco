P2: half-hourly QA/QC, data rules and per-site drivers (PI: David Moore, 16 Dec 2026).

UNATTENDED RUN. Do not ask questions mid-run. Where a choice is not settled below,
take the most conservative option, record it in the SESSION_LOG and the report, and
continue. Scientific judgement calls go to logs/unknown_log.csv, never into code.
Follow CLAUDE.md (Rules 1-15, R1-R2, D1-D3). No model fitting in this step.

GOAL
From the half-hourly FLUXNET files, measure data quality per site, apply the
16 December rules, and build one daily driver file per site for P3 and P4.

INPUTS
data/extracted/ (FLUXMET_HH and BIFVARINFO_HH for all 13 sites); config/;
for US-Wkg also Fsoil_aridlands (read-only, R1): its raw half-hourly AmeriFlux files
under data/ and out/derived/reco_moisture_index_scaling.csv; Russ Scott's met-station
file in data/external/met_station/.

1. Half-hourly QA table (no choices made)
Script R/03_hh_qa.R. For every site, day and variable, count half-hours present and
by QC class:
- NEE_VUT_REF_QC and NEE_CUT_REF_QC (0 measured, 1 good fill, 2 medium, 3 poor);
  RECO and GPP take the QC of NEE for the same u* method;
- P_F_QC (0 measured, 1 MDS fill, 2 ERA5), plus daily P_F, P_ERA, and P_F summed
  over measured half-hours only;
- TA_F_QC; every TS_F_MDS_n_QC and SWC_F_MDS_n_QC (0 measured).
Aggregate explicitly: fluxes, TA, TS, SWC averaged; P summed. Write the daily table
to data/processed/qa_daily_<SITE>.csv (gitignored). Commit only site-year summaries
to out/P2_qaqc/: fraction of days meeting the 50% measured rule per variable, and
the share of annual P_F from ERA5 and from MDS fill.

2. Rules applied
- Rule 3, measured day: a variable is measured on a day when at least 50% of its
  half-hours have QC = 0; soil moisture and soil temperature also need at least 24 of
  48 half-hours present. Flag per variable per day.
- Rule 6 exclusions: US-Wkg soil moisture 2004-2007; US-SRM soil moisture 2017-2018;
  US-SRG 4 cm soil temperature 2017-2024. Kendall's full record ends 2024 (Rule 12).
  Write every excluded site-variable-period to logs/exclusion_log.csv with reason,
  threshold and script.
- US-Wkg corrections (Rule 6, Fsoil Rules 11 and 12): first test that FLUXNET
  SWC_F_MDS_1 and SWC_F_MDS_2 on QC = 0 half-hours are the same sensors as Fsoil's
  raw SWC_1_1_1 and SWC_1_2_1, matched on TIMESTAMP_END, 2013-2020. Report the
  match rate outside and inside the Rule 11/12 windows. Apply the corrections
  (SWC5 -8.00 on TIMESTAMP_END 2017-03-01 00:00 to 2018-12-31 23:30; SWC15 masked
  2018-08-06 21:30 to 2018-12-31 23:30 and -2.00 through 2019) only if the series
  match to within 0.05 points on at least 99% of measured half-hours outside the
  windows and show the +8.00 inside. Otherwise do not apply them; log it as UNKNOWN.

3. Soil moisture per site (Rule 5, chosen by you; Rules 11 and 15)
Core and sensitivity sites only (secondary sites have no moisture term, Rule 14).
- Default: the shallowest tower probe (5 cm where present), measured half-hours
  only, daily means under Rule 3.
- Independent sensors: check the USDA-ARS SWRC Data Access Project
  (tucson.ars.ag.gov/dap or metDAP, as in Fsoil side_projects/swrc_soil_moisture/)
  for a soil-moisture station near US-Whs (Lucky Hills). If one exists with a
  shallow probe overlapping the tower record, download it to data/external/
  (gitignored), compare it with the tower probe (as in that side project), and
  include it in the index if it passes the screens below. Spend at most 30 minutes;
  if not reachable, log it and continue with the tower probe.
- Screens for every candidate sensor, report only: runs of identical values
  (5 days or more), steps in the dry-season floor of 3 points or more between years,
  values outside 0-60%, whole-percent resolution. Suspected steps go to the unknown
  log, uncorrected (Rule 11). Records already excluded under Rule 6 stay excluded.
- Index: each sensor rescaled to its own 1st-99th percentiles over its usable record,
  sensors averaged. At US-Wkg the index is H: tower SWC5 (corrected if step 2
  allowed) scaled separately before and from 2017-02-28, plus the met-station 5 cm
  series; build both the full-record H (2008-2024) and, for P3, H with the frozen
  Fsoil 2013-2020 scaling read from reco_moisture_index_scaling.csv.
- Write a table, out/P2_qaqc/soil_moisture_choice.csv: site, sensors, depths,
  sources, period used, screens and their results, percentiles, reason.

4. Temperature driver per site
- Core and sensitivity sites: the shallowest soil temperature (TS_F_MDS_1), measured
  days only. US-SRG 2017-2024: excluded (Rule 6). Do not substitute another depth;
  report the availability of the next depth (8 cm) and log the substitution question
  as UNKNOWN.
- Secondary sites: TA_F (Rule 14).
- Table: out/P2_qaqc/temperature_driver_choice.csv.

5. Daily driver files
For each site, write data/processed/drivers_<SITE>.csv (gitignored): date; RECO and
GPP (NT and DT; VUT and CUT) converted to umol m-2 s-1 in one documented function
with a unit test in tests/; their measured-day flags; P_F, P_ERA, measured-only P;
the temperature driver and soil moisture index with flags. Also record which u*
method Analysis A uses per site (VUT, or CUT at US-Whs) and Analysis B (CUT).

6. Report: out/P2_qaqc/README.md (results only; no recommendations). Per site:
measured-day coverage by variable and year; ERA5 share of rain by year; exclusions;
the US-Wkg sensor-identity test and whether the corrections were applied; the soil
moisture and temperature choice tables; the unknown-log entries raised. Every output
has a .meta.json.

CHECKS (report each)
- git ls-files data/ lists only README files; no daily or half-hourly values in out/.
- Fsoil_aridlands and fluxnet-annual-2026: git status --porcelain and HEAD unchanged.
- No DuckDB path in any config or script.
- The unit-conversion test passes.
- Every output in out/ has a .meta.json.

STOP after P2. Do not start P3.

Write SESSION_LOG entries at the start, if anything goes wrong, and at the end,
committing and pushing each. Save this prompt as
logs/prompts/2026-12-16_P2-qaqc-drivers.md. Log, commit and push per CLAUDE.md.
