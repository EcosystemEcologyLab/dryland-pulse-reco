## R/06_temperature.R — P2 step 4: temperature driver per site.
##   Core and sensitivity sites: the shallowest soil temperature TS_F_MDS_1, daily
##     mean of its QC = 0 half-hours, on Rule 3 days only (>= 24 QC = 0, >= 24 present).
##     US-SRG 2017-2024 excluded (Rule 6; config/exclusions.csv). No other depth is
##     substituted; the availability of the next depth (TS_F_MDS_2) in the excluded
##     years is reported, and the substitution question is logged as UNKNOWN.
##   Secondary sites: TA_F (Rule 14), daily mean of all half-hours (gap-filled
##     included), flagged by Rule 3 (>= 24 half-hours with TA_F_QC = 0).
##   Choice recorded in SESSION_LOG: TS uses QC = 0 half-hours only (measured, as for
##     soil moisture under Rule 15); TA uses the consolidated TA_F with its flag.
##
## Run from the project root:  Rscript R/06_temperature.R   (after R/03)
## Inputs : data/processed/qa_daily_<SITE>.csv (R/03), BIFVARINFO_HH, config/exclusions.csv
## Outputs: data/processed/temperature_<SITE>.csv           (daily; gitignored)
##          out/P2_qaqc/temperature_driver_choice.csv       (one row per site)
##          out/P2_qaqc/srg_ts_next_depth_availability.csv  (yearly summary)
##          out/P2_qaqc/session_info_06.txt, each with a .meta.json

source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
run_time <- Sys.time()
SCRIPT <- "R/06_temperature.R"
excl <- utils::read.csv("config/exclusions.csv", stringsAsFactors = FALSE)
excluded <- function(site, var, dates) {
  e <- excl[excl$site_id == site & (excl$variable_regex == "ALL" | vapply(excl$variable_regex, function(r) grepl(r, var), TRUE)), ]
  out <- rep(FALSE, length(dates))
  for (i in seq_len(nrow(e))) out <- out | (dates >= as.Date(e$from_date[i]) & dates <= as.Date(e$to_date[i]))
  out
}

rows <- list(); srg_rows <- NULL; unk <- list()
for (site in SITE_IDS) {
  qa <- readr::read_csv(file.path(PROCESSED_DIR, paste0("qa_daily_", site, ".csv")), show_col_types = FALSE, progress = FALSE)
  vi <- read_varinfo(site)
  if (site %in% MOISTURE_SITES) {
    v <- "TS_F_MDS_1"; depth <- abs(vi$height_m[vi$varname == v][1])
    val <- qa[[paste0(v, "_mean_qc0")]]; flag <- qa[[paste0(v, "_rule3")]]
    basis <- "TS_F_MDS_1 daily mean of QC = 0 half-hours"
  } else {
    v <- "TA_F"; depth <- vi$height_m[vi$varname == v][1]
    val <- qa$TA_F_mean; flag <- qa$TA_F_rule3
    basis <- "TA_F daily mean of all half-hours (Rule 14)"
  }
  ex <- excluded(site, v, qa$date)
  use <- flag & !ex
  d <- data.frame(date = qa$date, temp = ifelse(use, val, NA), temp_variable = v,
                  temp_measured = flag, temp_excluded = ex)
  readr::write_csv(d, file.path(PROCESSED_DIR, paste0("temperature_", site, ".csv")), na = "")
  rows[[site]] <- data.frame(site_id = site, site_group = names(SITE_GROUPS)[vapply(SITE_GROUPS, function(g) site %in% g, TRUE)],
    driver = v, height_or_depth_m = depth, basis = basis, n_days = nrow(qa), n_days_measured = sum(flag, na.rm = TRUE),
    n_days_excluded = sum(ex), n_days_usable = sum(use, na.rm = TRUE),
    period_usable = if (any(use, na.rm = TRUE)) paste(min(qa$date[use %in% TRUE]), "to", max(qa$date[use %in% TRUE])) else NA,
    exclusion = if (any(ex)) paste(unique(excl$reason[excl$site_id == site & (excl$variable_regex == "ALL" | vapply(excl$variable_regex, function(r) grepl(r, v), TRUE))]), collapse = "; ") else "none",
    substitution = "none")
  if (site == "US-SRG") {
    d2 <- abs(vi$height_m[vi$varname == "TS_F_MDS_2"][1])
    srg_rows <- qa |> mutate(year = as.integer(format(date, "%Y"))) |> filter(year >= 2017, year <= 2024) |>
      group_by(year) |> summarise(n_days = n(), TS_F_MDS_1_days_measured = sum(TS_F_MDS_1_rule3, na.rm = TRUE),
        TS_F_MDS_2_days_measured = sum(TS_F_MDS_2_rule3, na.rm = TRUE), .groups = "drop") |>
      mutate(site_id = site, TS_F_MDS_2_depth_m = d2, frac_TS2_measured = round(TS_F_MDS_2_days_measured / n_days, 4)) |>
      relocate(site_id)
    unk[[1]] <- data.frame(date = format(Sys.Date()), site = site, item = "temperature driver 2017-2024",
      question = paste0("TS_F_MDS_1 (4 cm) is excluded 2017-2024 (Rule 6) and no depth was substituted. The next depth, TS_F_MDS_2 (",
                        d2, " m), is measured on ", sum(srg_rows$TS_F_MDS_2_days_measured), " of ", sum(srg_rows$n_days),
                        " days in 2017-2024. TS_F_MDS_1 has no measured day after ", max(qa$date[qa$TS_F_MDS_1_rule3 %in% TRUE]),
                        ", so 2016 and 2025 are also unmeasured outside the Rule 6 window.",
                        " Substitute another depth (or another driver) for those years, or leave them without a temperature driver?"),
      script = SCRIPT)
  }
}
log_unknowns(bind_rows(unk), SCRIPT)
f1 <- file.path(P2_OUT_DIR, "temperature_driver_choice.csv"); readr::write_csv(bind_rows(rows), f1, na = "")
f2 <- file.path(P2_OUT_DIR, "srg_ts_next_depth_availability.csv"); readr::write_csv(srg_rows, f2)
si <- write_session_info(file.path(P2_OUT_DIR, "session_info_06.txt"))
nt <- "Counts and choices only; no daily values. US-SRG 2017-2024 has no temperature driver (Rule 6); substitution logged as UNKNOWN."
for (p in c(f1, f2, si)) write_meta(rel(p), SCRIPT, p2_inputs(list(exclusions = "config/exclusions.csv", qa_daily = "data/processed/qa_daily_<SITE>.csv (R/03; gitignored)")),
                                    nt, "out/P2_qaqc/session_info_06.txt", run_time)
message("Script 06 complete: ", length(SITE_IDS), " sites processed, ", length(unk), " unknown.")
