## VENDORED CODE. Do not edit; adapter code is in R/fsoil_adapter.R.
## Source repository: EcosystemEcologyLab/Fsoil_aridlands
## Tag:    analysis-freeze-2026-12-16
## Commit: e7e928457890c190fe351f8a2b468c7d27c99031
## Source path: R/116_Fig9_model_pulse_contribution.R
## Source git blob: 47a221dbbf793ca5ddcd16654204c69d9e12e7a5
## Lines: 27-72 (excerpt)
## Provides: observed and model-predicted annual pulse share of Reco (compute_fracs, obs_fracs); excerpt only, the figure code is not vendored
## Vendored by R/09_vendor_fsoil.R on 2026-12-17 02:22 UTC (Rule 13). The body below is byte-identical to the source; tests/test_vendor_integrity.R checks it.
## ---- END VENDOR HEADER: everything below this line is verbatim from the source ----
# --- Load predictions ---
pred15 <- read_csv(f_pred15, show_col_types = FALSE) %>%
  mutate(date = as.Date(date), year = as.integer(format(date, "%Y")))

predPNP <- read_csv(f_predPNP, show_col_types = FALSE) %>%
  mutate(date = as.Date(date), year = as.integer(format(date, "%Y")))

# --- Load observed RECO (grey reference circles — same computation as Fig 2c) ---
obs <- read_csv(f_obs, show_col_types = FALSE) %>%
  mutate(
    date      = as.Date(date),
    year      = as.integer(format(date, "%Y")),
    PulseFlag = as.integer(max_pulse_duration > 0),
    RECO_gC   = meanRECO * 86400 * 12e-6      # µmol m-2 s-1 -> g C m-2 d-1
  )

# --- Annual pulse fractions -------------------------------------------------
# All three model panels use the rainfall-event classification (PulseFlag == 1)
# for both axes, so comparisons between panels are on the same footing and
# consistent with the observed reference circles.

compute_fracs <- function(df, pred_col) {
  df %>%
    filter(year != 2012, !is.na(.data[[pred_col]])) %>%
    group_by(year) %>%
    summarise(
      pulse_day_pct  = 100 * mean(PulseFlag == 1L, na.rm = TRUE),
      pulse_reco_pct = 100 * sum(.data[[pred_col]][PulseFlag == 1L], na.rm = TRUE) /
                             sum(.data[[pred_col]],                  na.rm = TRUE),
      .groups = "drop"
    )
}

obs_fracs  <- obs %>%
  filter(year != 2012, !is.na(RECO_gC)) %>%
  group_by(year) %>%
  summarise(
    pulse_day_pct  = 100 * mean(PulseFlag == 1L, na.rm = TRUE),
    pulse_reco_pct = 100 * sum(RECO_gC[PulseFlag == 1L], na.rm = TRUE) /
                          sum(RECO_gC,                   na.rm = TRUE),
    .groups = "drop"
  )

mean_fracs <- compute_fracs(pred15,  "MeanM_15")
pnp_fracs  <- compute_fracs(predPNP, "Reco_PNP")
thr_fracs  <- compute_fracs(pred15,  "Reco_Combined")
