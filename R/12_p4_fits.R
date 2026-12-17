## R/12_p4_fits.R — P4: fit Mean, P-NP and threshold Reco models at every site for one analysis.
##
## Usage (project root):  Rscript R/12_p4_fits.R <analysis>
##   analysis: primary | a_cut | b_dt | c_measured | d_era   (R/p4_engine.R, P4_ANALYSES)
## Core and sensitivity sites: Mean, P-NP and threshold switch. Secondary sites: Mean and P-NP,
## T = TA_F, a fixed at 0 (Rule 14). All fits by the vendored code (R/vendor/) via the adapter.
## Sites run in parallel (forked R processes; parallel::mclapply); every fit is seeded by the
## vendored code, so results do not depend on the order.
##
## Outputs (out/P4_fits/<analysis>/; summary tables only, no daily values), each with .meta.json:
##   metrics.csv, params.csv, cutoffs.csv, pulse_share.csv, pulse_share_seasons_pooled.csv,
##   inputs.csv, fit_days_by_year.csv (days with each driver and days fitted), fit_problems.csv, session_info_12.txt; for c_measured and d_era also
##   pulse_days_vs_primary.csv (Rule 4: pulse days that differ from the primary, by site and year).
## Fit problems (errors, parameters at a bound, CV years with < 90 fitted days) also go to
## logs/unknown_log.csv (script key "R/12_p4_fits.R <analysis>").

args <- commandArgs(trailingOnly = TRUE)
source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
source("R/fsoil_adapter.R")
source("R/p4_engine.R")
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
ANALYSIS <- if (length(args)) args[1] else stop("Give the analysis: ", paste(names(P4_ANALYSES), collapse = " | "))
if (!ANALYSIS %in% names(P4_ANALYSES)) stop("Unknown analysis ", ANALYSIS)
run_time <- Sys.time()
SCRIPT <- "R/12_p4_fits.R"
OUT <- file.path(P4_OUT_DIR, ANALYSIS); dir.create(OUT, recursive = TRUE, showWarnings = FALSE)

sites <- names(P4_SITES)
if (ANALYSIS == "b_dt") sites <- setdiff(sites, "US-Vcm")                 # Rule 9: no DT at US-Vcm
order_run <- c("US-SRM", "US-Wkg", "US-Whs", "US-SRG", "US-LS1", "US-LS2")  # longest first
sites <- c(intersect(order_run, sites), setdiff(sites, order_run))
invisible(p4_r19_env())                                                    # before forking
message("P4 ", ANALYSIS, ": ", length(sites), " sites")
res <- parallel::mclapply(sites, function(s) p4_fit_site(s, ANALYSIS), mc.cores = 8, mc.preschedule = FALSE)
names(res) <- sites
for (s in sites) message(sprintf("  %s: %s (%.1f min)", s, if (is.null(res[[s]]$error)) "ok" else paste("ERROR:", res[[s]]$error), res[[s]]$minutes))

ok <- sites[vapply(res, function(x) is.null(x$error), TRUE)]
grab <- function(k) bind_rows(lapply(res[ok], `[[`, k))
metrics <- grab("metrics"); params <- grab("params"); cutoffs <- grab("cutoffs")
pulse_share <- grab("pulse_share"); seasons <- grab("season_pooled"); inputs <- grab("inputs"); coverage <- grab("coverage")

# Cutoffs in % VWC where one sensor dominates the index (>= 90% of fitted days from one sensor)
smc <- utils::read.csv(file.path(P2_OUT_DIR, "soil_moisture_choice.csv"), stringsAsFactors = FALSE)
conv <- bind_rows(lapply(intersect(ok, names(P4_SITES)[vapply(P4_SITES, function(z) z$group != "secondary", TRUE)]), function(s) {
  d <- readr::read_csv(file.path(PROCESSED_DIR, paste0("drivers_", s, ".csv")), show_col_types = FALSE)
  sm <- readr::read_csv(file.path(PROCESSED_DIR, paste0("soil_moisture_", s, ".csv")), show_col_types = FALSE)
  wcols <- grep("^W_", names(sm), value = TRUE)
  j <- inner_join(d[d$date %in% res[[s]]$fit_dates, c("date", "sm_index_n_sensors")], sm[, c("date", wcols)], by = "date")
  one <- j[j$sm_index_n_sensors == 1, wcols, drop = FALSE]
  dom <- if (nrow(one)) names(which.max(colSums(!is.na(one)))) else NA
  frac1 <- mean(j$sm_index_n_sensors == 1)
  tw <- smc[smc$site_id == s & smc$variable == "SWC_F_MDS_1", ]
  single_ok <- frac1 >= 0.9 && identical(dom, "W_SWC_F_MDS_1") && is.finite(tw$p01) && is.finite(tw$p99) && s != "US-Wkg"
  data.frame(site_id = s, frac_fit_days_one_sensor = frac1, dominant_sensor = if (single_ok) "tower SWC_F_MDS_1 (5 cm)" else NA,
             p01 = if (single_ok) tw$p01 else NA, p99 = if (single_ok) tw$p99 else NA,
             vwc_note = if (single_ok) "VWC = p01 + cutoff x (p99 - p01), the P2 tower scaling" else
               if (s == "US-Wkg") "two sensors (tower in two regimes, MET); no single-sensor conversion" else "no sensor has >= 90% of fitted days alone; no conversion")
}))
if (!is.null(cutoffs) && nrow(cutoffs)) cutoffs <- cutoffs |> left_join(conv, by = "site_id") |>
  mutate(cutoff_vwc_pct = ifelse(is.na(p01), NA_real_, p01 + cutoff * (p99 - p01)), .after = cutoff)

# Fit problems
prob <- list()
for (s in sites) {
  x <- res[[s]]
  if (!is.null(x$error)) { prob[[length(prob) + 1]] <- data.frame(site_id = s, problem = "fit error (site not reported)", detail = x$error); next }
  ab <- x$params[!is.na(x$params$at_bound) & x$params$at_bound != "", ]
  if (nrow(ab)) prob[[length(prob) + 1]] <- data.frame(site_id = s, problem = "parameter at a bound",
    detail = paste(sprintf("%s %s: %s", ab$analysis_model, ab$model, ab$at_bound), collapse = "; "))
  cv <- x$coverage[!x$coverage$test_fold, ]
  if (nrow(cv)) {
    why <- apply(cv, 1, function(r) { k <- c("RECO", "GPP", "temperature", "moisture_index")
      k <- k[!is.na(r[k]) & as.integer(r[k]) < as.integer(r["days"])]
      paste0(r["year"], ": ", as.integer(r["fitted"]), " fitted of ", as.integer(r["days"]), " days (days present: ",
             paste(sprintf("%s %d", k, as.integer(r[k])), collapse = ", "), ")") })
    prob[[length(prob) + 1]] <- data.frame(site_id = s, problem = "site-year with < 90 fitted days (not a CV test fold; any fitted days stay in training)",
                                           detail = paste(why, collapse = "; "))
  }
  w <- unique(x$warnings); w <- w[!grepl("built under R version|parameter\\(s\\) at a bound", w)]
  if (length(w)) prob[[length(prob) + 1]] <- data.frame(site_id = s, problem = "warning from the vendored code", detail = paste(w, collapse = " | "))
}
problems <- bind_rows(prob)
if (is.null(problems) || !nrow(problems)) problems <- data.frame(site_id = character(0), problem = character(0), detail = character(0))
problems <- mutate(problems, analysis = ANALYSIS, .after = site_id)
# Rule 4: pulse days that differ from the primary (variants c and d)
pdiff <- NULL
if (ANALYSIS %in% c("c_measured", "d_era")) {
  pdiff <- bind_rows(lapply(ok, function(s) {
    pv <- res[[s]]$pulse_days
    pp <- p4_site_input(s, "primary")$ys1 |> transmute(date, pulse_primary = max_pulse_duration > 0)
    j <- inner_join(pp, pv, by = "date") |> mutate(year = as.integer(format(date, "%Y")))
    f <- function(g) summarise(g, n_days = n(), pulse_days_primary = sum(pulse_primary), pulse_days_variant = sum(pulse),
                               days_differ = sum(pulse_primary != pulse), primary_only = sum(pulse_primary & !pulse),
                               variant_only = sum(!pulse_primary & pulse), .groups = "drop")
    bind_rows(j |> group_by(year) |> f() |> mutate(year = as.character(year)), j |> f() |> mutate(year = "all"))  |>
      mutate(site_id = s, analysis = ANALYSIS, rain_variant = P4_ANALYSES[[ANALYSIS]]$rain, .before = 1)
  }))
}

w <- function(df, f) { p <- file.path(OUT, f); readr::write_csv(df, p, na = ""); p }
outs <- c(w(metrics, "metrics.csv"), w(params, "params.csv"), w(if (is.null(cutoffs)) data.frame() else cutoffs, "cutoffs.csv"),
          w(pulse_share, "pulse_share.csv"), w(coverage, "fit_days_by_year.csv"), w(seasons, "pulse_share_seasons_pooled.csv"), w(inputs, "inputs.csv"),
          w(problems, "fit_problems.csv"), if (!is.null(pdiff)) w(pdiff, "pulse_days_vs_primary.csv"))
si <- write_session_info(file.path(OUT, "session_info_12.txt"))
inp <- c(p2_inputs(), list(drivers = "data/processed/drivers_<SITE>.csv (P2, rebuilt in P3; gitignored)",
                           vendored = "R/vendor/ via R/fsoil_adapter.R and R/p4_engine.R",
                           frozen_fsoil_for_r19_functions = paste0("years_sum1_DM.csv (sha256 ", FSOIL_YS1_SHA256, "), only to load R/19's functions")))
nt <- paste0(P4_ANALYSES[[ANALYSIS]]$label, ". Summary tables only. CV: vendored leave-one-year-out folds with >= 90 fitted test days. ",
             "Sites run: ", length(ok), " of ", length(sites), ". Run minutes by site: ",
             paste(sprintf("%s %.1f", sites, vapply(res, `[[`, 0, "minutes")), collapse = ", "), ".")
for (p in c(outs, si)) write_meta(rel(p), paste(SCRIPT, ANALYSIS), inp, nt, rel(si), run_time)
# unknown log last, so the .meta.json files describe the tree before this script touched a tracked file
log_unknowns(if (nrow(problems)) data.frame(date = format(Sys.Date()), site = problems$site_id,
  item = paste0("P4 ", ANALYSIS, ": ", problems$problem),
  question = paste0(problems$detail, ". Reported as is (bounds unchanged, site kept; P4 prompt item 6). Accept, or change the setup?"),
  script = paste(SCRIPT, ANALYSIS)) else
  data.frame(date = character(0), site = character(0), item = character(0), question = character(0), script = character(0)), paste(SCRIPT, ANALYSIS))

message("Script 12 (", ANALYSIS, ") complete: ", length(ok), " of ", length(sites), " sites; ", nrow(problems), " fit problems logged.")
