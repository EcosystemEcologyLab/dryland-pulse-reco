## R/11_bridge_steps.R — P3 step 4: Kendall bridge steps 1, 2a, 2b and 3 (Rule 10, amended),
## US-Wkg 2013-2020, primary analysis settings (NT RECO, VUT, P_F pulses, H_frozen).
##
## Every step runs the vendored Fsoil code (R/vendor/, through R/fsoil_adapter.R) on a daily
## table with the frozen rows inside the bridge period 2013-01-01 to 2020-12-31 (Fsoil
## years_sum1_DM.csv, sha256 verified; its rows run 2012-12-31 to 2020-12-30). The one earlier
## row, 2012-12-31, is dropped in every step: in step 1 it enters no fit, fold, pulse window or
## pulse share (meanST5 and meanGPP are missing), but with FLUXNET temperature (step 3) it would
## enter as a one-day 2012 CV fold (SESSION_LOG plan change, P3 continued). Step 1 is checked
## against the frozen outputs below. A step replaces frozen columns by FLUXNET columns joined
## on date; nothing else changes (days with a missing FLUXNET value drop out inside the vendored
## code, as any missing value did in Fsoil):
##   1   frozen inputs, unchanged (must reproduce the frozen metrics; tests/test_bridge_step1.R)
##   2a  meanRECO <- RECO_NT_VUT                     (P2 driver: daily mean of RECO_NT_VUT_REF)
##   2b  2a + meanGPP <- GPP_NT_VUT
##   3   2b + meanST5 <- temp (P2: TS_F_MDS_1, 5 cm, mean of QC = 0 HH, >= 24)
##          + sum_R <- P_F, with max_pulse_duration, rain_event and days_since_rain_event
##            recomputed from P_F by the vendored pulse definition (fsoil_02_define_pulses.R)
##   H stays the frozen meanH in every step (Rule 10: H keeps its frozen 2013-2020 scaling). The
##   P2 H_frozen equals it within 1e-6 on 2920 of 2921 days (R/10); keeping the frozen column
##   means no step changes H. H_ref is the frozen reco_moisture_index_scaling.csv.
## Rule 3 (amended): RECO, GPP and rain use all days, gap-filled values included; the soil
## temperature keeps >= 24 QC = 0 half-hours (as in the P2 temp driver).
##
## Reported per step: Mean, P-NP and threshold RMSE, R2 (NSE), MBE, AIC, CV RMSE (LOYO; nested
## for the threshold), the selected cutoff and the fold cutoffs, observed and predicted pulse
## share, parameters with SEs and any at a bound. Switch AICs follow the Fsoil convention of
## R/14 (lines 464 and 471 at the tag): aic_ls on the switch RSS with k = 9 for the threshold
## (2 x 4 + cutoff) and k = 8 for P-NP (2 x 4). Mean AIC is the vendored params "All" AIC (k = 4).
##
## Run from the project root:  Rscript R/11_bridge_steps.R
## Outputs (out/P3_bridge/; summary tables only): bridge_metrics.csv, bridge_params.csv,
##   bridge_cutoff_folds.csv, bridge_pulse_share.csv, bridge_step_inputs.csv,
##   session_info_11.txt; each with a .meta.json

source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
source("R/fsoil_adapter.R")
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
run_time <- Sys.time()
SCRIPT <- "R/11_bridge_steps.R"
P3_OUT_DIR <- file.path(PROJECT_ROOT, "out", "P3_bridge")

ys1_all <- readr::read_csv(frozen_ys1_path(), show_col_types = FALSE)    # sha256 verified
ys1 <- dplyr::filter(ys1_all, date >= as.Date("2013-01-01"), date <= as.Date("2020-12-31"))   # bridge period
message("Bridge rows: ", nrow(ys1), " (", min(ys1$date), " to ", max(ys1$date), "); dropped ", nrow(ys1_all) - nrow(ys1), " frozen row(s) outside 2013-2020")
scaling_path <- fsoil_tag_file("out/derived/reco_moisture_index_scaling.csv")
dr <- readr::read_csv(file.path(PROCESSED_DIR, "drivers_US-Wkg.csv"), show_col_types = FALSE)
fx <- dplyr::left_join(dplyr::select(ys1, date), dplyr::select(dr, date, RECO_NT_VUT, GPP_NT_VUT, temp, P_F), by = "date")
stopifnot(nrow(fx) == nrow(ys1), identical(fx$date, ys1$date))

pulse_cols <- c("max_pulse_duration", "rain_event", "days_since_rain_event")
make_step <- function(step) {
  d <- ys1
  if (step %in% c("2a", "2b", "3")) d$meanRECO <- fx$RECO_NT_VUT
  if (step %in% c("2b", "3"))       d$meanGPP  <- fx$GPP_NT_VUT
  if (step == "3") {
    d$meanST5 <- fx$temp
    if (any(!is.finite(fx$P_F))) stop("P_F missing on a frozen row; the vendored pulse loop needs complete rain")
    d$sum_R <- fx$P_F
    p <- run_pulses(d[, setdiff(names(d), pulse_cols)])
    stopifnot(identical(as.Date(p$date), as.Date(d$date)))
    d[pulse_cols] <- p[pulse_cols]
  }
  d
}
STEPS <- c("1", "2a", "2b", "3")
CHANGE <- c("1" = "frozen Fsoil inputs, vendored code",
            "2a" = "RECO: FLUXNET RECO_NT_VUT",
            "2b" = "RECO and GPP: FLUXNET RECO_NT_VUT, GPP_NT_VUT",
            "3" = "RECO, GPP, soil temperature (TS_F_MDS_1) and rain (P_F, pulses recomputed): FLUXNET; H frozen")

res <- list(); inputs_tab <- list()
for (s in STEPS) {
  d <- make_step(s)
  ok <- is.finite(d$meanRECO) & is.finite(d$meanH) & is.finite(d$meanST5) & is.finite(d$meanGPP)
  inputs_tab[[s]] <- data.frame(step = s, change = CHANGE[[s]], n_rows = nrow(d), n_fit_days = sum(ok),
    n_fit_days_2013_2020 = sum(ok & d$year >= 2013 & d$year <= 2020),
    n_pulse_days_fit = sum(ok & d$max_pulse_duration > 0), GPPmax = max(d$meanGPP, na.rm = TRUE),
    mean_RECO_fit = mean(d$meanRECO[ok]), mean_GPP_fit = mean(d$meanGPP[ok]), mean_ST5_fit = mean(d$meanST5[ok]),
    rain_total_2013_2020 = sum(d$sum_R[d$year >= 2013 & d$year <= 2020]))
  t0 <- Sys.time()
  res[[s]] <- run_reco_models(temp_csv(d), scaling_path)
  message(sprintf("step %s: %.1f min; warnings: %s", s, as.numeric(difftime(Sys.time(), t0, units = "mins")),
                  if (length(res[[s]]$warnings)) paste(unique(res[[s]]$warnings), collapse = " | ") else "none"))
}

cap <- function(s, f) res[[s]]$captured[[paste0("out/derived/", f)]]
# Step 1 (on the 2013-2020 rows) must equal the frozen outputs: every numeric column within 1e-8
step1_check <- bind_rows(lapply(c("metrics_RECO_15.csv", "params_RECO_15.csv", "reco_threshold_grid.csv", "reco_threshold_selected.csv",
                                  "reco_threshold_cv_folds.csv", "metrics_RECO_PNP.csv", "params_RECO_PNP.csv", "reco_pnp_cv_folds.csv",
                                  "pulse_share_by_season.csv", "pulse_share_by_season_pooled.csv", "pulse_share_timing_decomposition.csv"), function(f) {
  ref <- readr::read_csv(fsoil_tag_file(paste0("out/derived/", f)), show_col_types = FALSE)
  got <- cap("1", f)
  num <- names(ref)[vapply(ref, is.numeric, TRUE)]
  same_shape <- identical(dim(as.data.frame(got)), dim(as.data.frame(ref)))
  mx <- if (same_shape) max(vapply(num, function(k) max(abs(got[[k]] - ref[[k]]), na.rm = TRUE), 0)) else Inf
  data.frame(output = f, same_shape = same_shape, max_abs_diff = mx)
}))
print(step1_check)
if (any(!step1_check$same_shape | step1_check$max_abs_diff > 1e-8)) stop("Bridge step 1 on the 2013-2020 rows does not reproduce the frozen outputs")
message("Step 1 on the 2013-2020 rows reproduces the frozen outputs; largest difference ", max(step1_check$max_abs_diff))

met <- list(); par <- list(); fold <- list(); ps <- list()
for (s in STEPS) {
  e07 <- res[[s]]$e07; e07b <- res[[s]]$e07b
  m15 <- cap(s, "metrics_RECO_15.csv"); mpn <- cap(s, "metrics_RECO_PNP.csv")
  p15 <- cap(s, "params_RECO_15.csv"); ppn <- cap(s, "params_RECO_PNP.csv")
  pr15 <- cap(s, "RECO_predictions_15.csv"); prpn <- cap(s, "RECO_predictions_PNP.csv")
  rss <- function(o, p) { k <- is.finite(o) & is.finite(p); c(sum((o[k] - p[k])^2), sum(k)) }
  r_thr <- rss(pr15$meanRECO, pr15$Reco_Combined); r_pnp <- rss(prpn$meanRECO, prpn$Reco_PNP)
  sel <- cap(s, "reco_threshold_selected.csv")
  row <- function(model, m, aic, cv, cv_type, k) data.frame(step = s, change = CHANGE[[s]], model = model,
    N = m$N, RMSE = m$RMSE, R2 = m$R2, MBE = m$MBE, MAPE = m$MAPE, AIC = aic, k_params = k, CV_RMSE = cv, CV_type = cv_type)
  met[[s]] <- rbind(
    row("Mean", m15[m15$model == "MeanAll", ], p15$AIC[p15$model == "All"], m15$CV_RMSE[m15$model == "MeanAll"], "leave-one-year-out", 4),
    row("P-NP switch", mpn[mpn$model == "PNP_Combined", ], e07b$aic_ls(r_pnp[1], r_pnp[2], 8), mpn$CV_RMSE[mpn$model == "PNP_Combined"], "leave-one-year-out", 8),
    row("Threshold switch", m15[m15$model == "SwitchThr", ], e07$aic_ls(r_thr[1], r_thr[2], 9), m15$CV_RMSE_nested[m15$model == "SwitchThr"], "nested leave-one-year-out (cutoff reselected per fold)", 9))
  met[[s]]$cutoff <- c(NA, NA, sel$cutoff); met[[s]]$n_below <- c(NA, NA, sel$n_below); met[[s]]$n_above <- c(NA, NA, sel$n_above)
  # consistency: the Mean model of 07 and 07b are the same fit on the same days
  stopifnot(abs(mpn$RMSE[mpn$model == "MeanAll"] - m15$RMSE[m15$model == "MeanAll"]) < 1e-12)
  par[[s]] <- bind_rows(
    mutate(p15, analysis = ifelse(model == "All", "Mean", "Threshold switch")),
    mutate(filter(ppn, model != "All"), analysis = "P-NP switch")) |>
    mutate(step = s, .before = 1) |> relocate(analysis, .after = step)
  tf <- cap(s, "reco_threshold_cv_folds.csv"); pf <- cap(s, "reco_pnp_cv_folds.csv")
  fold[[s]] <- left_join(transmute(tf, step = s, year, threshold_fold_cutoff = cutoff, threshold_fold_train_rmse = train_rmse,
                                   threshold_fold_test_rmse = test_rmse, n_test_threshold = n_test),
                         transmute(pf, year, pnp_fold_test_rmse = rmse_PNP, mean_fold_test_rmse = rmse_MeanAll, n_test_pnp = n_test), by = "year") |>
    mutate(full_data_cutoff = sel$cutoff, .after = step)
  e116 <- res[[s]]$e116
  fr116 <- e116$obs_fracs |> rename(observed_pulse_reco_pct = pulse_reco_pct, pulse_day_pct_observed_days = pulse_day_pct) |>
    left_join(rename(e116$mean_fracs, predicted_Mean_pct = pulse_reco_pct, pulse_day_pct_Mean_days = pulse_day_pct), by = "year") |>
    left_join(select(rename(e116$pnp_fracs, predicted_PNP_pct = pulse_reco_pct), year, predicted_PNP_pct), by = "year") |>
    left_join(select(rename(e116$thr_fracs, predicted_Threshold_pct = pulse_reco_pct), year, predicted_Threshold_pct), by = "year") |>
    mutate(year = as.character(year))
  pooled <- cap(s, "pulse_share_by_season_pooled.csv") |> filter(season == "Annual")
  ps[[s]] <- bind_rows(fr116, summarise(fr116, year = "mean of years", across(where(is.numeric), mean))) |>
    mutate(step = s, .before = 1) |>
    mutate(pooled_observed_frac_days = c(rep(NA, nrow(fr116)), pooled$frac_days),
           pooled_observed_frac_reco = c(rep(NA, nrow(fr116)), pooled$frac_reco),
           pooled_observed_share_ratio = c(rep(NA, nrow(fr116)), pooled$ratio),
           pooled_ratio_lo95 = c(rep(NA, nrow(fr116)), pooled$ratio_lo95),
           pooled_ratio_hi95 = c(rep(NA, nrow(fr116)), pooled$ratio_hi95))
}

outs <- c(f1 <- file.path(P3_OUT_DIR, "bridge_metrics.csv"), f2 <- file.path(P3_OUT_DIR, "bridge_params.csv"),
          f3 <- file.path(P3_OUT_DIR, "bridge_cutoff_folds.csv"), f4 <- file.path(P3_OUT_DIR, "bridge_pulse_share.csv"),
          f5 <- file.path(P3_OUT_DIR, "bridge_step_inputs.csv"))
readr::write_csv(bind_rows(met), f1, na = ""); readr::write_csv(bind_rows(par), f2, na = "")
readr::write_csv(bind_rows(fold), f3, na = ""); readr::write_csv(bind_rows(ps), f4, na = "")
readr::write_csv(bind_rows(inputs_tab), f5, na = "")
si <- write_session_info(file.path(P3_OUT_DIR, "session_info_11.txt"))
warn <- unlist(lapply(STEPS, function(s) if (length(res[[s]]$warnings)) paste0("step ", s, ": ", unique(res[[s]]$warnings))))
inp <- c(p2_inputs(), list(fsoil_daily_input = paste0("~/Research/R/Fsoil_aridlands/out/derived/years_sum1_DM.csv (sha256 ", FSOIL_YS1_SHA256, ")"),
         fsoil_h_scaling = paste0("out/derived/reco_moisture_index_scaling.csv at tag ", FSOIL_TAG, " (git show)"),
         p2_daily = "data/processed/drivers_US-Wkg.csv (gitignored): RECO_NT_VUT, GPP_NT_VUT, temp, P_F",
         vendored = "R/vendor/ via R/fsoil_adapter.R"))
nt <- paste("Summary tables only; no daily values. US-Wkg, frozen rows in 2013-01-01..2020-12-31 (the frozen file ends 2020-12-30; its 2012-12-31 row is dropped).",
            sprintf("Step 1 reproduces the frozen outputs (largest difference %g).", max(step1_check$max_abs_diff)),
            "Primary analysis settings: NT RECO, VUT, P_F pulses, H frozen. Warnings from the vendored code:",
            if (length(warn)) paste(warn, collapse = " | ") else "none")
for (p in c(outs, si)) write_meta(rel(p), SCRIPT, inp, nt, "out/P3_bridge/session_info_11.txt", run_time)
print(bind_rows(met)[, c("step", "model", "N", "RMSE", "R2", "MBE", "AIC", "CV_RMSE", "cutoff")])
message("Script 11 complete.")
