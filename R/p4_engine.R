## R/p4_engine.R — P4 helpers: build each site's daily input in the layout the vendored Fsoil
## scripts read, run them through R/fsoil_adapter.R, and collect results. NOT vendored code
## and no model code: every fit, prediction, cutoff selection, CV fold, metric and pulse share
## comes from the vendored functions (R/vendor/), unchanged.
##
## How the P4 settings map onto the vendored code:
##   Form, bounds, 20-start fits, no upper bound on n, GPPmax = max of the GPP series passed,
##     threshold grid 0.05-0.95 by 0.01 with >= 20 days a side: vendored 00_setup, 07, 07b.
##   X = the site's soil-moisture index (P2 sm_index) in the column the vendored code reads
##     (meanH); X_ref = the P2 index reference (sm_index_ref, the median of the index), written
##     to the scaling file the vendored code reads.
##   Secondary sites (Rule 14): T = TA_F (P2 temp), no moisture term, a fixed at 0. The vendored
##     formula is fitted with `a` supplied as a data column equal to 0 (nls takes a formula
##     symbol that is not a parameter from the data), so Fref, b4 and n are the free parameters.
##     Adapter plumbing (p4_fix_a_zero): the vendored start draws are taken unchanged and `a`
##     dropped from them; coef() of a fit returns a = 0 as well, for the vendored
##     reco_predict(). meanH = X_ref = 1, so Xr = 1 (and Xr^0 = 1 in any case).
##   CV: the vendored leave-one-year-out loops refit on all other years (short years included)
##     and test on one year. P4 uses the folds whose test year has >= 90 fitted days; its CV
##     RMSE is the mean of those vendored fold RMSEs (nested folds for the threshold).
##   Pulse share: the vendored R/19 share() and boot_ratio() (seed 2026, seasons Winter,
##     Spring, Summer, Annual in that order, 2000 resamples), applied to each site's fitted
##     days. R/19's own year filter (2013-2020) is Kendall-specific, so its by-year and pooled
##     blocks are re-run here for each site's period with the same functions and order; the
##     replication is checked against the vendored R/19 output (R/14).
##   Pulses: the vendored R/02 windows, computed on the site's whole driver record (the rain
##     before the analysis period can open windows that run into it), then restricted.

suppressPackageStartupMessages({ library(dplyr) })

P4_OUT_DIR <- file.path(PROJECT_ROOT, "out", "P4_fits")
FOLD_MIN_DAYS <- 90L

P4_SITES <- list(
  "US-Wkg" = list(group = "core", from = "2008-01-01", to = "2024-12-31"),
  "US-Whs" = list(group = "core", from = "2007-01-01", to = "2019-12-31"),
  "US-SRG" = list(group = "core", from = "2008-01-01", to = "2016-12-31"),
  "US-SRM" = list(group = "core", from = "2004-01-01", to = "2025-12-31"),   # 2017-2018: no moisture (Rule 6)
  "US-LS1" = list(group = "sensitivity", from = "2003-01-01", to = "2007-12-31"),
  "US-LS2" = list(group = "sensitivity", from = "2003-01-01", to = "2007-12-31"),
  "US-CMW" = list(group = "secondary", from = NA, to = NA),
  "US-Mpj" = list(group = "secondary", from = NA, to = NA),
  "US-Seg" = list(group = "secondary", from = NA, to = NA),
  "US-Ses" = list(group = "secondary", from = NA, to = NA),
  "US-Vcm" = list(group = "secondary", from = NA, to = NA),
  "US-Vcp" = list(group = "secondary", from = NA, to = NA),
  "US-Wjs" = list(group = "secondary", from = NA, to = NA))

# Analyses: each variant changes one thing from the primary
P4_ANALYSES <- list(
  primary      = list(part = "NT", ustar = "A",  rain = "P_F",        label = "Primary: NT, Analysis A u* (VUT; CUT at US-Whs), P_F pulses"),
  a_cut        = list(part = "NT", ustar = "CUT", rain = "P_F",       label = "Variant (a): Analysis B, CUT at every site"),
  b_dt         = list(part = "DT", ustar = "A",  rain = "P_F",        label = "Variant (b): DT RECO and GPP (not US-Vcm, Rule 9)"),
  c_measured   = list(part = "NT", ustar = "A",  rain = "P_measured", label = "Variant (c): pulses from measured-only rain (P_F over QC = 0 half-hours)"),
  d_era        = list(part = "NT", ustar = "A",  rain = "P_ERA",      label = "Variant (d): pulses from P_ERA"))

ustar_A <- function(site) if (site == "US-Whs") "CUT" else "VUT"

#' Hold a = 0 in the vendored form (secondary sites). Called by run_vendored() right after the
#' vendored 00_setup.R is sourced. Model, bounds and start ranges are the vendored ones.
p4_fix_a_zero <- function(env) {
  vend_draw <- env$reco_draw_start
  env$reco_draw_start <- function() { s <- vend_draw(); s[names(s) != "a"] }   # same random draws
  env$coef <- function(object, ...) {
    co <- stats::coef(object, ...)
    if (inherits(object, "nls") && !"a" %in% names(co)) co <- c(co[1], a = 0, co[-1])
    co
  }
}

#' Daily input table for one site and analysis, in the vendored layout.
#' @param period c(from, to) override; @param x_col,x_ref override the index (for the R/14 check).
p4_site_input <- function(site, analysis, period = NULL, x_col = "sm_index", x_ref = NULL, pulses_after_restrict = FALSE) {
  cfg <- P4_SITES[[site]]; an <- P4_ANALYSES[[analysis]]
  d <- readr::read_csv(file.path(PROCESSED_DIR, paste0("drivers_", site, ".csv")), show_col_types = FALSE)
  us <- if (an$ustar == "A") ustar_A(site) else an$ustar
  rc <- paste0("RECO_", an$part, "_", us); gc <- paste0("GPP_", an$part, "_", us)
  from <- as.Date(if (!is.null(period)) period[1] else if (is.na(cfg$from)) min(d$date) else cfg$from)
  to   <- as.Date(if (!is.null(period)) period[2] else if (is.na(cfg$to)) max(d$date) else cfg$to)
  rain <- d[[an$rain]]
  if (any(!is.finite(rain))) stop(site, ": ", an$rain, " has missing days; the vendored pulse loop needs complete rain")
  pul_in <- data.frame(date = d$date, sum_R = rain)
  if (pulses_after_restrict) pul_in <- pul_in[pul_in$date >= from & pul_in$date <= to, ]
  pul <- run_pulses(pul_in)
  moist <- cfg$group != "secondary"
  ys1 <- data.frame(date = d$date, meanRECO = d[[rc]], meanGPP = d[[gc]], meanST5 = d$temp,
                    meanH = if (moist) d[[x_col]] else 1, meanSWC5 = NA_real_, sum_R = rain) |>
    left_join(data.frame(date = as.Date(pul$date), max_pulse_duration = pul$max_pulse_duration,
                         rain_event = pul$rain_event, days_since_rain_event = pul$days_since_rain_event), by = "date") |>
    filter(date >= from, date <= to)
  if (!moist) ys1$a <- 0
  ref <- if (!is.null(x_ref)) x_ref else if (moist) d$sm_index_ref[1] else 1
  list(ys1 = ys1, x_ref = ref, reco_col = rc, gpp_col = gc, rain_col = an$rain, ustar = us, moist = moist, from = from, to = to)
}

#' Run the vendored models for one input. Returns captured vendored outputs and the envs.
p4_run_models <- function(inp, quiet = TRUE) {
  ys_path <- temp_csv(inp$ys1)
  sc_path <- temp_csv(data.frame(sensor = "index", regime = "all", n_days = NA, p01 = NA, p99 = NA, H_ref = inp$x_ref))
  io <- list("out/derived/years_sum1_DM.csv" = ys_path, "out/derived/reco_moisture_index_scaling.csv" = sc_path)
  hook <- if (inp$moist) NULL else p4_fix_a_zero
  e07  <- if (inp$moist) run_vendored("fsoil_07_threshold15_RECO.R", io, quiet = quiet) else NULL
  e07b <- run_vendored("fsoil_07b_pnp_RECO.R", io, quiet = quiet, after_setup = hook)
  list(e07 = e07, e07b = e07b, captured = c(if (!is.null(e07)) e07$.captured, e07b$.captured),
       warnings = c(if (!is.null(e07)) e07$.warnings, e07b$.warnings))
}

# R/19's share() and boot_ratio(), taken from one vendored run on the frozen Fsoil input
.p4_r19 <- NULL
p4_r19_env <- function() {
  if (is.null(.p4_r19)) .p4_r19 <<- run_vendored("fsoil_19_pulse_share_by_season.R",
    list("out/derived/years_sum1_DM.csv" = frozen_ys1_path()))
  .p4_r19
}
p4_season <- function(DOY) factor(case_when(DOY >= 60 & DOY <= 181 ~ "Spring", DOY >= 182 & DOY <= 304 ~ "Summer", TRUE ~ "Winter"),
                                  levels = c("Winter", "Spring", "Summer"))   # as R/19

#' R/19 by-year and pooled blocks for a day table with date, meanRECO, max_pulse_duration
#' (same mutate, same functions, same seed and order as the vendored script; no year filter).
p4_r19_blocks <- function(days) {
  e <- p4_r19_env()
  ys <- days |> mutate(date = as.Date(date), year = lubridate::year(date), DOY = lubridate::yday(date)) |>
    filter(is.finite(meanRECO), !is.na(max_pulse_duration)) |>
    mutate(season = p4_season(DOY), pulse = max_pulse_duration > 0)
  by_year_season <- bind_rows(ys |> group_by(year, season) |> e$share(),
                              ys |> group_by(year) |> e$share() |> mutate(season = "Annual")) |>
    mutate(season = factor(season, levels = c("Winter", "Spring", "Summer", "Annual"))) |> arrange(year, season)
  set.seed(2026)
  pooled <- bind_rows(lapply(c("Winter", "Spring", "Summer", "Annual"), function(s) {
    d <- if (s == "Annual") ys else filter(ys, season == s)
    r <- e$share(d); b <- e$boot_ratio(d); yr <- filter(by_year_season, season == s)
    r |> mutate(season = s, ratio_lo95 = unname(quantile(b, 0.025, na.rm = TRUE)), ratio_hi95 = unname(quantile(b, 0.975, na.rm = TRUE)),
                years_with_pulses = sum(yr$n_pulse_days > 0), years_ratio_gt1 = sum(yr$ratio > 1, na.rm = TRUE),
                median_year_ratio = median(yr$ratio, na.rm = TRUE))
  })) |> relocate(season)
  list(by_year_season = by_year_season, pooled = pooled)
}

#' Collect one site's results into tidy tables.
p4_collect <- function(site, analysis, inp, r) {
  cap <- function(f) r$captured[[paste0("out/derived/", f)]]
  moist <- inp$moist
  mpn <- cap("metrics_RECO_PNP.csv"); ppn <- cap("params_RECO_PNP.csv"); fpn <- cap("reco_pnp_cv_folds.csv")
  prpn <- cap("RECO_predictions_PNP.csv")
  e07b <- r$e07b
  rss <- function(o, p) { k <- is.finite(o) & is.finite(p); c(sum((o[k] - p[k])^2), sum(k)) }
  kp <- if (moist) 4L else 3L
  r_pnp <- rss(prpn$meanRECO, prpn$Reco_PNP)
  fold_ok <- fpn$n_test >= FOLD_MIN_DAYS
  used <- fpn$year[fold_ok]
  # years of the period: with < 90 fitted days (vendored folds), or with none (absent from the folds)
  per_years <- seq(as.integer(format(inp$from, "%Y")), as.integer(format(inp$to, "%Y")))
  sk <- data.frame(year = c(fpn$year[!fold_ok], setdiff(per_years, fpn$year)),
                   n = c(fpn$n_test[!fold_ok], rep(0L, length(setdiff(per_years, fpn$year)))))
  sk <- sk[order(sk$year), ]
  cvm <- function(x) if (any(fold_ok)) mean(x[fold_ok]) else NA_real_
  base <- function(model, m, aic, k, cv, cvtype) data.frame(site_id = site, site_group = P4_SITES[[site]]$group, analysis = analysis,
    model = model, N = m$N, RMSE = m$RMSE, R2 = m$R2, MBE = m$MBE, AIC = aic, k_params = k, CV_RMSE = cv, CV_type = cvtype,
    n_folds_used = sum(fold_ok), folds_used = paste(used, collapse = " "),
    years_skipped = paste(sprintf("%d (%d d)", sk$year, sk$n), collapse = "; "),
    vendored_CV_RMSE_all_years = NA_real_)
  mean_aic <- ppn$AIC[ppn$model == "All"]
  met <- rbind(
    transform(base("Mean", mpn[mpn$model == "MeanAll", ], mean_aic, kp, cvm(fpn$rmse_MeanAll), "leave-one-year-out"),
              vendored_CV_RMSE_all_years = mpn$CV_RMSE[mpn$model == "MeanAll"]),
    transform(base("P-NP switch", mpn[mpn$model == "PNP_Combined", ], e07b$aic_ls(r_pnp[1], r_pnp[2], 2 * kp), 2L * kp, cvm(fpn$rmse_PNP), "leave-one-year-out"),
              vendored_CV_RMSE_all_years = mpn$CV_RMSE[mpn$model == "PNP_Combined"]))
  par <- mutate(ppn, analysis_model = ifelse(model == "All", "Mean", "P-NP switch"))
  cut <- NULL; pred <- data.frame(date = prpn$date, pulse = prpn$max_pulse_duration > 0, obs = prpn$meanRECO,
                                  Mean = prpn$MeanM_PN, PNP = prpn$Reco_PNP)
  if (moist) {
    m15 <- cap("metrics_RECO_15.csv"); p15 <- cap("params_RECO_15.csv"); f15 <- cap("reco_threshold_cv_folds.csv")
    sel <- cap("reco_threshold_selected.csv"); pr15 <- cap("RECO_predictions_15.csv")
    stopifnot(identical(f15$year, fpn$year), identical(f15$n_test, fpn$n_test))
    r_thr <- rss(pr15$meanRECO, pr15$Reco_Combined)
    met <- rbind(met, transform(base("Threshold switch", m15[m15$model == "SwitchThr", ], r$e07$aic_ls(r_thr[1], r_thr[2], 9), 9L,
                                     cvm(f15$test_rmse), "nested leave-one-year-out (cutoff reselected per fold)"),
                                vendored_CV_RMSE_all_years = m15$CV_RMSE_nested[m15$model == "SwitchThr"]))
    met$cutoff <- c(NA, NA, sel$cutoff); met$n_below <- c(NA, NA, sel$n_below); met$n_above <- c(NA, NA, sel$n_above)
    par <- bind_rows(par, mutate(filter(p15, model != "All"), analysis_model = "Threshold switch"))
    cut <- bind_rows(data.frame(site_id = site, analysis = analysis, fold = "full data", year = NA_integer_, cutoff = sel$cutoff,
                                n_below = sel$n_below, n_above = sel$n_above, n_test = NA_integer_, used_in_cv = NA, test_rmse = NA_real_),
                     data.frame(site_id = site, analysis = analysis, fold = "nested CV", year = f15$year, cutoff = f15$cutoff,
                                n_below = NA, n_above = NA, n_test = f15$n_test, used_in_cv = f15$n_test >= FOLD_MIN_DAYS, test_rmse = f15$test_rmse))
    pred$Threshold <- pr15$Reco_Combined[match(pred$date, pr15$date)]
    stopifnot(abs(m15$RMSE[m15$model == "MeanAll"] - mpn$RMSE[mpn$model == "MeanAll"]) < 1e-12)
  } else {
    met$cutoff <- NA; met$n_below <- NA; met$n_above <- NA
  }
  par <- par |> mutate(site_id = site, analysis = analysis, .before = 1) |> relocate(analysis_model, .after = analysis)
  if (!moist) par$a_fixed_at_0 <- TRUE
  # Pulse share on fitted days (RECO and every driver present): observed and predicted
  fit_days <- pred |> filter(is.finite(obs), is.finite(Mean))
  obs_tab <- p4_r19_blocks(data.frame(date = fit_days$date, meanRECO = fit_days$obs, max_pulse_duration = as.integer(fit_days$pulse)))
  pred_share <- function(col) {
    x <- data.frame(date = fit_days$date, meanRECO = fit_days[[col]], max_pulse_duration = as.integer(fit_days$pulse)) |>
      mutate(year = lubridate::year(date), pulse = max_pulse_duration > 0)
    e <- p4_r19_env()
    bind_rows(x |> group_by(year) |> e$share() |> mutate(year = as.character(year)),
              x |> e$share() |> mutate(year = "pooled")) |> transmute(year, frac_reco = frac_reco)
  }
  models <- c("Mean", "PNP", if (moist) "Threshold")
  ps <- obs_tab$by_year_season |> filter(season == "Annual") |> mutate(year = as.character(year)) |>
    transmute(year, n_days, n_pulse_days, frac_days, observed_frac_reco = frac_reco, observed_ratio = ratio, observed_rate_ratio = rate_ratio)
  pa <- obs_tab$pooled |> filter(season == "Annual")
  ps <- bind_rows(ps, data.frame(year = "pooled", n_days = pa$n_days, n_pulse_days = pa$n_pulse_days, frac_days = pa$frac_days,
                                 observed_frac_reco = pa$frac_reco, observed_ratio = pa$ratio, observed_rate_ratio = pa$rate_ratio,
                                 observed_ratio_lo95 = pa$ratio_lo95, observed_ratio_hi95 = pa$ratio_hi95))
  for (m in models) ps <- left_join(ps, rename(pred_share(m), !!paste0("predicted_frac_reco_", m) := frac_reco), by = "year")
  ps <- ps |> mutate(site_id = site, analysis = analysis, .before = 1)
  season_pooled <- obs_tab$pooled |> mutate(site_id = site, analysis = analysis, .before = 1)
  pulse_days <- data.frame(date = inp$ys1$date, pulse = inp$ys1$max_pulse_duration > 0)
  y <- inp$ys1 |> mutate(year = as.integer(format(date, "%Y")), fitted = date %in% fit_days$date)
  coverage <- y |> group_by(year) |> summarise(days = n(), RECO = sum(is.finite(meanRECO)), GPP = sum(is.finite(meanGPP)),
    temperature = sum(is.finite(meanST5)), moisture_index = if (moist) sum(is.finite(meanH)) else NA_integer_,
    fitted = sum(fitted), .groups = "drop") |>
    mutate(test_fold = fitted >= FOLD_MIN_DAYS, site_id = site, analysis = analysis, .before = 1)
  list(metrics = met, params = par, cutoffs = cut, pulse_share = ps, season_pooled = season_pooled,
       pulse_days = pulse_days, fit_dates = fit_days$date, coverage = coverage, warnings = r$warnings,
       inputs = data.frame(site_id = site, analysis = analysis, group = P4_SITES[[site]]$group, from = inp$from, to = inp$to,
                           reco = inp$reco_col, gpp = inp$gpp_col, temperature = if (moist) "TS_F_MDS_1 (P2 temp)" else "TA_F (P2 temp)",
                           moisture = if (moist) "P2 sm_index" else "none (a fixed at 0)", x_ref = inp$x_ref, rain_for_pulses = inp$rain_col,
                           n_rows = nrow(inp$ys1), n_fit_days = nrow(fit_days), GPPmax = max(inp$ys1$meanGPP, na.rm = TRUE)))
}

#' One site, one analysis: input, vendored run, collection. Errors are caught and reported.
p4_fit_site <- function(site, analysis) {
  t0 <- Sys.time()
  out <- tryCatch({
    inp <- p4_site_input(site, analysis)
    r <- p4_run_models(inp)
    p4_collect(site, analysis, inp, r)
  }, error = function(e) list(error = conditionMessage(e)))
  out$site_id <- site; out$minutes <- as.numeric(difftime(Sys.time(), t0, units = "mins"))
  out
}
