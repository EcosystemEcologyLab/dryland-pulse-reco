# R/vendor: Fsoil Reco model code (Rule 13)

Copied by `R/09_vendor_fsoil.R` from Fsoil_aridlands tag `analysis-freeze-2026-12-16` (commit `e7e928457890c190fe351f8a2b468c7d27c99031`), read only through `git show`. Each file has a comment header, then a sentinel line, then the source text byte for byte. No logic was changed. `tests/test_vendor_integrity.R` checks every body against the tag.

Adapter code is kept apart, in `R/fsoil_adapter.R`. It runs a vendored script in its own environment, where:
- `source()` of `00_setup.R` loads the vendored copy;
- `read_csv()` of an `out/derived/` path reads a mapped input file;
- `write_csv()` and `writeLines()` to a path are captured in memory, not written;
- `ggsave()` and `dir.create()` do nothing.

| Vendored file | Source path | Lines | Provides |
|---|---|---|---|
| `fsoil_00_setup.R` | `R/00_setup.R` | whole file | bounded nlsLM fit, 20-start multistart fit, Reco bounds and start ranges, form-(c) moisture term (Xr = max(H, 0.01)/H_ref), Reco formula and prediction, threshold grid and minimum n, metrics (RMSE, MAPE, NSE R2, MBE, least-squares AIC), at-bound flags, parameter rows with SEs |
| `fsoil_02_define_pulses.R` | `R/02_define_pulses.R` | whole file | rainfall-event pulse windows (max_pulse_duration from daily rain sum_R) |
| `fsoil_07_threshold15_RECO.R` | `R/07_threshold15_RECO.R` | whole file | Mean model and moisture-threshold switch on H; cutoff selection by training RMSE; nested leave-one-year-out CV; LOYO CV of the Mean model; metrics and parameters |
| `fsoil_07b_pnp_RECO.R` | `R/07b_pnp_RECO.R` | whole file | rainfall-event P-NP switch; LOYO CV of P-NP and Mean; metrics and parameters |
| `fsoil_19_pulse_share_by_season.R` | `R/19_pulse_share_by_season.R` | whole file | observed pulse share of Reco by year and season, pooled with a year-block bootstrap, timing decomposition |
| `fsoil_116_pulse_fracs_excerpt.R` | `R/116_Fig9_model_pulse_contribution.R` | 27-72 | observed and model-predicted annual pulse share of Reco (compute_fracs, obs_fracs); excerpt only, the figure code is not vendored |
