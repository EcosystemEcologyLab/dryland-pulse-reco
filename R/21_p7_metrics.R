## R/21_p7_metrics.R — P7 items 1-4: P5 P-NP fold parameters, bias by day class, the contrast D,
## the year bootstrap and the pre-registered criteria.
##
## Usage (project root):  Rscript R/21_p7_metrics.R
## Criteria and operational definitions: out/P7_hypothesis/README.md, section 2 (committed before
## this script was written or run). Nothing is refitted except item 3.
##
## Item 3 (P2 parameters): P5 saved no fold parameters, so the P5 Part A P-NP loop is rerun:
##   the vendored 07b run on the P4 primary input (p4_site_input; the same io as p4_run_models), then
##   the p5_heldout_pnp loop (same expressions, fits, seeds and order), keeping fit_params_row of
##   every fold's All, NonPulse and Pulse fits. Checks: every fold RMSE (Mean, P-NP) equals P5
##   out/P5_oos/partA/fold_check.csv, every held-out prediction equals the P5 daily file, and the
##   full-period n equals P5 params_full_period.csv, all within 1e-6. A site that fails has no
##   parameters used (P2 not testable there).
## Inputs (read only):
##   data/processed/p5/p5_partA_daily_<SITE>.csv (P5 held-out and in-sample predictions);
##   data/processed/p6/p6_inputs_<SITE>.rds, p6_pred_<SITE>.csv (P6 days, P6 held-out predictions);
##   out/P5_oos/partA/fold_check.csv (fold cutoffs, fold RMSEs), params_full_period.csv;
##   out/P4_fits/primary/cutoffs.csv (full-period threshold cutoff, for the in-sample sensitivity).
## Outputs (out/P7_hypothesis/, each with .meta.json; summaries only, Rule D2):
##   params_PNP.csv, params_check.csv, bias_by_class.csv, contrast_D.csv, criteria.csv,
##   session_info_21.txt.

source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
source("R/units.R")
source("R/fsoil_adapter.R")
source("R/p4_engine.R")
source("R/p5_engine.R")
source("R/p6_engine.R")
suppressPackageStartupMessages({ library(tidyr) })
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
run_time <- Sys.time()
SCRIPT <- "R/21_p7_metrics.R"
P7_OUT <- file.path(PROJECT_ROOT, "out", "P7_hypothesis"); dir.create(P7_OUT, recursive = TRUE, showWarnings = FALSE)
BOOT_SEED <- 20261217L; BOOT_N <- 2000L            # P5 (R/17_p5_reports.R)
G_PER_DAY <- SECONDS_PER_DAY * 1e-6 * G_PER_MOL_C   # g C m-2 per (umol m-2 s-1 x 1 day)
MIN_PULSE_DAYS <- 10L; MIN_YEARS <- 3L; TOL <- 1e-6
SEASONS <- c("Winter", "Spring", "Summer")
P5_LAB <- c(Mean = "P5 Mean", PNP = "P5 P-NP", Threshold = "P5 Threshold")
SITES <- P5_CORE

# ---- Item 3: P5 P-NP fold parameters (rerun of the P5 loop) ----------------------------------
p7_pnp_params <- function(site) {
  t0 <- Sys.time()
  out <- tryCatch({
    inp <- p4_site_input(site, "primary")
    io <- list("out/derived/years_sum1_DM.csv" = temp_csv(inp$ys1),
               "out/derived/reco_moisture_index_scaling.csv" = temp_csv(data.frame(sensor = "index", regime = "all", n_days = NA,
                                                                                    p01 = NA, p99 = NA, H_ref = inp$x_ref)))
    e <- run_vendored("fsoil_07b_pnp_RECO.R", io, quiet = TRUE)
    d_fit <- e$d_fit
    pr <- function(fit, m) e$fit_params_row(fit, m, e$RECO_LOWER, e$RECO_UPPER)
    full <- bind_rows(pr(e$m_all, "All"), pr(e$m_np, "NonPulse"), pr(e$m_p, "Pulse")) |> mutate(fold = "full period")
    res <- lapply(sort(unique(d_fit$year)), function(yr) {     # p5_heldout_pnp, same expressions and order
      tr <- d_fit[d_fit$year != yr, ]; te <- d_fit[d_fit$year == yr, ]
      fa <- e$fit_reco(tr); fn <- e$fit_reco(tr[tr$max_pulse_duration == 0, ]); fp <- e$fit_reco(tr[tr$max_pulse_duration > 0, ])
      pm <- e$reco_predict(stats::coef(fa), te)
      pp <- ifelse(te$max_pulse_duration > 0, e$reco_predict(stats::coef(fp), te), e$reco_predict(stats::coef(fn), te))
      list(fold = data.frame(year = yr, n_test = nrow(te), rmse_Mean = e$rmse(te$meanRECO, pm), rmse_PNP = e$rmse(te$meanRECO, pp)),
           pred = data.frame(date = as.Date(te$date), Mean = pm, PNP = pp),
           params = bind_rows(pr(fa, "All"), pr(fn, "NonPulse"), pr(fp, "Pulse")) |> mutate(fold = as.character(yr)))
    })
    list(params = bind_rows(full, bind_rows(lapply(res, `[[`, "params"))),
         folds = bind_rows(lapply(res, `[[`, "fold")), pred = bind_rows(lapply(res, `[[`, "pred")),
         H = data.frame(date = as.Date(d_fit$date), H = d_fit$H))
  }, error = function(err) list(error = conditionMessage(err)))
  out$site_id <- site; out$minutes <- as.numeric(difftime(Sys.time(), t0, units = "mins"))
  out
}
message("P7 item 3: rerunning the P5 P-NP loop at ", length(SITES), " sites")
pres <- parallel::mclapply(SITES, p7_pnp_params, mc.cores = 4, mc.preschedule = FALSE)
names(pres) <- SITES
for (s in SITES) message(sprintf("  %s: %s (%.1f min)", s, if (is.null(pres[[s]]$error)) "ok" else paste("ERROR:", pres[[s]]$error), pres[[s]]$minutes))

p5_fc <- utils::read.csv(file.path(P5_OUT_DIR, "partA", "fold_check.csv"), stringsAsFactors = FALSE)
p5_par <- utils::read.csv(file.path(P5_OUT_DIR, "partA", "params_full_period.csv"), stringsAsFactors = FALSE)
p5_daily <- lapply(stats::setNames(SITES, SITES), function(s)
  readr::read_csv(file.path(P5_PRED_DIR, sprintf("p5_partA_daily_%s.csv", s)), show_col_types = FALSE) |> mutate(date = as.Date(date)))
pcheck <- bind_rows(lapply(SITES, function(s) {
  x <- pres[[s]]
  if (!is.null(x$error)) return(data.frame(site_id = s, check = "rerun", item = "error", value_p7 = NA, value_p5 = NA, abs_diff = NA, pass = FALSE))
  fc <- p5_fc[p5_fc$site_id == s & p5_fc$level == "fold", ]
  r1 <- bind_rows(lapply(c(Mean = "Mean", PNP = "P-NP switch"), function(lab) {
    m <- if (lab == "Mean") "rmse_Mean" else "rmse_PNP"; f <- fc[fc$model == lab, ]
    data.frame(site_id = s, check = paste("fold RMSE,", lab), item = as.character(x$folds$year), value_p7 = x$folds[[m]],
               value_p5 = f$heldout_rmse[match(x$folds$year, f$year)])
  }))
  dd <- p5_daily[[s]]; i <- match(x$pred$date, dd$date)
  r2 <- data.frame(site_id = s, check = c("held-out prediction, Mean (max abs diff)", "held-out prediction, P-NP (max abs diff)"), item = "all days",
                   value_p7 = NA_real_, value_p5 = NA_real_,
                   abs_diff = c(max(abs(x$pred$Mean - dd$out_Mean[i])), max(abs(x$pred$PNP - dd$out_PNP[i]))))
  if (anyNA(i) || nrow(x$pred) != nrow(dd)) r2$abs_diff <- Inf
  fp <- x$params[x$params$fold == "full period", ]
  pp <- p5_par[p5_par$site_id == s & p5_par$analysis_model %in% c("Mean", "P-NP switch"), ]
  r3 <- data.frame(site_id = s, check = "full-period n", item = fp$model, value_p7 = fp$n, value_p5 = pp$n[match(fp$model, pp$model)])
  bind_rows(r1, r2, r3)
})) |> mutate(abs_diff = ifelse(is.na(abs_diff), abs(value_p7 - value_p5), abs_diff), pass = (abs_diff <= TOL) %in% TRUE)
param_ok <- vapply(SITES, function(s) all(pcheck$pass[pcheck$site_id == s]), TRUE)
message("Parameter check: ", paste(sprintf("%s %s", SITES, ifelse(param_ok, "pass", "FAIL")), collapse = ", "))

params_pnp <- bind_rows(lapply(SITES[vapply(pres, function(x) is.null(x$error), TRUE)], function(s) {
  x <- pres[[s]]; ty <- x$folds$year[x$folds$n_test >= FOLD_MIN_DAYS]
  x$params |> transmute(site_id = s, fold, test_year = fold %in% as.character(ty), n_test_days = x$folds$n_test[match(fold, x$folds$year)],
                        subset = model, n_obs, Fref, a, b4, n, gpp_indep_frac = n / (1 + n), n_se, at_bound,
                        passed_p5_check = param_ok[[s]])
}))

# ---- Daily tables (test years only; held in memory, never written) ---------------------------
season_of <- function(date) as.character(p4_season(lubridate::yday(date)))
p4cut <- utils::read.csv(file.path(P4_OUT_DIR, "primary", "cutoffs.csv"), stringsAsFactors = FALSE)
fold_cut <- p5_fc[p5_fc$model == "Threshold switch" & p5_fc$level == "fold", c("site_id", "year", "heldout_cutoff")]
test_years <- lapply(p5_daily, function(d) sort(unique(d$year[d$test_fold])))

long_p5 <- bind_rows(lapply(SITES, function(s) {
  d <- p5_daily[[s]] |> filter(test_fold)
  H <- if (is.null(pres[[s]]$error)) pres[[s]]$H else NULL
  d$H <- if (!is.null(H)) H$H[match(d$date, H$date)] else NA_real_
  cut_in <- p4cut$cutoff[p4cut$site_id == s & p4cut$fold == "full data"]
  fc <- fold_cut[fold_cut$site_id == s, ]
  d$cut_out <- fc$heldout_cutoff[match(d$year, fc$year)]
  bind_rows(lapply(names(P5_LAB), function(m) bind_rows(
    transmute(d, date, year, obs, pulse, pred = .data[[paste0("out_", m)]], pred_type = "held-out", above = H >= cut_out),
    transmute(d, date, year, obs, pulse, pred = .data[[paste0("in_", m)]], pred_type = "in-sample", above = H >= cut_in)) |>
      mutate(model = P5_LAB[[m]])))  |>
    mutate(site_id = s, day_set = "P5 days", mode = "P5", anchor_set = "P5", driver = "P5")
}))
p6_in <- lapply(stats::setNames(SITES, SITES), function(s) readRDS(file.path(P6_DATA_DIR, sprintf("p6_inputs_%s.rds", s))))
long_p6 <- bind_rows(lapply(SITES, function(s) {
  days <- p6_in[[s]]$days |> transmute(date = as.Date(date), year = as.integer(year), obs = y, pulse, test_fold)
  p6 <- readr::read_csv(file.path(P6_DATA_DIR, sprintf("p6_pred_%s.csv", s)), show_col_types = FALSE) |>
    transmute(date = as.Date(date), model = form, mode, anchor_set, driver, pred = out_pred)
  p5 <- bind_rows(lapply(names(P5_LAB), function(m) transmute(p6_in[[s]]$days, date = as.Date(date), model = P5_LAB[[m]], mode = "P5",
                                                                  anchor_set = "P5", driver = "P5", pred = .data[[paste0("out_", m)]])))
  bind_rows(p6, p5) |> inner_join(filter(days, test_fold), by = "date") |> select(-test_fold) |>
    mutate(site_id = s, day_set = "P6 days", pred_type = "held-out", above = NA)
}))
stopifnot(!anyNA(long_p5$pred), !anyNA(long_p6$pred), !anyNA(long_p6$obs))
stopifnot(all(vapply(SITES, function(s) all(unique(long_p6$year[long_p6$site_id == s]) %in% test_years[[s]]), TRUE)))

# ---- Item 1: cells (site, variant, year, season or whole year, class) -------------------------
VKEY <- c("site_id", "day_set", "scheme", "model", "mode", "anchor_set", "driver", "pred_type")
classed <- bind_rows(
  bind_rows(long_p5, long_p6) |> mutate(scheme = "rain pulse", class = ifelse(pulse, "pulse", "non-pulse")),
  long_p5 |> filter(!is.na(above)) |> mutate(scheme = "threshold class", class = ifelse(above, "above cutoff", "below cutoff")))
classed$season <- season_of(classed$date)
rm(long_p6); invisible(gc())
cellsum <- function(df, season_col) df |> mutate(season = season_col) |>
  group_by(across(all_of(c(VKEY, "year", "season", "class")))) |>
  summarise(n_days = n(), obs_sum = sum(obs), pred_sum = sum(pred), .groups = "drop")
cells <- bind_rows(cellsum(classed, classed$season), cellsum(classed, "Year"),
                   cellsum(mutate(classed, class = "all"), "Year")) |>
  mutate(B = ifelse(obs_sum > 0, pred_sum / obs_sum - 1, NA_real_),
         mean_resid_gC_m2_d = (pred_sum - obs_sum) / n_days * G_PER_DAY,
         sum_resid_gC_m2 = (pred_sum - obs_sum) * G_PER_DAY,
         obs_gC_m2 = obs_sum * G_PER_DAY, pred_gC_m2 = pred_sum * G_PER_DAY)
rm(classed); invisible(gc())
HI <- c("rain pulse" = "pulse", "threshold class" = "above cutoff")
LO <- c("rain pulse" = "non-pulse", "threshold class" = "below cutoff")

# ---- D per test year: whole year, per season, season-weighted ---------------------------------
wide <- cells |> filter(class != "all") |>
  mutate(side = ifelse(class == HI[scheme], "hi", "lo")) |>
  select(all_of(c(VKEY, "year", "season", "side")), n_days, B, sum_resid_gC_m2, obs_sum) |>
  pivot_wider(names_from = side, values_from = c(n_days, B, sum_resid_gC_m2, obs_sum)) |>
  mutate(n_days_hi = coalesce(n_days_hi, 0L), n_days_lo = coalesce(n_days_lo, 0L),
         D = B_hi - B_lo,
         kept = ifelse(season == "Year", !is.na(D), n_days_hi >= MIN_PULSE_DAYS & n_days_lo >= 1 & !is.na(D)),
         drop_reason = case_when(season == "Year" ~ NA_character_, kept ~ NA_character_,
                                 n_days_hi < MIN_PULSE_DAYS ~ sprintf("fewer than %d %s days", MIN_PULSE_DAYS, "pulse/above"),
                                 n_days_lo < 1 ~ "no non-pulse/below days", TRUE ~ "B undefined (observed sum <= 0)"))
wts <- cells |> filter(class == HI[scheme], season %in% SEASONS) |>
  group_by(across(all_of(c(VKEY, "season")))) |> summarise(obs_hi = sum(obs_sum), .groups = "drop") |>
  group_by(across(all_of(VKEY))) |> mutate(w = obs_hi / sum(obs_hi)) |> ungroup() |> select(-obs_hi)
yr <- wide |> filter(season %in% SEASONS) |> left_join(wts, by = c(VKEY, "season")) |>
  group_by(across(all_of(c(VKEY, "year")))) |>
  summarise(D_season_weighted = if (any(kept)) sum((w * D)[kept]) / sum(w[kept]) else NA_real_,
            n_seasons_kept = sum(kept), n_seasons_dropped = sum(!kept), .groups = "drop")
for (s in SEASONS) yr <- yr |> left_join(wide |> filter(season == s) |> transmute(across(all_of(c(VKEY, "year"))), !!paste0("D_", s) := ifelse(kept, D, NA_real_)),
                                         by = c(VKEY, "year"))
yr <- yr |> left_join(wide |> filter(season == "Year") |>
                        transmute(across(all_of(c(VKEY, "year"))), D_year = D, B_pulse = B_hi, B_nonpulse = B_lo,
                                  sum_resid_pulse_gC_m2 = sum_resid_gC_m2_hi, n_pulse_days = n_days_hi), by = c(VKEY, "year")) |>
  left_join(cells |> filter(class == "all", season == "Year") |> select(all_of(c(VKEY, "year")), sum_resid_all_gC_m2 = sum_resid_gC_m2),
            by = c(VKEY, "year"))
stopifnot(!anyNA(yr$sum_resid_all_gC_m2))

# ---- Item 1: bootstrap (P5 index matrix per site) ---------------------------------------------
idx <- lapply(stats::setNames(SITES, SITES), function(s) {
  k <- length(test_years[[s]]); set.seed(BOOT_SEED); matrix(sample.int(k, k * BOOT_N, replace = TRUE), nrow = BOOT_N)
})
boot_meds <- function(v, I) { M <- matrix(v[I], nrow = nrow(I)); apply(M, 1, function(r) if (all(is.na(r))) NA_real_ else stats::median(r, na.rm = TRUE)) }
ci <- function(b) { b <- b[!is.na(b)]; if (!length(b)) c(NA_real_, NA_real_) else unname(stats::quantile(b, c(0.025, 0.975), type = 7)) }
QTY <- c("D_season_weighted", paste0("D_", SEASONS), "D_year", "B_pulse", "B_nonpulse", "sum_resid_pulse_gC_m2", "sum_resid_all_gC_m2")
aligned <- function(g, s, q) g[[q]][match(test_years[[s]], g$year)]
groups <- yr |> group_by(across(all_of(VKEY))) |> group_split()
message("Bootstrap: ", length(groups), " variant groups x ", length(QTY), " quantities")
cd_list <- vector("list", length(groups)); bootD <- vector("list", length(groups))
for (gi in seq_along(groups)) {
  g <- groups[[gi]]; s <- g$site_id[1]
  rows <- lapply(QTY, function(q) {
    v <- aligned(g, s, q); b <- boot_meds(v, idx[[s]]); cc <- ci(b)
    if (q == "D_season_weighted") bootD[[gi]] <<- list(key = g[1, VKEY], v = v, b = b)
    data.frame(quantity = q, median = if (all(is.na(v))) NA_real_ else stats::median(v, na.rm = TRUE), ci_lo = cc[1], ci_hi = cc[2],
               n_years_defined = sum(!is.na(v)), n_test_years = length(v))
  })
  cd_list[[gi]] <- bind_cols(g[rep(1, length(QTY)), VKEY], bind_rows(rows))
}
contrast <- bind_rows(cd_list)
drops <- wide |> filter(season %in% SEASONS) |> group_by(across(all_of(VKEY))) |>
  summarise(n_season_cells = n(), n_season_cells_dropped = sum(!kept),
            n_dropped_lt10_pulse = sum(grepl("fewer than", drop_reason)), n_dropped_other = sum(!kept & !grepl("fewer than", drop_reason)),
            .groups = "drop")
yr_lt10 <- yr |> group_by(across(all_of(VKEY))) |> summarise(n_years_lt10_pulse_days_whole_year = sum(n_pulse_days < MIN_PULSE_DAYS, na.rm = TRUE), .groups = "drop")
contrast <- contrast |> left_join(drops, by = VKEY) |> left_join(yr_lt10, by = VKEY) |>
  left_join(wts |> mutate(season = paste0("w_", season)) |> pivot_wider(names_from = season, values_from = w), by = VKEY) |>
  mutate(bootstrap_draws = BOOT_N, bootstrap_seed = BOOT_SEED)

# Paired bootstrap helpers on the season-weighted D (same resampled years)
bkey <- bind_rows(lapply(bootD, `[[`, "key"))
getD <- function(...) {
  f <- list(...); i <- which(Reduce(`&`, lapply(names(f), function(n) bkey[[n]] == f[[n]])))
  if (length(i) != 1) stop("getD: ", length(i), " matches for ", paste(names(f), f, collapse = ", "))
  bootD[[i]]
}
absmed <- function(v) if (all(is.na(v))) NA_real_ else abs(stats::median(v, na.rm = TRUE))
paired <- function(a, b, s) {   # |median D_a| - |median D_b|, draw by draw
  I <- idx[[s]]
  da <- apply(matrix(a$v[I], nrow = nrow(I)), 1, absmed); db <- apply(matrix(b$v[I], nrow = nrow(I)), 1, absmed)
  cc <- ci(da - db); c(est = absmed(a$v) - absmed(b$v), lo = cc[1], hi = cc[2])
}
excl0 <- function(lo, hi) !is.na(lo) & !is.na(hi) & (lo > 0 | hi < 0)
incl0 <- function(lo, hi) !is.na(lo) & !is.na(hi) & lo <= 0 & hi >= 0
verdict <- function(testable, met) ifelse(!testable, "not testable", ifelse(met, "met", "not met"))
cq <- function(f, q) { r <- contrast; for (n in names(f)) r <- r[r[[n]] == f[[n]], ]; r <- r[r$quantity == q, ]; stopifnot(nrow(r) == 1); r }

# ---- Item 2: criteria ----------------------------------------------------------------------------
P5H <- list(day_set = "P5 days", scheme = "rain pulse", pred_type = "held-out")
crit <- list()
for (s in SITES) {
  f <- function(m) c(list(site_id = s, model = P5_LAB[[m]]), P5H)
  # P1
  d <- cq(f("Mean"), "D_season_weighted"); b <- cq(f("Mean"), "B_nonpulse")
  t1 <- d$n_years_defined >= MIN_YEARS & b$n_years_defined >= MIN_YEARS
  m1 <- d$median < 0 & excl0(d$ci_lo, d$ci_hi) & abs(b$median) <= 0.05 & b$ci_lo <= 0.05 & b$ci_hi >= -0.05
  crit[[length(crit) + 1]] <- data.frame(prediction = "P1", site_id = s, form = "P5 Mean", anchor_set = "P5", driver = "P5", counted = TRUE,
    D_median = d$median, D_ci_lo = d$ci_lo, D_ci_hi = d$ci_hi, n_years = d$n_years_defined,
    B_nonpulse_median = b$median, B_nonpulse_ci_lo = b$ci_lo, B_nonpulse_ci_hi = b$ci_hi,
    part_a = d$median < 0 & excl0(d$ci_lo, d$ci_hi), part_b = abs(b$median) <= 0.05 & b$ci_lo <= 0.05 & b$ci_hi >= -0.05,
    result = verdict(t1, m1 %in% TRUE))
  # P2
  dp <- cq(f("PNP"), "D_season_weighted"); dm <- d
  pp <- params_pnp[params_pnp$site_id == s & params_pnp$subset %in% c("Pulse", "NonPulse"), ]
  fr <- pp |> select(fold, subset, gpp_indep_frac) |> pivot_wider(names_from = subset, values_from = gpp_indep_frac)
  t2 <- dp$n_years_defined >= MIN_YEARS & dm$n_years_defined >= MIN_YEARS & isTRUE(param_ok[[s]]) & nrow(fr) > 0
  pa <- incl0(dp$ci_lo, dp$ci_hi) & abs(dp$median) < abs(dm$median)
  full_gt <- if (nrow(fr)) fr$Pulse[fr$fold == "full period"] > fr$NonPulse[fr$fold == "full period"] else NA
  folds_gt <- if (nrow(fr)) sum(fr$Pulse[fr$fold != "full period"] > fr$NonPulse[fr$fold != "full period"]) else NA
  nf <- sum(fr$fold != "full period")
  pb <- isTRUE(full_gt) && folds_gt == nf
  crit[[length(crit) + 1]] <- data.frame(prediction = "P2", site_id = s, form = "P5 P-NP", anchor_set = "P5", driver = "P5", counted = TRUE,
    D_median = dp$median, D_ci_lo = dp$ci_lo, D_ci_hi = dp$ci_hi, n_years = dp$n_years_defined, D_ref_median = dm$median,
    frac_pulse_full = if (nrow(fr)) fr$Pulse[fr$fold == "full period"] else NA, frac_nonpulse_full = if (nrow(fr)) fr$NonPulse[fr$fold == "full period"] else NA,
    n_folds_pulse_gt_nonpulse = folds_gt, n_folds = nf, part_a = pa, part_b = pb, result = verdict(t2, pa %in% TRUE & pb))
  # P3
  dt <- cq(f("Threshold"), "D_season_weighted")
  pr3 <- paired(getD(site_id = s, model = P5_LAB[["Threshold"]], day_set = "P5 days", scheme = "rain pulse", pred_type = "held-out"),
                getD(site_id = s, model = P5_LAB[["PNP"]], day_set = "P5 days", scheme = "rain pulse", pred_type = "held-out"), s)
  t3 <- dt$n_years_defined >= MIN_YEARS & dp$n_years_defined >= MIN_YEARS
  crit[[length(crit) + 1]] <- data.frame(prediction = "P3", site_id = s, form = "P5 Threshold", anchor_set = "P5", driver = "P5", counted = TRUE,
    D_median = dt$median, D_ci_lo = dt$ci_lo, D_ci_hi = dt$ci_hi, n_years = dt$n_years_defined, D_ref_median = dp$median,
    diff_median = pr3[["est"]], diff_ci_lo = pr3[["lo"]], diff_ci_hi = pr3[["hi"]],
    part_a = pr3[["est"]] > 0, part_b = excl0(pr3[["lo"]], pr3[["hi"]]), result = verdict(t3, pr3[["est"]] > 0 & excl0(pr3[["lo"]], pr3[["hi"]])))
}
# P4 and P5: P6 forms
forms_tab <- contrast |> filter(day_set == "P6 days", mode %in% c("single", "P-NP"), quantity == "D_season_weighted") |> distinct(site_id, model, anchor_set, driver)
forms_tab$counted <- with(forms_tab, driver == "hh" & ((site_id %in% c("US-Wkg", "US-Whs") & anchor_set %in% c("A1", "A2")) | (model == "DALEC" & anchor_set == "none")))
for (i in seq_len(nrow(forms_tab))) {
  ft <- forms_tab[i, ]; s <- ft$site_id
  base <- list(site_id = s, model = ft$model, anchor_set = ft$anchor_set, driver = ft$driver, day_set = "P6 days", scheme = "rain pulse", pred_type = "held-out")
  ds <- cq(c(base, mode = "single"), "D_season_weighted"); dn <- cq(c(base, mode = "P-NP"), "D_season_weighted")
  t4 <- ds$n_years_defined >= MIN_YEARS
  crit[[length(crit) + 1]] <- data.frame(prediction = "P4", site_id = s, form = ft$model, anchor_set = ft$anchor_set, driver = ft$driver, counted = ft$counted,
    D_median = ds$median, D_ci_lo = ds$ci_lo, D_ci_hi = ds$ci_hi, n_years = ds$n_years_defined,
    part_a = ds$median < 0 & excl0(ds$ci_lo, ds$ci_hi), result = verdict(t4, ds$median < 0 & excl0(ds$ci_lo, ds$ci_hi)))
  bs <- do.call(getD, c(base, mode = "single")); bn <- do.call(getD, c(base, mode = "P-NP"))
  red <- paired(bs, bn, s)
  ys <- yr; for (n in names(base)) ys <- ys[ys[[n]] == base[[n]], ]
  a_s <- ys[ys$mode == "single", ]; a_n <- ys[ys$mode == "P-NP", ]
  a_n <- a_n[match(a_s$year, a_n$year), ]
  d_ann <- stats::median(a_n$sum_resid_all_gC_m2 - a_s$sum_resid_all_gC_m2)
  d_pul <- stats::median(a_n$sum_resid_pulse_gC_m2 - a_s$sum_resid_pulse_gC_m2, na.rm = TRUE)
  t5 <- ds$n_years_defined >= MIN_YEARS & dn$n_years_defined >= MIN_YEARS
  pa <- red[["est"]] > 0 & excl0(red[["lo"]], red[["hi"]]); pb <- abs(d_ann) < abs(d_pul)
  crit[[length(crit) + 1]] <- data.frame(prediction = "P5", site_id = s, form = ft$model, anchor_set = ft$anchor_set, driver = ft$driver, counted = ft$counted,
    D_median = dn$median, D_ci_lo = dn$ci_lo, D_ci_hi = dn$ci_hi, n_years = dn$n_years_defined, D_ref_median = ds$median,
    diff_median = red[["est"]], diff_ci_lo = red[["lo"]], diff_ci_hi = red[["hi"]],
    median_change_annual_resid_gC_m2 = d_ann, median_change_pulse_resid_gC_m2 = d_pul,
    part_a = pa, part_b = pb, result = verdict(t5, pa & pb))
}
criteria <- bind_rows(crit) |>
  mutate(table = ifelse(counted, "counted", "not as published (not counted)"), .after = counted) |>
  relocate(part_a, part_b, result, .after = last_col())
criteria$criterion <- c(P1 = "season-weighted D (P5 Mean) < 0, CI excludes 0; |median B_nonpulse| <= 0.05, CI overlaps +-0.05",
  P2 = "D (P5 P-NP) CI includes 0 and |median D| < P5 Mean's; pulse n/(1+n) > non-pulse in the full-period fit and every fold",
  P3 = "|median D_threshold| - |median D_PNP| > 0, paired CI excludes 0",
  P4 = "season-weighted D (P6 single mode) < 0, CI excludes 0",
  P5 = "|median D_single| - |median D_PNP| > 0, paired CI excludes 0; |median change in annual residual| < |median change in summed pulse-day residual|")[criteria$prediction]
criteria <- relocate(criteria, criterion, .after = prediction)

# ---- Outputs ---------------------------------------------------------------------------------
bias <- cells |> select(all_of(VKEY), year, season, class, n_days, B, mean_resid_gC_m2_d, sum_resid_gC_m2, obs_gC_m2, pred_gC_m2) |>
  rename(form = model) |> arrange(site_id, day_set, scheme, form, mode, anchor_set, driver, pred_type, year, season, class)
w <- function(df, f) { p <- file.path(P7_OUT, f); readr::write_csv(df, p, na = ""); p }
outs <- c(w(params_pnp, "params_PNP.csv"), w(pcheck, "params_check.csv"), w(bias, "bias_by_class.csv"),
          w(rename(contrast, form = model), "contrast_D.csv"), w(criteria, "criteria.csv"))
si <- write_session_info(file.path(P7_OUT, "session_info_21.txt"))
inp_src <- list(p5_daily = "data/processed/p5/p5_partA_daily_<SITE>.csv (gitignored; R/15 partA)",
                p6 = "data/processed/p6/p6_inputs_<SITE>.rds, p6_pred_<SITE>.csv (gitignored; R/18, R/19)",
                p5_tables = "out/P5_oos/partA/fold_check.csv, params_full_period.csv", p4 = "out/P4_fits/primary/cutoffs.csv",
                rerun = "vendored fsoil_07b_pnp_RECO.R via R/fsoil_adapter.R on p4_site_input(site, 'primary')",
                criteria = "out/P7_hypothesis/README.md section 2 (commit 4bb0c66)")
nt <- paste0("P7 metrics. Bootstrap ", BOOT_N, " draws, seed ", BOOT_SEED, ", P5 index matrix per site. Season cells with < ", MIN_PULSE_DAYS,
             " pulse (above-cutoff) days dropped. Not testable if < ", MIN_YEARS, " defined test years. P5 P-NP rerun minutes: ",
             paste(sprintf("%s %.1f", SITES, vapply(pres, `[[`, 0, "minutes")), collapse = ", "),
             ". Parameter check (1e-6): ", paste(sprintf("%s %s", SITES, ifelse(param_ok, "pass", "FAIL")), collapse = ", "), ".")
for (p in c(outs, si)) write_meta(rel(p), SCRIPT, inp_src, nt, rel(si), run_time)

unk <- data.frame(date = format(Sys.Date()), site = "ALL", item = paste("P7:", c(
  "season-weighted D",
  "median |D|",
  "P1 B_nonpulse",
  "P2 parameter part",
  "not testable",
  "A3 at US-Wkg and US-Whs",
  "P4/P5 day set")), question = c(
  "Season-weighted D per test year = sum of w_s D_s over the seasons kept that year, divided by the sum of those w_s (weights renormalised when a season is dropped); w_s from all test years, fixed in the bootstrap. Accept?",
  "'Median |D|' read as |median D| over test years; paired differences computed draw by draw on the same resampled years. Accept?",
  "B_nonpulse in P1 taken as the whole-year non-pulse B (not season-weighted); 'within 0.05' read as |median| <= 0.05 and the CI meeting [-0.05, 0.05]. Accept?",
  "P2 parameter part met only if pulse n/(1+n) > non-pulse in the full-period fit AND in every leave-one-year-out fold (all years, not only test years). Accept?",
  "A criterion is not testable with fewer than 3 test years where the value is defined. Accept?",
  "A3 forms at US-Wkg and US-Whs (not published anchors) and the US-Wkg daily-driver variant are reported with the not-as-published A3 forms and not counted. Accept?",
  "P4/P5 use the P6 days (P5 test years); the P5 models are also scored on the P6 days for comparison only; P1-P3 use the P5 days. Accept?"),
  script = SCRIPT)
ab <- params_pnp |> filter(at_bound != "") |> group_by(site_id) |>
  summarise(detail = paste(sprintf("%s %s: %s", fold, subset, at_bound), collapse = "; "), .groups = "drop")
if (nrow(ab)) unk <- bind_rows(unk, data.frame(date = format(Sys.Date()), site = ab$site_id, item = "P7: P5 P-NP fold parameter at a bound",
  question = paste0(ab$detail, ". Reported as is. Accept?"), script = SCRIPT))
if (any(!param_ok)) unk <- bind_rows(unk, data.frame(date = format(Sys.Date()), site = SITES[!param_ok], item = "P7: P5 P-NP rerun check failed",
  question = "Fold RMSEs, predictions or full-period n differ from P5 by more than 1e-6; P2 not testable there. Investigate?", script = SCRIPT))
log_unknowns(unk, SCRIPT)
message("Script 21 complete: ", nrow(criteria), " criterion rows; ", sum(criteria$result == "met"), " met, ",
        sum(criteria$result == "not met"), " not met, ", sum(criteria$result == "not testable"), " not testable.")
