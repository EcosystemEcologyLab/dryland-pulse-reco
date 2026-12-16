# CLAUDE.md, project rules for dryland-pulse-reco

## Session record and push (mandatory)

**Working branch: `main`.** Do not create other long-lived branches, merge, or change the
GitHub default branch without explicit PI instruction.

Every session that changes code, documentation, figures or outputs must leave a record
on GitHub. The PI reviews from GitHub, not the terminal.

1. **SESSION_LOG.md entries** (repo root, newest first, each under a dated heading):
   - (a) **Start:** goal, branch, HEAD commit, and the open items from `next_steps.md`.
   - (b) **Whenever something fails or the plan changes:** what happened and what changes.
   - (c) **End:** what changed and why, the commits made, scripts run, outputs regenerated,
     checks run with their results, parameters at a bound, and decisions left for the PI.
   - Commit and push after each entry.
2. **Push after every group of commits.** Never end a session with unpushed commits. If a
   push fails, record the failure in SESSION_LOG.md and stop.
3. **Save each prompt verbatim** as `logs/prompts/YYYY-MM-DD_<short-name>.md` and commit it.
4. **Commit what a reviewer needs.** `out/` and `review/` are gitignored, so force-add
   (`git add -f`) the report, tables and figures a reviewer needs. Put a `.meta.json` beside
   each one with: run time, commit hash of the code that produced it, script, inputs, notes.
5. **Read-only sessions** (no file changes) need no log entry.
6. **Never print what you will commit to the terminal in place of committing it.**

> Copied from `Fsoil_aridlands` CLAUDE.md (branch `bug-fixes`, commit `e7e9284`), with the
> working branch set to `main`. **Note for this repo:** `out/` is *not* gitignored here (P1
> prompt); it is tracked and holds metadata, reports and summary tables only (Rule D2), so no
> `git add -f` is needed for it. There is no `review/` folder yet. SESSION_LOG headings use
> `## YYYY-MM-DD HH:MM UTC — title` (lab template).

## Lab principles source

This project inherits, and does not override, the lab principles at the versions recorded
here (copied into the repo root on 2026-12-16):

- `SCIENCE_PRINCIPLES.md`, version 2.0, from `EcosystemEcologyLab/lab-principles` at commit
  `e5d50956c1fa40d3681e4f518066544404a1a642`
- `SCIENCE_PRINCIPLES_PIPELINES.md`, version 1.0, same commit

Templates used (same commit): `templates/CLAUDE_template.md`, `templates/gitignore`,
`templates/SESSION_LOG_template.md`, README step list.

### Template conflicts (the P1 prompt wins; noted 2026-12-16)

| Template / principle says | This repo does (per P1 prompt) |
|---|---|
| CRAN packages only; no GitHub-only packages; R only, no Python | `fluxnet` is a GitHub package (EcosystemEcologyLab/fluxnet-package) and calls the Python `fluxnet-shuttle` through reticulate. Both are required for retrieval. |
| Outputs in `outputs/` (gitignored); `session_info.txt` in `outputs/` | Outputs in `out/<phase>/` (tracked), `session_info_*.txt` beside them. |
| Exclusion and unknown logs in `outputs/` (gitignored), unknown log columns `record_id, reason, logged_by` | `logs/exclusion_log.csv` and `logs/unknown_log.csv`, tracked. Unknown log columns `date, site, item, question, script` (prompt); exclusion log keeps the principle's columns. |
| SESSION_LOG records outputs, not prompts | Prompts are saved verbatim in `logs/prompts/` (prompt and the copied session-record section). |
| `.gitignore` ignores `outputs/`, `figures/` | Ignores `data/raw/`, `data/extracted/`, `data/processed/`, `data/external/*` except its README; `out/` tracked. |

## Project context and stakes

The project extends the Kendall (US-Wkg) pulse-respiration analysis of `Fsoil_aridlands`
(frozen at tag `analysis-freeze-2026-12-16`) to the full FLUXNET records of a set of
south-western US dryland sites: does separating rain-pulse from non-pulse periods improve
models of ecosystem respiration (Reco)? Outputs feed a manuscript. The costly error is a
spurious or inflated pulse effect created by data handling (moisture steps, gap-filled
drivers, mismatched classification), so the conservative default is to flag and log rather
than correct or include.

- PI: David J.P. Moore (University of Arizona)
- Repository: https://github.com/EcosystemEcologyLab/dryland-pulse-reco
- Plan: `docs/plan.md` (**missing at P1**: `~/Research/R/dryland-pulse-reco-plan.md` did not
  exist on 2026-12-16; logged in `logs/unknown_log.csv`). Its section "PI decisions,
  16 December 2026" overrides anything later in it.

### Sites

| Group | Sites | Use |
|---|---|---|
| Core | US-Wkg, US-Whs, US-SRG, US-SRM | Primary analysis |
| Secondary | US-CMW, US-Mpj, US-Seg, US-Ses, US-Vcm, US-Vcp, US-Wjs | Rule 14 |
| Sensitivity | US-LS1, US-LS2 | Rule 14 |

US-MtB is out.

## Scientific Rules — never violate (dated 2026-12-16)

Any code change that would break one of these rules must be rejected or confirmed by the PI
first. Judgement calls go to `logs/unknown_log.csv`, never into code.

**1–9. PI decisions in `docs/plan.md` ("PI decisions, 16 December 2026").** *Reserved:* the
plan file was missing at P1, so these nine rules are not yet written here. They must be
copied in, numbered 1–9, before any P2 work. Until then, no step may rely on them.

10. **Kendall bridge test, stepwise.** One change per step, with H kept at its frozen
    2013–2020 scaling: (1) frozen Fsoil inputs with the vendored code, which must reproduce
    the frozen metrics exactly; (2) FLUXNET RECO swapped in; (3) P_F rain added; (4) the 50%
    measured-day rule added.
11. **No soil-moisture regime splits** at any site, except the Kendall rain gauge 82 break at
    2017-02-28. Suspected steps go to the unknown log, uncorrected.
12. **Kendall's full-record run ends in 2024** (the met-station series ends then).
13. **Model code is vendored** from Fsoil tag `analysis-freeze-2026-12-16`, each file with a
    header naming the tag and source path, plus a test reproducing the frozen Kendall Reco
    metrics. (Not in P1.)
14. **Secondary and sensitivity sites.** Secondary sites (US-CMW and the six Litvak sites:
    US-Mpj, US-Seg, US-Ses, US-Vcm, US-Vcp, US-Wjs): Mean and P-NP only, air temperature as
    the temperature driver, no moisture term, reported apart from the core sites. US-LS1 and
    US-LS2: primary analysis, reported only as sensitivity.
15. **Measured soil moisture is compared on HH QC = 0 half-hours only.**

## Read-only rules

- **R1.** Never write to `~/Research/R/Fsoil_aridlands` or `~/Research/R/fluxnet-annual-2026`
  (no edits, commits, checkouts, installs, `git pull`, or files created in them). Reading is
  allowed. Record their `git status --porcelain` and HEAD at the start of any session that
  reads them, and confirm both unchanged at the end.
- **R2.** Never open, use or alter the FLUXNET DuckDB (or any DuckDB). No config or script may
  hold a path to one.

## Data rules

- **D1.** No raw or extracted data and no credentials are committed. This includes the
  Kendall met-station 5 cm series (SWRC data supplied by Russ Scott), kept locally in
  `data/external/met_station/` (see `data/external/README.md`). `git ls-files data/` must list
  only README files.
- **D2.** `out/` holds metadata, reports and summary tables only. Never write daily or
  half-hourly values to `out/` in P1.
- **D3.** Credentials come from the environment only (`AMERIFLUX_USER_NAME`,
  `AMERIFLUX_USER_EMAIL`, `AMERIFLUX_INTENDED_USE`, as in fluxnet-annual-2026; on this machine
  they are set in `~/.Renviron`). Never print, write or log their values.

## Language, packages, and environment

- R 4.6.0 with renv (`renv.lock`). Packages: `fluxnet` 0.3.2.9000 from
  `EcosystemEcologyLab/fluxnet-package@d824d13f1f9ec4b637f795eb4f403f6edd4c96e6` (the version
  in fluxnet-annual-2026's macOS renv lockfile), its dependencies, and `jsonlite`. Do not add a
  package without recording why.
- Python: `fluxnet-shuttle` from git tag `0.3.7` in this repo's own virtualenv
  `.venv-fluxnet-shuttle/` (gitignored; build with `Rscript R/00_install_shuttle.R`).
  `config/pipeline_config.R` sets `RETICULATE_PYTHON` to it, overriding any shared
  virtualenv set in `~/.Renviron`. Never use or change other projects' virtualenvs.
- Native pipe (`|>`), snake_case, no `library()` inside functions.

## Paths and execution

- Run every script from the project root (`Rscript R/0X_name.R`). Settings live in
  `config/pipeline_config.R`; every script sources it and calls `check_pipeline_config()`.
- All paths are inside this repo: downloads `data/raw/`, extraction `data/extracted/`,
  listing cache `data/raw/listall_cache/`. `FLUXNET_DATA_ROOT` is ignored.
- Site list and download links: `config/site_manifest.csv`, the 13 site rows of
  fluxnet-annual-2026 `data/snapshots/fluxnet_shuttle_snapshot_20260920T102211.csv` (commit
  `b9895555f20f69febe0ee30f7c7430bd39b4ce01`), with `site_group`, `source_path` and
  `source_commit` columns added.

## Folders

| Folder | Content | Tracked |
|---|---|---|
| `R/` | numbered scripts (`00_`, `01_`, …) and helpers | yes |
| `config/` | `pipeline_config.R`, `site_manifest.csv` | yes |
| `data/raw/`, `data/extracted/`, `data/external/*` | data | **no** (README only) |
| `out/P1_retrieval/`, `out/P2_qaqc/`, `out/P3_bridge/` | reports, summary tables, `.meta.json` | yes |
| `logs/` | `exclusion_log.csv`, `unknown_log.csv`, `prompts/` | yes |
| `docs/` | `plan.md` | yes |
| `tests/` | tests (bridge test, from P3) | yes |

## Output metadata and reproducibility

Every file in `out/` has a companion `<name>.meta.json` with `run_datetime_utc`,
`pipeline_version` (this repo's commit at run time), `input_sources` (snapshot path and site
DOIs), `r_session_info` (path to the saved `sessionInfo()`), and `notes` (written by
`R/helpers_meta.R`).

## Data use and citation

FLUXNET data are used under the FLUXNET data policy (https://fluxnet.org/data/data-policy/).
Cite each site's product by the DOI in `config/site_manifest.csv` (`product_citation`). The
Kendall met-station series is not to be redistributed without permission from Russ Scott.

## Known pending items

- `docs/plan.md` and Scientific Rules 1–9 (plan file missing at P1).
