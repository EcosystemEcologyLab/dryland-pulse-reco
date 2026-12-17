## VENDORED CODE. Do not edit; adapter code is in R/fsoil_adapter.R.
## Source repository: EcosystemEcologyLab/Fsoil_aridlands
## Tag:    analysis-freeze-2026-12-16
## Commit: e7e928457890c190fe351f8a2b468c7d27c99031
## Source path: R/07b_pnp_RECO.R
## Source git blob: f5e427e22bd1d6d2721512bba2c4a64065339b62
## Lines: whole file
## Provides: rainfall-event P-NP switch; LOYO CV of P-NP and Mean; metrics and parameters
## Vendored by R/09_vendor_fsoil.R on 2026-12-17 02:22 UTC (Rule 13). The body below is byte-identical to the source; tests/test_vendor_integrity.R checks it.
## ---- END VENDOR HEADER: everything below this line is verbatim from the source ----
# 07b_pnp_RECO.R --------------------------------------------------------------
# Rainfall-event P-NP switch model for ecosystem respiration (RECO).
#
# Fits three models and generates a combined switch prediction:
#   NonPulse (NP)  — trained on rainfall-event non-pulse days
#   Pulse    (P)   — trained on rainfall-event pulse days
#   All            — lumped baseline (all days)
#   PNP_Combined   — switch prediction: P params on pulse days, NP elsewhere
#
# Ported from legacy/Eddy model_2.R with the following corrections:
#   Bug 1 fix  — legacy used per-subset GPPmax in fitting (GPPmax_NP, GPPmax_P)
#                but global GPPmax in prediction. This script uses one global
#                GPPmax = max(years_sum1$meanGPP) throughout: in fitting AND
#                prediction.
#   Formula fix — legacy wrote (GPP/GPPmax + n)/1 + n, which R parses as
#                 (GPP/GPPmax + n) + n due to operator precedence. This script
#                 uses the correct form: (GPP/GPPmax + n)/(1 + n).
#
# Classification scheme: RAINFALL-EVENT only (Scientific Rule 1).
#   Non-pulse:  max_pulse_duration == 0
#   Pulse:      max_pulse_duration >  0
#   Switch:     max_pulse_duration >  0  ->  Pulse params
#               max_pulse_duration == 0  ->  NonPulse params
#   Never substitute the SWC threshold for this model.
#
# Inputs:
#   out/derived/years_sum1_DM.csv   (from 01_read_eddy.R + 02_define_pulses.R)
#
# Outputs:
#   out/derived/metrics_RECO_PNP.csv
#   review/figures/Fig6c_RecoModels_PNP_TimeSeries.png
#   review/figures/Fig6d_RecoModels_PNP_Cumulative.png
#
# WARNING: out/derived/years_sum1_DM.csv must be regenerated from raw eddy data
# by running 01_read_eddy.R then 02_define_pulses.R before using any results in
# the manuscript. A full pipeline run (source("R/run_all.R")) is required.
# -----------------------------------------------------------------------------

setup_path <- if (file.exists("R/00_setup.R")) "R/00_setup.R" else "00_setup.R"
source(setup_path)

# --- 1. Read and prepare data ------------------------------------------------

# Moisture: two-probe index H (D1, PI decision 2026-12-15; Rule 19), as
# Xr = max(H, 0.01)/H_ref in the model (00_setup.R).
H_REF <- read_csv("out/derived/reco_moisture_index_scaling.csv", show_col_types = FALSE)$H_ref[1]
ys1 <- read_csv("out/derived/years_sum1_DM.csv", show_col_types = FALSE) %>%
  mutate(
    H      = meanH,
    Xr     = reco_moisture_ratio(H, H_REF),
    T      = meanST5,
    GPP    = meanGPP,
    GPPmax = max(meanGPP, na.rm = TRUE)         # global max — identical scalar in all fits
                                                 # and all predictions (Rule 4, Bug 1 fix)
  )
# Fitting days: complete drivers and Reco (the same day set as 07)
d_fit <- ys1 %>% filter(is.finite(meanRECO), is.finite(H), is.finite(T), is.finite(GPP)) %>%
  mutate(year = year(date))

# Rainfall-event classification splits (Scientific Rule 1)
df_np <- filter(d_fit, max_pulse_duration == 0)   # non-pulse days
df_p  <- filter(d_fit, max_pulse_duration >  0)   # pulse days

message("Training rows  NonPulse: ", nrow(df_np),
        "  Pulse: ", nrow(df_p),
        "  Total: ", nrow(d_fit))

# --- 2. Fit models -----------------------------------------------------------
# PI decisions 2026-12-15 (CLAUDE.md model description, Rules 6 and 19): moisture
# form (c) on H, (max(H, 0.01)/H_ref)^a with a in [0, 3]; no upper bound on n. 20-start multi-start fits
# (fit_nlsLM_multistart, 00_setup.R) with the start ranges of script 30.
fit_reco <- function(dd) fit_nlsLM_multistart(reco_formula, dd, reco_draw_start,
                                              RECO_LOWER, RECO_UPPER)
m_np  <- fit_reco(df_np)   # non-pulse days
m_p   <- fit_reco(df_p)    # pulse days
m_all <- fit_reco(d_fit)   # lumped baseline

co_np  <- coef(m_np)
co_p   <- coef(m_p)
co_all <- coef(m_all)

message("\nNonPulse coefficients:"); print(round(co_np,  6))
message("\nPulse coefficients:");    print(round(co_p,   6))
message("\nAll coefficients:");      print(round(co_all, 6))

params <- bind_rows(
  fit_params_row(m_all, "All",      RECO_LOWER, RECO_UPPER),
  fit_params_row(m_np,  "NonPulse", RECO_LOWER, RECO_UPPER),
  fit_params_row(m_p,   "Pulse",    RECO_LOWER, RECO_UPPER)
)
write_csv(params, "out/derived/params_RECO_PNP.csv")
message("Coefficients written to out/derived/params_RECO_PNP.csv")
if (any(params$at_bound != "")) warning("07b: parameter(s) at a bound: ",
  paste(params$model[params$at_bound != ""], params$at_bound[params$at_bound != ""], collapse = "; "))

# --- 3. Predict over full record ---------------------------------------------
# All three parameter sets are applied to every row in ys1 using the global
# GPPmax; predictions are clamped at >= 0.
ok <- is.finite(ys1$H) & is.finite(ys1$T) & is.finite(ys1$GPP)
pred_np  <- ifelse(ok, reco_predict(co_np,  ys1), NA_real_)
pred_p   <- ifelse(ok, reco_predict(co_p,   ys1), NA_real_)
pred_all <- ifelse(ok, reco_predict(co_all, ys1), NA_real_)

# --- 4. Build output dataframe and switch prediction -------------------------
# Switch criterion matches the training criterion exactly (Scientific Rule 1):
# pulse days (max_pulse_duration > 0) use Pulse parameters; all other days use
# NonPulse parameters.

out <- ys1 %>%
  select(date, meanRECO, max_pulse_duration, All_meanH = H) %>%
  mutate(
    NonPulseM_PN = pred_np,
    PulseM_PN    = pred_p,
    MeanM_PN     = pred_all,
    Reco_PNP     = pmax(ifelse(max_pulse_duration > 0, PulseM_PN, NonPulseM_PN), 0)
  )

# --- 5. Metrics --------------------------------------------------------------
# Leave-one-year-out CV (Rule 5): every fit redone on the training years.
cv_folds <- bind_rows(lapply(sort(unique(d_fit$year)), function(yr) {
  tr <- d_fit[d_fit$year != yr, ]; te <- d_fit[d_fit$year == yr, ]
  fa <- fit_reco(tr); fn <- fit_reco(tr[tr$max_pulse_duration == 0, ]); fp <- fit_reco(tr[tr$max_pulse_duration > 0, ])
  tibble(year = yr, n_test = nrow(te),
         rmse_MeanAll = rmse(te$meanRECO, reco_predict(coef(fa), te)),
         rmse_PNP = rmse(te$meanRECO, ifelse(te$max_pulse_duration > 0, reco_predict(coef(fp), te),
                                             reco_predict(coef(fn), te))))
}))
write_csv(cv_folds, "out/derived/reco_pnp_cv_folds.csv")

metrics <- tibble(
  model = c("PNP_Combined", "Pulse_PN", "NonPulse_PN", "MeanAll"),
  RMSE  = c(rmse(out$meanRECO, out$Reco_PNP),
            rmse(out$meanRECO, out$PulseM_PN),
            rmse(out$meanRECO, out$NonPulseM_PN),
            rmse(out$meanRECO, out$MeanM_PN)),
  MAPE  = c(mape(out$meanRECO, out$Reco_PNP),
            mape(out$meanRECO, out$PulseM_PN),
            mape(out$meanRECO, out$NonPulseM_PN),
            mape(out$meanRECO, out$MeanM_PN)),
  R2    = c(r2_nse(out$meanRECO, out$Reco_PNP),
            r2_nse(out$meanRECO, out$PulseM_PN),
            r2_nse(out$meanRECO, out$NonPulseM_PN),
            r2_nse(out$meanRECO, out$MeanM_PN)),
  MBE   = c(mbe(out$meanRECO, out$Reco_PNP),
            mbe(out$meanRECO, out$PulseM_PN),
            mbe(out$meanRECO, out$NonPulseM_PN),
            mbe(out$meanRECO, out$MeanM_PN)),
  CV_RMSE = c(mean(cv_folds$rmse_PNP), NA, NA, mean(cv_folds$rmse_MeanAll)),
  N = sum(is.finite(out$meanRECO) & is.finite(out$Reco_PNP))
)

write_csv(metrics, "out/derived/metrics_RECO_PNP.csv")
message("\nMetrics (written to out/derived/metrics_RECO_PNP.csv):")
print(metrics)

preds_pnp <- out %>%
  left_join(select(ys1, date, meanSWC5, meanH), by = "date") %>%
  mutate(PulseFlag = as.integer(max_pulse_duration > 0)) %>%
  select(date, meanRECO, MeanM_PN, Reco_PNP, NonPulseM_PN, PulseM_PN,
         meanSWC5, meanH, max_pulse_duration, PulseFlag)
write_csv(preds_pnp, "out/derived/RECO_predictions_PNP.csv")
message("Per-day predictions written to out/derived/RECO_predictions_PNP.csv")

# --- 6. Figures --------------------------------------------------------------

# Time-series scatter: observed vs all three model overlays
p_ts <- ggplot(out, aes(date)) +
  geom_point(aes(y = meanRECO),     color = "blue",   size = 0.8, alpha = 0.8) +
  geom_point(aes(y = NonPulseM_PN), color = "red",    size = 0.5, alpha = 0.5) +
  geom_point(aes(y = PulseM_PN),    color = "cyan4",  size = 0.5, alpha = 0.5) +
  geom_point(aes(y = MeanM_PN),     color = "green4", size = 0.5, alpha = 0.5) +
  labs(
    y     = expression(paste("Reco (", mu, "mol ", m^{-2}, " ", s^{-1}, ")")),
    x     = NULL,
    title = "RECO time series — rainfall-event P-NP model"
  )
save_plot(p_ts, "Fig6c_RecoModels_PNP_TimeSeries.png", w = 7.5)

# Cumulative RECO: measured vs P-NP switch vs lumped mean
cum <- out %>%
  drop_na(meanRECO, Reco_PNP, MeanM_PN) %>%
  arrange(date) %>%
  mutate(
    culMeasured = cumsum(meanRECO),
    culPNP      = cumsum(Reco_PNP),
    culMean     = cumsum(MeanM_PN)
  )

p_cum <- ggplot(cum, aes(date)) +
  geom_line(aes(y = culMeasured), color = "blue") +
  geom_line(aes(y = culMean),     color = "red") +
  geom_line(aes(y = culPNP),      color = "green4") +
  labs(
    y     = "Cumulative Reco",
    x     = NULL,
    title = "Cumulative RECO — rainfall-event P-NP model"
  )
save_plot(p_cum, "Fig6d_RecoModels_PNP_Cumulative.png", w = 7.5)

message("Figures written to review/figures/")
