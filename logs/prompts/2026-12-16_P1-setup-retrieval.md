P1: set up the dryland-pulse-reco repository and retrieve FLUXNET data
(PI: David Moore, 16 Dec 2026).

UNATTENDED RUN. Do not ask questions mid-run. Where a choice is not settled below,
take the most conservative option, record it in the SESSION_LOG and the report, and
continue. Scientific judgement calls go to logs/unknown_log.csv (columns: date,
site, item, question, script), never into code. Stop only where this prompt says
STOP.

GOAL
Create the project repository, record its rules, and download and extract half-hourly
(HH) and daily (DD) FLUXNET data for the chosen sites. No analysis and no model code
in this step.

0. Before anything else
- Record `git status --porcelain` and HEAD for ~/Research/R/Fsoil_aridlands and
  ~/Research/R/fluxnet-annual-2026. Both are read-only for this project.
- Clone github.com/EcosystemEcologyLab/dryland-pulse-reco (empty, public) to
  ~/Research/R/dryland-pulse-reco, branch main. If the clone fails, write the error to
  ~/Research/R/dryland-pulse-reco-P1-failure.txt and STOP.
- Write the SESSION_LOG start entry, commit and push.

1. Repository
- Read github.com/EcosystemEcologyLab/lab-principles and use its templates (CLAUDE.md,
  README, .gitignore, folder conventions); record its commit hash in CLAUDE.md. Where
  a template conflicts with this prompt, this prompt wins; note the conflict.
- Move ~/Research/R/dryland-pulse-reco-plan.md to docs/plan.md. Its section "PI
  decisions, 16 December 2026" overrides anything later in it. If the file is
  missing, log it in the unknown log, note it in the report, and continue.
- Write CLAUDE.md with:
  (a) the "Session record and push (mandatory)" section copied from Fsoil_aridlands
      CLAUDE.md (branch bug-fixes), with the working branch set to main;
  (b) Scientific Rules, numbered and dated 2026-12-16: the nine PI decisions in
      docs/plan.md, plus these:
      - The Kendall bridge test is stepwise, one change per step, with H kept at its
        frozen 2013-2020 scaling: (1) frozen Fsoil inputs with the vendored code,
        must reproduce the frozen metrics exactly; (2) FLUXNET RECO swapped in;
        (3) P_F rain added; (4) the 50% measured-day rule added.
      - No soil-moisture regime splits at any site except the Kendall rain gauge 82
        break at 2017-02-28. Suspected steps go to the unknown log, uncorrected.
      - Kendall's full-record run ends in 2024 (the met-station series ends then).
      - Model code is vendored from Fsoil tag analysis-freeze-2026-12-16, each file
        with a header naming the tag and source path, plus a test reproducing the
        frozen Kendall Reco metrics. (Not in P1.)
      - Secondary sites (US-CMW and the six Litvak sites): Mean and P-NP only, air
        temperature as the temperature driver, no moisture term, reported apart from
        the core sites. US-LS1 and US-LS2: primary analysis, reported only as
        sensitivity.
      - Measured soil moisture is compared on HH QC = 0 half-hours only.
  (c) Read-only rules: never write to Fsoil_aridlands or fluxnet-annual-2026; never
      open, use or alter the FLUXNET DuckDB.
  (d) Data rules: no raw or extracted data and no credentials are committed. This
      includes the Kendall met-station 5 cm series (SWRC data supplied by Russ
      Scott), kept locally in data/external/. out/ holds metadata, reports and
      summary tables only; never write daily or HH values to out/ in P1.
- .gitignore: data/raw/, data/extracted/, and data/external/* except
  data/external/README.md, plus R and OS clutter.
- Copy ~/Research/R/Fsoil_aridlands/data/external/met_station/metsoilmoistureWkg.xlsx
  to data/external/met_station/ and Fsoil's data/external/README.md to
  data/external/. If the file is missing, log it and continue.
- Folders: R/ (numbered scripts), config/, data/, out/P1_retrieval/, out/P2_qaqc/,
  out/P3_bridge/, logs/ (exclusion_log.csv and unknown_log.csv with headers,
  prompts/), docs/, tests/.

2. Software
- Use renv in this repo. Install the fluxnet R package at the version recorded in
  fluxnet-annual-2026's renv.lock (or its DESCRIPTION/install notes), and only the
  other packages R/01 needs. Installing packages into this repo's renv is allowed;
  do not touch the other repos' libraries. Record versions in the report.

3. Retrieval (conventions from fluxnet-annual-2026, cited by its commit hash)
- Read R/pipeline_config.R in fluxnet-annual-2026 and pin FLUXNET_SHUTTLE_VERSION to
  its value. Copy the rows for the sites below from its
  data/snapshots/fluxnet_shuttle_snapshot_20260920T102211.csv into
  config/site_manifest.csv, with the source path and commit.
- Write config/pipeline_config.R for this repo: shuttle version, manifest path,
  FLUXNET_EXTRACT_RESOLUTIONS = "h d", and download and extract paths set explicitly
  to this repo's data/raw/ and data/extracted/. No setting may point into
  fluxnet-annual-2026 or its DuckDB.
- Credentials: if the download needs them, read them from the environment variables
  the annual repo uses; never write them to any file or log. If they are missing,
  log it, write the report with what is available, and STOP after the report.
- Script R/01_retrieve.R: call check_pipeline_config() (or an equivalent check) at
  the top and print its warnings; then flux_listall, flux_download, flux_extract and
  flux_discover_files for these sites:
  core: US-Wkg, US-Whs, US-SRG, US-SRM;
  secondary: US-CMW, US-Mpj, US-Seg, US-Ses, US-Vcm, US-Vcp, US-Wjs;
  sensitivity: US-LS1, US-LS2. (US-MtB is out.)
  Retry a failed site once; if it fails again, log it and continue with the rest.
- Record each site's native resolution (HH or HR) from the manifest.

4. Report: out/P1_retrieval/README.md, with per-site CSVs, each output with a
   .meta.json (run_datetime_utc, pipeline_version = this repo's commit,
   input_sources with snapshot path and site DOIs, r_session_info, notes). Per site:
   product and version, DOI, native resolution, years present at HH and DD, file
   sizes, and which variables exist at HH: NEE/RECO/GPP (NT and DT, VUT and CUT)
   with their QC, P_F, P_F_QC, P_ERA, TA_F, TS_F_MDS_* and SWC_F_MDS_* with QC and
   depths (from BIF/BIFVARINFO), and any raw SWC_*/TS_* columns. Note anything
   missing or unexpected.

CHECKS (report each result)
- git ls-files data/ lists only README files.
- Fsoil_aridlands and fluxnet-annual-2026: git status --porcelain and HEAD are
  unchanged from step 0.
- No DuckDB file was opened (no path to one in any config or script).
- Every output in out/ has a .meta.json.

STOP after P1. Do not start P2.

Write SESSION_LOG entries at the start, if anything goes wrong, and at the end,
committing and pushing each. Save this prompt as
logs/prompts/2026-12-16_P1-setup-retrieval.md. Log, commit and push per CLAUDE.md.
