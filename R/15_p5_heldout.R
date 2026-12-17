## R/15_p5_heldout.R — P5 item 1: leave-one-year-out held-out daily predictions, and the check
## against P4, for one part.
##
## Usage (project root):  Rscript R/15_p5_heldout.R <part>      part: partA | partB
##   partA: US-Wkg, US-Whs, US-SRG, US-SRM; Mean, P-NP and threshold, exactly as P4 primary.
##   partB: all 13 sites; Mean and P-NP, T = TA_F, a fixed at 0, P_F pulses (R/p5_engine.R).
## Each site: the vendored 07 / 07b run as in P4 (full-period fits = in-sample predictions), then
## the same leave-one-year-out loops rerun by R/p5_engine.R to keep the held-out predictions.
## Check (P5 item 1): every fold's held-out test RMSE equals the vendored fold RMSE of the same
## run and, where P4 has the same model form, the P4 value, within 1e-6. A site that fails is
## logged and stopped (no daily file, no further P5 output for it); the others continue.
##
## Outputs:
##   data/processed/p5/p5_<part>_daily_<SITE>.csv  (daily; gitignored, Rule D2): date, year, obs,
##     pulse, test_fold, in_<model>, out_<model> (umol m-2 s-1), for every fitted day.
##   out/P5_oos/<part>/fold_check.csv, params_full_period.csv, fit_problems.csv,
##     session_info_15.txt, each with .meta.json.
## Problems (check failures, errors, parameters at a bound in the full-period fits) also go to
## logs/unknown_log.csv (script key "R/15_p5_heldout.R <part>").

args <- commandArgs(trailingOnly = TRUE)
source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
source("R/fsoil_adapter.R")
source("R/p4_engine.R")
source("R/p5_engine.R")
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
PART <- if (length(args)) args[1] else stop("Give the part: partA | partB")
if (!PART %in% names(P5_PARTS)) stop("Unknown part ", PART)
run_time <- Sys.time()
SCRIPT <- "R/15_p5_heldout.R"
OUT <- file.path(P5_OUT_DIR, PART); dir.create(OUT, recursive = TRUE, showWarnings = FALSE)
dir.create(P5_PRED_DIR, recursive = TRUE, showWarnings = FALSE)

sites <- P5_PARTS[[PART]]$sites
order_run <- c("US-SRM", "US-Wkg", "US-Whs", "US-SRG", "US-LS1", "US-LS2")   # longest first
sites <- c(intersect(order_run, sites), setdiff(sites, order_run))
message("P5 ", PART, ": ", length(sites), " sites")
res <- parallel::mclapply(sites, function(s) p5_fit_site(s, PART), mc.cores = 8, mc.preschedule = FALSE)
names(res) <- sites
for (s in sites) message(sprintf("  %s: %s (%.1f min)", s, if (is.null(res[[s]]$error)) "ok" else paste("ERROR:", res[[s]]$error), res[[s]]$minutes))

p4m <- utils::read.csv(file.path(P4_OUT_DIR, "primary", "metrics.csv"), stringsAsFactors = FALSE)
p4c <- utils::read.csv(file.path(P4_OUT_DIR, "primary", "cutoffs.csv"), stringsAsFactors = FALSE)
ran <- sites[vapply(res, function(x) is.null(x$error), TRUE)]
check <- bind_rows(lapply(ran, function(s) p5_fold_check(res[[s]], PART, p4m, p4c)))
site_pass <- vapply(ran, function(s) all(check$pass[check$site_id == s]), TRUE)
ok <- ran[site_pass]

# Daily held-out and in-sample predictions (gitignored), sites that passed only
for (s in ok) {
  d <- res[[s]]$daily |> mutate(test_fold = year %in% res[[s]]$folds$year[res[[s]]$folds$n_test >= FOLD_MIN_DAYS], .after = pulse)
  readr::write_csv(d, file.path(P5_PRED_DIR, sprintf("p5_%s_daily_%s.csv", PART, s)), na = "")
}
for (s in setdiff(sites, ok)) unlink(file.path(P5_PRED_DIR, sprintf("p5_%s_daily_%s.csv", PART, s)))

# Full-period parameters (in-sample fits)
params <- bind_rows(lapply(ran, function(s) {
  x <- res[[s]]
  p <- mutate(x$params, analysis_model = ifelse(model == "All", "Mean", "P-NP switch"))
  if (!is.null(x$params15)) p <- bind_rows(p, mutate(filter(x$params15, model != "All"), analysis_model = "Threshold switch"))
  p <- p |> mutate(site_id = s, part = PART, .before = 1) |> relocate(analysis_model, .after = part)
  if (!x$inp$moist) p$a_fixed_at_0 <- TRUE
  p
}))

# Problems
prob <- list()
for (s in sites) {
  x <- res[[s]]
  if (!is.null(x$error)) { prob[[length(prob) + 1]] <- data.frame(site_id = s, problem = "error (site stopped)", detail = x$error); next }
  if (!site_pass[[s]]) {
    b <- check[check$site_id == s & !check$pass, ]
    prob[[length(prob) + 1]] <- data.frame(site_id = s, problem = "held-out check failed (site stopped)",
      detail = paste(sprintf("%s %s %s: held-out %.10g, vendored rerun %.10g, P4 %.10g", b$model, b$level, ifelse(is.na(b$year), "", b$year),
                             b$heldout_rmse, b$vendored_rerun_rmse, b$p4_rmse), collapse = "; "))
  }
  ab <- params[params$site_id == s & !is.na(params$at_bound) & params$at_bound != "", ]
  if (nrow(ab)) prob[[length(prob) + 1]] <- data.frame(site_id = s, problem = "parameter at a bound (full-period fit)",
    detail = paste(sprintf("%s %s: %s", ab$analysis_model, ab$model, ab$at_bound), collapse = "; "))
  w <- unique(x$warnings); w <- w[!grepl("built under R version|parameter\\(s\\) at a bound", w)]
  if (length(w)) prob[[length(prob) + 1]] <- data.frame(site_id = s, problem = "warning from the vendored code", detail = paste(w, collapse = " | "))
}
problems <- bind_rows(prob)
if (is.null(problems) || !nrow(problems)) problems <- data.frame(site_id = character(0), problem = character(0), detail = character(0))
problems <- mutate(problems, part = PART, .after = site_id)

w <- function(df, f) { p <- file.path(OUT, f); readr::write_csv(df, p, na = ""); p }
outs <- c(w(check, "fold_check.csv"), w(params, "params_full_period.csv"), w(problems, "fit_problems.csv"))
si <- write_session_info(file.path(OUT, "session_info_15.txt"))
inp <- c(p2_inputs(), list(drivers = "data/processed/drivers_<SITE>.csv (P2, rebuilt in P3; gitignored)",
                           ta_f = if (PART == "partB") "data/processed/qa_daily_<SITE>.csv (TA_F_mean, TA_F_rule3; gitignored)" else NULL,
                           vendored = "R/vendor/ via R/fsoil_adapter.R, R/p4_engine.R and R/p5_engine.R",
                           p4 = "out/P4_fits/primary/metrics.csv, out/P4_fits/primary/cutoffs.csv"))
nt <- paste0(P5_PARTS[[PART]]$label, ". Held-out = leave-one-year-out (P4 folds; test years have >= 90 fitted days). ",
             "Check tolerance ", P5_FOLD_TOL, ". Sites run: ", length(ran), " of ", length(sites), "; passed the check: ", length(ok),
             ". Run minutes by site: ", paste(sprintf("%s %.1f", sites, vapply(res, `[[`, 0, "minutes")), collapse = ", "),
             ". Daily predictions are in data/processed/p5/ (gitignored).")
for (p in c(outs, si)) write_meta(rel(p), paste(SCRIPT, PART), inp, nt, rel(si), run_time)
log_unknowns(if (nrow(problems)) data.frame(date = format(Sys.Date()), site = problems$site_id,
  item = paste0("P5 ", PART, ": ", problems$problem),
  question = paste0(problems$detail, ". Reported as is (bounds unchanged). Accept, or change the setup?"),
  script = paste(SCRIPT, PART)) else
  data.frame(date = character(0), site = character(0), item = character(0), question = character(0), script = character(0)), paste(SCRIPT, PART))

message("Script 15 (", PART, ") complete: ", length(ok), " of ", length(sites), " sites passed the check; ",
        sum(!check$pass), " check rows failed; ", nrow(problems), " problems logged.")
