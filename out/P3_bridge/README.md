# P3 report: rule updates and the step 1 provenance gate — STOPPED (2026-12-17 UTC)

Prompt: `logs/prompts/2026-12-16_P3-bridge.md`. Results only. No daily or half-hourly values are
in `out/`.

## Status

**P3 stopped at step 1**, as the prompt requires. The prompt says: "First confirm the tag's
commit, and that Fsoil's out/derived/ files were produced at that commit (their .meta.json); if
not, log it and STOP after writing the report."

| Prompt step | Status |
|---|---|
| 0. Rule updates; rebuild of the drivers and P2 tables affected by Rule 3 | **Done** |
| 1. Vendored model code (Rule 13) | **Gate failed; not started** |
| 2. Bridge step 1 test | Not run |
| 3. Daily driver checks, US-Wkg 2013–2020 | Not run |
| 4. Bridge steps 2a, 2b, 3 | Not run |
| 5. Report | This file |

## 1. Step 0: rule updates (done)

- **CLAUDE.md** was committed alone (`c080216`):
  - **Rule 3 amended:** the 50% measured-day rule is suspended for RECO, GPP and rain.
  - **Rule 10 amended:** the bridge steps are 1, 2a, 2b and 3; step 4 is removed.
  - **New Rule 16:** the US-SRG core analysis runs 2008-01-01 to 2016-12-31.
  - **New Rule 17:** the US-Whs analysis ends 2019-12-31.
- **Rebuild for Rule 3:** code `0c702d4`; `R/03_hh_qa.R` and `R/07_drivers.R` rerun at that
  commit; outputs `a81aa72`.
  - **No daily value changed.** The flux means and rain sums were already taken over all
    half-hours. The soil rule (at least 24 QC = 0 half-hours) is unchanged.
  - **Renamed flags:** the RECO, GPP and rain flags are now `<v>_qc50` and `P_F_qc50`, in the QA
    tables and the driver files. They are informational only (for a later sensitivity test) and
    are applied nowhere.
  - **Summary table:** `measured_days_by_site_year.csv` has a new `rule3_status` column.
  - **Report:** `out/P2_qaqc/README.md` has a note on the amendment at the top.
  - **Unknown log:** the R/07 rerun rewrote its 15 rows in the same content. Only their order
    changed.
- **Rules 16 and 17** set analysis periods. The driver files keep the full record, and the
  periods are applied when models are fitted (P4). This is the conservative choice: no data are
  dropped before fitting.

## 2. Step 1 gate: Fsoil `out/derived/` provenance (failed)

Script `R/08_fsoil_provenance.R`, run at `ba4f554`. It reads Fsoil only through `git rev-parse`,
`ls-tree`, `show` and `diff` (no checkout; R1).
- `fsoil_provenance_check.csv`: one row per `out/derived` file.
- `fsoil_reco_code_diff.csv`: whether each Reco-chain script changed between its producing
  commit and the tag.

**Tag:** `analysis-freeze-2026-12-16` is an annotated tag on commit
`e7e928457890c190fe351f8a2b468c7d27c99031`. That commit is "Docs: SESSION_LOG end entry for the
2026-12-16 cleanup and freeze", and it is also Fsoil's current HEAD.

**Producing commits named in the `.meta.json` files at the tag:**

| Files | Script | Meta commit | Run time (local) | Produced at tag commit? |
|---|---|---|---|---|
| `metrics_RECO_15`, `params_RECO_15`, `reco_threshold_cv_folds`, `reco_threshold_grid`, `reco_threshold_selected` | R/07 | `96834a4` | 2026-12-15 20:52 | **no** |
| `metrics_RECO_PNP`, `params_RECO_PNP`, `reco_pnp_cv_folds` | R/07b | `96834a4` | 2026-12-15 20:52 | **no** |
| `reco_moisture_index_scaling`, `tower_daily_min_halfhours_lost` | R/01 | `96834a4` | 2026-12-15 20:51 | **no** |
| 3 chamber count tables | R/08 (Fsoil) | `96834a4` | 2026-12-15 20:52 | **no** |
| `pulse_share_by_season`, `_pooled`, `_summary.md`, `pulse_share_timing_decomposition` | R/19 | `70688e6` (retroactive meta) | 2026-12-14 14:50 | **no** |
| `years_sum1_DM.csv` (the daily input step 1 must read) | R/01–02 | — | file mtime 2026-12-15 20:51:58 | **not in git at the tag**: gitignored in Fsoil, no `.meta.json`; only on disk (1,067,839 bytes, sha256 `7d47365a…53d6`) |

**Evidence that the files are nonetheless the tag's outputs.** This evidence was not acted on;
the PI decides.

- **Fsoil reproduction check:** `review/reproduction_check_2026-12-16.csv` (at the tag) reran
  `run_all.R` and R/19 in a clean worktree at `847ead4`. It found **70 of 70** outputs
  byte-identical to the production files, including `years_sum1_DM.csv`, every 07 and 07b
  metric, parameter and fold table, and the R/19 pulse-share tables. (The R/19 summary `.md` was
  not in that check.)
- **Code since `847ead4`:** from `847ead4` to the tag, only `R/31` (a diagnostic plot title)
  changed under `R/`.
- **Code since `96834a4`:** from `96834a4` to the tag, the Reco-chain scripts (`R/00`, `01`, `02`,
  `07`, `07b`, `19`) are unchanged, and `run_all.R` differs in 11 comment lines only.
- **Code since `70688e6`:** after `70688e6` (the R/19 meta), `R/00`, `01`, `07` and `07b`
  changed substantially. The R/19 tables were still reproduced identically at `847ead4`.
- **On-disk `years_sum1_DM.csv`:** its mtime (2026-12-15 20:51:58) precedes the reproduction
  snapshot (`56a7f88`, 2026-12-16 08:00). The rerun used a separate worktree, so the file on disk
  is the one the check found identical.

**Logged:** `logs/unknown_log.csv` (script `R/08_fsoil_provenance.R`). The question is whether to
accept these files as the frozen outputs of the tag, including the on-disk `years_sum1_DM.csv`
identified by its sha256, and rerun P3 steps 1–4.

## 3. Checks

| Check | Result |
|---|---|
| Step 1 reproduces the frozen numbers | **Not run** (gate failed before vendoring) |
| `git ls-files data/` lists only README files | **PASS** (`data/external/README.md` only) |
| Fsoil_aridlands and fluxnet-annual-2026: `git status --porcelain` and HEAD unchanged from session start | **PASS** (`e7e9284`, 3 untracked; `b989555`, 90 untracked) |
| No DuckDB path in any config or script | **PASS** (only the guard and comments in `config/pipeline_config.R`) |
| Every output in `out/` has a `.meta.json` | **PASS** (`.gitkeep` placeholders excepted) |

## 4. Files in this folder

| File | Content | Script |
|---|---|---|
| `README.md` | this report | written by Claude from the files below |
| `fsoil_provenance_check.csv` | per `out/derived` file: tracked at tag, meta commit, produced at tag commit, reproduction-check result, sha256 for untracked files | R/08 |
| `fsoil_reco_code_diff.csv` | Reco-chain scripts changed between each producing commit and the tag; comment-only flag | R/08 |
| `session_info_08.txt` | `sessionInfo()` | R/08 |
