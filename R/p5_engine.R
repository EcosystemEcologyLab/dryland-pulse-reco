## R/p5_engine.R — P5 helpers: held-out (leave-one-year-out) daily predictions from the same
## vendored fits P4 uses, and the check against P4. NOT vendored code and no model code.
##
## The vendored CV loops (07b section 5, 07 nested CV) return fold RMSEs only, not predictions
## (P5 prompt item 1). p5_heldout_pnp() and p5_heldout_thr() rerun those loops with the same
## expressions, calling the functions and data of the vendored run's own environment:
##   07b: fit_reco (vendored fit_nlsLM_multistart, 20 starts, set.seed(1) per call), d_fit,
##        reco_predict, rmse, and coef (the p4_fix_a_zero wrapper where a is fixed at 0);
##   07:  select_cutoff (grid 0.05-0.95 by 0.01, >= 20 days a side), d, reco_predict, rmse.
## Folds are all years of the fitted-day table, in the vendored order; the P4 90-fitted-day rule
## marks which folds are test years. Every fit is seeded inside the vendored function, so the
## results equal the vendored fold RMSEs (checked per fold).
##
## Part B (precip-only): Mean and P-NP at all 13 sites, T = TA_F, no moisture term (a fixed at 0
## with p4_fix_a_zero, meanH = X_ref = 1), P_F pulses, periods as P4 primary. At the secondary
## sites this is the P4 primary input exactly. At the core and sensitivity sites, TA_F is built
## as R/06 builds it at the secondary sites: the daily mean of all TA_F half-hours on days with
## >= 24 half-hours with TA_F_QC = 0 (Rule 3 for TA; P2 qa_daily columns TA_F_mean, TA_F_rule3).

suppressPackageStartupMessages({ library(dplyr) })

P5_OUT_DIR <- file.path(PROJECT_ROOT, "out", "P5_oos")
P5_PRED_DIR <- file.path(PROCESSED_DIR, "p5")
P5_FOLD_TOL <- 1e-6
P5_CORE <- c("US-Wkg", "US-Whs", "US-SRG", "US-SRM")
P5_PARTS <- list(
  partA = list(sites = P5_CORE, models = c("Mean", "PNP", "Threshold"),
               label = "Part A: core sites, three models with the moisture term, exactly as P4 primary"),
  partB = list(sites = names(P4_SITES), models = c("Mean", "PNP"),
               label = "Part B: precip-only, all 13 sites, Mean and P-NP, T = TA_F, a fixed at 0, P_F pulses"))
P5_MODEL_LABEL <- c(Mean = "Mean", PNP = "P-NP switch", Threshold = "Threshold switch")

#' TA_F daily driver as R/06 builds it for the secondary sites (Rule 14; Rule 3 flag for TA).
p5_ta_driver <- function(site) {
  qa <- readr::read_csv(file.path(PROCESSED_DIR, paste0("qa_daily_", site, ".csv")), show_col_types = FALSE, progress = FALSE,
                        col_select = c("date", "TA_F_mean", "TA_F_rule3"))
  excl <- utils::read.csv("config/exclusions.csv", stringsAsFactors = FALSE)
  e <- excl[excl$site_id == site & (excl$variable_regex == "ALL" | vapply(excl$variable_regex, function(r) grepl(r, "TA_F"), TRUE)), ]
  ex <- rep(FALSE, nrow(qa))
  for (i in seq_len(nrow(e))) ex <- ex | (qa$date >= as.Date(e$from_date[i]) & qa$date <= as.Date(e$to_date[i]))
  data.frame(date = qa$date, ta = ifelse(qa$TA_F_rule3 %in% TRUE & !ex, qa$TA_F_mean, NA_real_))
}

#' Daily input for one site and part, in the vendored layout (built on p4_site_input, primary).
p5_site_input <- function(site, part) {
  inp <- p4_site_input(site, "primary")
  inp$part <- part
  if (part == "partB") {
    ta <- p5_ta_driver(site)
    t_new <- ta$ta[match(inp$ys1$date, ta$date)]
    if (!inp$moist) {   # secondary: P4 primary already uses TA_F; confirm the rebuild is the same series
      same <- (is.na(t_new) & is.na(inp$ys1$meanST5)) | (abs(t_new - inp$ys1$meanST5) < 1e-12)
      if (!all(same %in% TRUE)) stop(site, ": TA_F rebuilt for Part B differs from the P4 driver on ", sum(!same %in% TRUE), " days")
    }
    inp$ys1$meanST5 <- t_new
    inp$ys1$meanH <- 1
    inp$ys1$a <- 0
    inp$x_ref <- 1
    inp$moist <- FALSE
  }
  inp
}

#' 07b section 5 loop, keeping predictions (Mean = lumped fit; PNP = switch of Pulse and NonPulse fits).
p5_heldout_pnp <- function(e) {
  cf <- if (exists("coef", envir = e, inherits = FALSE)) get("coef", envir = e) else stats::coef
  d_fit <- e$d_fit
  res <- lapply(sort(unique(d_fit$year)), function(yr) {
    tr <- d_fit[d_fit$year != yr, ]; te <- d_fit[d_fit$year == yr, ]
    fa <- e$fit_reco(tr); fn <- e$fit_reco(tr[tr$max_pulse_duration == 0, ]); fp <- e$fit_reco(tr[tr$max_pulse_duration > 0, ])
    pm <- e$reco_predict(cf(fa), te)
    pp <- ifelse(te$max_pulse_duration > 0, e$reco_predict(cf(fp), te), e$reco_predict(cf(fn), te))
    list(fold = data.frame(year = yr, n_test = nrow(te), rmse_Mean = e$rmse(te$meanRECO, pm), rmse_PNP = e$rmse(te$meanRECO, pp)),
         pred = data.frame(date = as.Date(te$date), Mean = pm, PNP = pp))
  })
  list(folds = bind_rows(lapply(res, `[[`, "fold")), pred = bind_rows(lapply(res, `[[`, "pred")))
}

#' 07 nested CV loop, keeping predictions (cutoff and both fits redone on the training years).
p5_heldout_thr <- function(e) {
  d <- e$d
  res <- lapply(sort(unique(d$year)), function(yr) {
    tr <- d[d$year != yr, ]; te <- d[d$year == yr, ]
    s  <- e$select_cutoff(tr)
    pt <- ifelse(te$H >= s$cutoff, e$reco_predict(stats::coef(s$hi), te), e$reco_predict(stats::coef(s$lo), te))
    list(fold = data.frame(year = yr, n_test = nrow(te), cutoff = s$cutoff, rmse_Threshold = e$rmse(te$meanRECO, pt)),
         pred = data.frame(date = as.Date(te$date), Threshold = pt))
  })
  list(folds = bind_rows(lapply(res, `[[`, "fold")), pred = bind_rows(lapply(res, `[[`, "pred")))
}

#' One site, one part: vendored run (full-period fits = in-sample; vendored fold RMSEs), held-out
#' loops, daily table, fold table. Errors are caught and reported.
p5_fit_site <- function(site, part) {
  t0 <- Sys.time()
  out <- tryCatch({
    inp <- p5_site_input(site, part)
    r <- p4_run_models(inp)
    cap <- function(f) r$captured[[paste0("out/derived/", f)]]
    prpn <- cap("RECO_predictions_PNP.csv"); fpn <- cap("reco_pnp_cv_folds.csv")
    hp <- p5_heldout_pnp(r$e07b)
    daily <- r$e07b$d_fit |> transmute(date = as.Date(date), year = as.integer(year), obs = meanRECO, pulse = max_pulse_duration > 0) |>
      left_join(transmute(prpn, date = as.Date(date), in_Mean = MeanM_PN, in_PNP = Reco_PNP), by = "date") |>
      left_join(rename(hp$pred, out_Mean = Mean, out_PNP = PNP), by = "date")
    folds <- hp$folds |> left_join(transmute(fpn, year, vend_n_test = n_test, vend_rmse_Mean = rmse_MeanAll, vend_rmse_PNP = rmse_PNP), by = "year")
    if (inp$moist) {
      pr15 <- cap("RECO_predictions_15.csv"); f15 <- cap("reco_threshold_cv_folds.csv")
      ht <- p5_heldout_thr(r$e07)
      stopifnot(identical(as.Date(r$e07$d$date), as.Date(r$e07b$d_fit$date)))
      daily <- daily |> left_join(transmute(pr15, date = as.Date(date), in_Threshold = Reco_Combined), by = "date") |>
        left_join(rename(ht$pred, out_Threshold = Threshold), by = "date")
      folds <- folds |> left_join(transmute(ht$folds, year, cutoff, rmse_Threshold), by = "year") |>
        left_join(transmute(f15, year, vend_cutoff = cutoff, vend_rmse_Threshold = test_rmse), by = "year")
    }
    stopifnot(!anyNA(daily$out_Mean), nrow(daily) == sum(folds$n_test))
    full <- cap("metrics_RECO_PNP.csv")
    list(daily = daily, folds = folds, inp = inp, params = cap("params_RECO_PNP.csv"),
         params15 = if (inp$moist) cap("params_RECO_15.csv") else NULL,
         full_rmse = c(Mean = full$RMSE[full$model == "MeanAll"], PNP = full$RMSE[full$model == "PNP_Combined"],
                       Threshold = if (inp$moist) { m <- cap("metrics_RECO_15.csv"); m$RMSE[m$model == "SwitchThr"] } else NA_real_),
         warnings = r$warnings)
  }, error = function(e) list(error = conditionMessage(e)))
  out$site_id <- site; out$minutes <- as.numeric(difftime(Sys.time(), t0, units = "mins"))
  out
}

#' Fold check rows for one site: helper vs the vendored rerun (every fold, every model) and vs P4.
#' P4 wrote per-fold test RMSEs to out/ for the threshold model only (cutoffs.csv); for Mean and
#' P-NP it wrote the CV mean over test folds and over all folds (metrics.csv), and the full-period
#' RMSE. Those are compared where P4 has the same model form (Part A; Part B secondary sites).
p5_fold_check <- function(x, part, p4_metrics, p4_cutoffs) {
  site <- x$site_id; f <- x$folds
  models <- intersect(P5_PARTS[[part]]$models, c("Mean", "PNP", if (x$inp$moist) "Threshold"))
  has_p4 <- part == "partA" || P4_SITES[[site]]$group == "secondary"
  rows <- bind_rows(lapply(models, function(m) {
    pc <- if (m == "Threshold" && has_p4) p4_cutoffs[p4_cutoffs$site_id == site & p4_cutoffs$fold == "nested CV", ] else NULL
    data.frame(site_id = site, part = part, model = P5_MODEL_LABEL[[m]], level = "fold", year = f$year, n_test = f$n_test,
               test_fold = f$n_test >= FOLD_MIN_DAYS,
               heldout_rmse = f[[paste0("rmse_", m)]], vendored_rerun_rmse = f[[paste0("vend_rmse_", m)]],
               p4_rmse = if (!is.null(pc)) pc$test_rmse[match(f$year, pc$year)] else NA_real_,
               heldout_cutoff = if (m == "Threshold") f$cutoff else NA_real_,
               p4_cutoff = if (!is.null(pc)) pc$cutoff[match(f$year, pc$year)] else NA_real_)
  }))
  lev <- bind_rows(lapply(models, function(m) {
    pm <- if (has_p4) p4_metrics[p4_metrics$site_id == site & p4_metrics$model == P5_MODEL_LABEL[[m]], ] else NULL
    tf <- f$n_test >= FOLD_MIN_DAYS
    data.frame(site_id = site, part = part, model = P5_MODEL_LABEL[[m]],
               level = c("CV mean, test folds", "CV mean, all folds", "full-period RMSE (in sample)"), year = NA_integer_,
               n_test = c(sum(f$n_test[tf]), sum(f$n_test), sum(f$n_test)), test_fold = NA,
               heldout_rmse = c(mean(f[[paste0("rmse_", m)]][tf]), mean(f[[paste0("rmse_", m)]]), x$full_rmse[[m]]),
               vendored_rerun_rmse = c(mean(f[[paste0("vend_rmse_", m)]][tf]), mean(f[[paste0("vend_rmse_", m)]]), x$full_rmse[[m]]),
               p4_rmse = if (!is.null(pm) && nrow(pm)) c(pm$CV_RMSE, pm$vendored_CV_RMSE_all_years, pm$RMSE) else NA_real_,
               heldout_cutoff = NA_real_, p4_cutoff = NA_real_)
  }))
  bind_rows(rows, lev) |>
    mutate(diff_vs_vendored_rerun = heldout_rmse - vendored_rerun_rmse, diff_vs_p4 = heldout_rmse - p4_rmse,
           cutoff_diff_vs_p4 = heldout_cutoff - p4_cutoff,
           p4_comparison = if (has_p4) "P4 primary, same model form" else
             "none: no P4 precip-only run at this site (P4 used the moisture form here)",
           pass = (abs(diff_vs_vendored_rerun) <= P5_FOLD_TOL) %in% TRUE &
                  (is.na(p4_rmse) | (abs(diff_vs_p4) <= P5_FOLD_TOL) %in% TRUE) &
                  (is.na(p4_cutoff) | (abs(cutoff_diff_vs_p4) < 1e-9) %in% TRUE))
}
