## R/19_p6_fits.R — P6 sections 3-4 (fits): every run form, both modes, every anchor set, at the
## four core sites; full-period (in-sample) fits and leave-one-year-out held-out predictions.
##
## Usage (project root):  Rscript R/19_p6_fits.R
## Input: data/processed/p6/p6_inputs_<SITE>.rds (R/18).
## Modes: "single" (one fit on all training days) and "P-NP" (separate fits on pulse and
##   non-pulse days, P4/P5 P_F pulse labels; prediction switches by day), as the P5 P-NP model.
## Folds: every year of the site's fitted days is held out in turn and the form refitted on all
##   other years (as the vendored P5 loops); test folds are the P5 test years (>= 90 P5 fitted
##   days; the P5 test_fold flag). Fits: box-constrained least squares (R/p6_engine.R), a in
##   [0, 1], Rb >= 0; DALEC theta in [0, 0.2], CBALANCE Q10 in [1, exp(2)] by profile least
##   squares (81-point grid, then optimize()). Deterministic (no random starts).
## Driver variants: "hh" (half-hourly scalars averaged to daily; primary) at every site and set;
##   "daily" (scalars from daily mean drivers) at US-Wkg, A1 only (sensitivity).
## DALEC has no moisture term: run once per site, anchor set "none".
##
## Outputs:
##   data/processed/p6/p6_pred_<SITE>.csv (daily in-sample and held-out predictions; gitignored)
##   out/P6_lsm/params.csv (full-period fits), fold_rmse.csv (per fold), fit_problems.csv,
##   session_info_19.txt, each with .meta.json; unknown-log rows (script key "R/19_p6_fits.R").

source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
source("R/p6_engine.R")
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
run_time <- Sys.time()
SCRIPT <- "R/19_p6_fits.R"

variants_for <- function(inp) {
  v <- list()
  for (set in inp$anchors$anchor_set) {
    A <- inp$anchors[inp$anchors$anchor_set == set, ]
    for (fn in names(P6_FORMS)) {
      f <- P6_FORMS[[fn]]
      if (f$struct == "dalec" || (f$psi && !A$curve)) next
      v[[length(v) + 1]] <- list(form = fn, set = set, driver = "hh")
    }
  }
  v[[length(v) + 1]] <- list(form = "DALEC", set = "none", driver = "hh")
  if (!is.null(inp$hh_daily)) {
    for (fn in names(P6_FORMS)) if (P6_FORMS[[fn]]$struct != "dalec") v[[length(v) + 1]] <- list(form = fn, set = "A1", driver = "daily")
    v[[length(v) + 1]] <- list(form = "DALEC", set = "none", driver = "daily")
  }
  v
}

run_variant <- function(inp, v) {
  f <- P6_FORMS[[v$form]]; days <- inp$days
  d <- data.frame(y = days$y, gpp = days$gpp)
  hh <- NULL
  if (f$struct %in% c("dalec", "q10fit")) {
    hh <- if (v$driver == "hh") inp$hh else inp$hh_daily
  } else {
    d$S <- days[[paste0(if (v$driver == "hh") "S_" else "Sdaily_", v$form, "_", v$set)]]
    stopifnot(!anyNA(d$S))
  }
  set_nl <- if (v$set == "none") NULL else v$set
  pulse <- days$pulse; yrs <- days$year; all_i <- seq_len(nrow(days))
  fit_mode <- function(train, mode) {
    if (mode == "single") list(all = p6_fit(f, d, train, hh, set_nl)) else
      list(pulse = p6_fit(f, d, train[pulse[train]], hh, set_nl), nonpulse = p6_fit(f, d, train[!pulse[train]], hh, set_nl))
  }
  predict_mode <- function(fm, j) if (length(fm) == 1) fm$all$pred(j) else ifelse(pulse[j], fm$pulse$pred(j), fm$nonpulse$pred(j))
  out <- list(); par <- list(); folds <- list()
  for (mode in c("single", "P-NP")) {
    full <- fit_mode(all_i, mode)
    pin <- predict_mode(full, all_i)
    pout <- rep(NA_real_, nrow(days)); fold_ab <- character(0)
    for (yr in sort(unique(yrs))) {
      te <- which(yrs == yr); tr <- which(yrs != yr)
      fm <- fit_mode(tr, mode); pout[te] <- predict_mode(fm, te)
      ab <- unique(unlist(lapply(fm, `[[`, "at_bound")))
      folds[[length(folds) + 1]] <- data.frame(mode = mode, year = yr, n_test = length(te), test_fold = all(days$test_fold[te]),
        rmse = sqrt(mean((days$y[te] - pout[te])^2)), at_bound = paste(ab, collapse = " "))
    }
    out[[mode]] <- data.frame(date = days$date, mode = mode, in_pred = pin, out_pred = pout)
    par[[mode]] <- bind_rows(lapply(names(full), function(s) { z <- full[[s]]
      r <- data.frame(mode = mode, subset = c(all = "All", pulse = "Pulse", nonpulse = "NonPulse")[[s]], n_obs = z$n, rss = z$rss,
                      at_bound = paste(z$at_bound, collapse = " "))
      for (p in names(z$coef)) { r[[p]] <- z$coef[[p]]; r[[paste0(p, "_se")]] <- z$se[[p]] }
      r }))
  }
  lab <- function(df) mutate(df, site_id = inp$site, anchor_set = v$set, driver = v$driver, form = v$form, .before = 1)
  list(pred = lab(bind_rows(out)), params = lab(bind_rows(par)), folds = lab(bind_rows(folds)))
}

run_site <- function(site) {
  t0 <- Sys.time()
  res <- tryCatch({
    inp <- readRDS(file.path(P6_DATA_DIR, sprintf("p6_inputs_%s.rds", site)))
    r <- lapply(variants_for(inp), function(v) run_variant(inp, v))
    pred <- bind_rows(lapply(r, `[[`, "pred"))
    readr::write_csv(pred, file.path(P6_DATA_DIR, sprintf("p6_pred_%s.csv", site)), na = "")
    list(params = bind_rows(lapply(r, `[[`, "params")), folds = bind_rows(lapply(r, `[[`, "folds")), n_variants = length(r))
  }, error = function(e) list(error = conditionMessage(e)))
  res$site_id <- site; res$minutes <- as.numeric(difftime(Sys.time(), t0, units = "mins"))
  res
}

res <- parallel::mclapply(P6_SITES, run_site, mc.cores = 4, mc.preschedule = FALSE)
names(res) <- P6_SITES
for (s in P6_SITES) message(sprintf("  %s: %s (%.1f min)", s, if (is.null(res[[s]]$error)) paste(res[[s]]$n_variants, "variants") else paste("ERROR:", res[[s]]$error), res[[s]]$minutes))
ok <- P6_SITES[vapply(res, function(x) is.null(x$error), TRUE)]
params <- bind_rows(lapply(ok, function(s) res[[s]]$params))
folds <- bind_rows(lapply(ok, function(s) res[[s]]$folds))

# Problems: errors; full-period parameters at a bound; folds with a parameter at a bound
prob <- list()
for (s in setdiff(P6_SITES, ok)) prob[[length(prob) + 1]] <- data.frame(site_id = s, anchor_set = "", driver = "", form = "", mode = "",
  problem = "error (site stopped)", detail = res[[s]]$error)
ab <- params[params$at_bound != "", ]
if (nrow(ab)) prob[[length(prob) + 1]] <- ab |> group_by(site_id, anchor_set, driver, form, mode) |>
  summarise(detail = paste(sprintf("%s: %s", subset, at_bound), collapse = "; "), .groups = "drop") |>
  mutate(problem = "parameter at a bound (full-period fit)")
fb <- folds[folds$at_bound != "", ]
if (nrow(fb)) prob[[length(prob) + 1]] <- fb |> group_by(site_id, anchor_set, driver, form, mode) |>
  summarise(detail = sprintf("%d of %d folds (%s)", n(), NA, paste(sort(unique(unlist(strsplit(at_bound, " ")))), collapse = ", ")), .groups = "drop") |>
  mutate(problem = "parameter at a bound in held-out folds")
problems <- bind_rows(prob)
if (nrow(fb)) {   # fill the fold totals
  tot <- folds |> count(site_id, anchor_set, driver, form, mode, name = "n_folds")
  problems <- problems |> left_join(tot, by = c("site_id", "anchor_set", "driver", "form", "mode")) |>
    mutate(detail = ifelse(problem == "parameter at a bound in held-out folds", sub("of NA folds", paste("of", n_folds, "folds"), detail), detail)) |>
    select(-n_folds)
}
if (!nrow(problems)) problems <- data.frame(site_id = character(0), anchor_set = character(0), driver = character(0), form = character(0),
                                            mode = character(0), problem = character(0), detail = character(0))
problems <- relocate(problems, problem, .after = mode)

w <- function(df, f) { p <- file.path(P6_OUT_DIR, f); readr::write_csv(df, p, na = ""); p }
outs <- c(w(params, "params.csv"), w(folds, "fold_rmse.csv"), w(problems, "fit_problems.csv"))
si <- write_session_info(file.path(P6_OUT_DIR, "session_info_19.txt"))
inp_src <- list(p6_inputs = "data/processed/p6/p6_inputs_<SITE>.rds (R/18; gitignored)", engine = "R/p6_engine.R",
  equations = "docs/respiration_equations_by_model.md (sha256 ce5f6c2789f8c13ef1dab427dc797444e176107e777c9d9da4d59876223e03e0)")
nt <- paste0("P6 fits. Box-constrained least squares; a in [0, 1], Rb >= 0, RE25 >= 0, DALEC theta [0, 0.2], CBALANCE Q10 [1, exp(2)]. ",
             "Leave-one-year-out folds over every year; test folds = P5 test years. Sites run: ", length(ok), " of ", length(P6_SITES),
             ". Run minutes: ", paste(sprintf("%s %.1f", P6_SITES, vapply(res, `[[`, 0, "minutes")), collapse = ", "),
             ". Daily predictions in data/processed/p6/ (gitignored).")
for (p in c(outs, si)) write_meta(rel(p), SCRIPT, inp_src, nt, rel(si), run_time)
pb <- problems[problems$problem != "parameter at a bound in held-out folds", ]
log_unknowns(if (nrow(pb)) data.frame(date = format(Sys.Date()), site = pb$site_id,
  item = paste0("P6 ", pb$form, " (", pb$mode, ", anchor set ", pb$anchor_set, ", driver ", pb$driver, "): ", pb$problem),
  question = paste0(pb$detail, ". Reported as is; shapes not refitted (P6 prompt). Accept?"), script = SCRIPT) else
  data.frame(date = character(0), site = character(0), item = character(0), question = character(0), script = character(0)), SCRIPT)
message("Script 19 complete: ", length(ok), " of ", length(P6_SITES), " sites; ", nrow(params), " parameter rows; ", nrow(problems), " problem rows.")
