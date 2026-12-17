## R/07_drivers.R — P2 step 5: one daily driver file per site, for P3 and P4.
##
## Columns of data/processed/drivers_<SITE>.csv (gitignored; daily values):
##   date, year
##   RECO_<NT|DT>_<VUT|CUT>, GPP_<NT|DT>_<VUT|CUT>   daily mean of HH *_REF, converted to
##       umol m-2 s-1 by to_umol_m2_s() (R/units.R) using the BIFVARINFO_HH unit
##   <same>_qc50       >= 24 QC = 0 half-hours of NEE for the same u* method (NA where
##                     that NEE QC does not exist: US-Whs VUT). INFORMATIONAL ONLY: Rule 3
##                     (amended 2026-12-16 afternoon) suspends the 50% rule for RECO, GPP
##                     and rain; all days are used. Kept for a later sensitivity test.
##   P_F, P_ERA, P_measured (P_F summed over QC = 0 half-hours), P_F_qc50 (informational,
##       as above)
##   temp, temp_variable, temp_measured, temp_excluded      (R/06)
##   sm_index, sm_index_n_sensors, sm_index_ref             (R/05; core and sensitivity sites)
##   H_frozen, H_frozen_ref                                  (US-Wkg only)
## Rows: US-Wkg 2025 dropped (Rule 12; logged by R/04).
## Also: the u* method of Analysis A and B per site (Rule 7) and the partitioning
##   available (Rule 9), and a unit cross-check of the daily means against the FLUXNET
##   DD files (gC m-2 d-1 converted by the same function).
##
## Run from the project root:  Rscript R/07_drivers.R   (after R/03, R/05, R/06)
## Outputs: data/processed/drivers_<SITE>.csv
##          out/P2_qaqc/ustar_method_by_analysis.csv
##          out/P2_qaqc/driver_file_summary.csv     (columns, rows, non-missing counts)
##          out/P2_qaqc/unit_check_dd_vs_hh.csv     (agreement statistics only)
##          out/P2_qaqc/session_info_07.txt, each with a .meta.json

source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
source("R/units.R")
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
run_time <- Sys.time()
SCRIPT <- "R/07_drivers.R"
excl <- utils::read.csv("config/exclusions.csv", stringsAsFactors = FALSE)
drop_all <- excl[excl$variable_regex == "ALL", ]

fluxes <- as.vector(outer(c("RECO_NT", "RECO_DT", "GPP_NT", "GPP_DT"), c("VUT", "CUT"), paste, sep = "_"))
um <- list(); summ <- list(); uchk <- list()
for (site in SITE_IDS) {
  qa <- readr::read_csv(file.path(PROCESSED_DIR, paste0("qa_daily_", site, ".csv")), show_col_types = FALSE, progress = FALSE)
  vi <- read_varinfo(site)
  out <- data.frame(date = qa$date, year = qa$year)
  for (f in fluxes) {
    v <- paste0(f, "_REF")
    if (paste0(v, "_mean") %in% names(qa)) {
      unit <- vi$unit[vi$varname == v][1]
      out[[f]] <- to_umol_m2_s(qa[[paste0(v, "_mean")]], unit)
      out[[paste0(f, "_qc50")]] <- qa[[paste0(v, "_qc50")]]
    } else { out[[f]] <- NA_real_; out[[paste0(f, "_qc50")]] <- NA }
  }
  out$P_F <- qa$P_F_sum; out$P_ERA <- qa$P_ERA_sum; out$P_measured <- qa$P_F_measured_sum
  out$P_F_qc50 <- qa$P_F_qc50
  tp <- readr::read_csv(file.path(PROCESSED_DIR, paste0("temperature_", site, ".csv")), show_col_types = FALSE, progress = FALSE)
  out <- left_join(out, tp, by = "date")
  if (site %in% MOISTURE_SITES) {
    sm <- readr::read_csv(file.path(PROCESSED_DIR, paste0("soil_moisture_", site, ".csv")), show_col_types = FALSE, progress = FALSE)
    keep <- intersect(c("date", "sm_index", "sm_index_n_sensors", "sm_index_ref", "H_frozen", "H_frozen_ref"), names(sm))
    out <- left_join(out, sm[, keep], by = "date")
  }
  for (i in seq_len(nrow(drop_all))) if (drop_all$site_id[i] == site)
    out <- out[!(out$date >= as.Date(drop_all$from_date[i]) & out$date <= as.Date(drop_all$to_date[i])), ]
  readr::write_csv(out, file.path(PROCESSED_DIR, paste0("drivers_", site, ".csv")), na = "")

  has_vut <- any(!is.na(out$RECO_NT_VUT_qc50))
  has_dt <- any(!is.na(out$RECO_DT_VUT)) || any(!is.na(out$RECO_DT_CUT))
  um[[site]] <- data.frame(site_id = site,
    analysis_A_ustar = if (site == "US-Whs") "CUT" else "VUT",
    analysis_A_note = if (site == "US-Whs") "per-site fallback to CUT (Rule 7): no NEE_VUT_* in the product, so no VUT QC" else "VUT",
    analysis_B_ustar = "CUT", vut_nee_qc_available = has_vut,
    partitioning = if (has_dt) "NT and DT" else "NT only (no DT in the product; Rule 9)")
  nn <- vapply(out, function(z) sum(!is.na(z)), 0)
  summ[[site]] <- data.frame(site_id = site, n_rows = nrow(out), first_date = min(out$date), last_date = max(out$date),
                             column = names(nn), n_non_missing = unname(nn))
  # Unit cross-check: HH daily mean (umol m-2 s-1) vs DD (gC m-2 d-1) converted
  ddf <- site_file(site, "FLUXMET", "DD")
  b <- utils::read.csv(site_file(site, "BIFVARINFO", "DD"), stringsAsFactors = FALSE, colClasses = "character")
  vi_dd <- b[b$VARIABLE_GROUP == "GRP_VAR_INFO", ]
  unit_dd <- function(v) { g <- vi_dd$GROUP_ID[vi_dd$VARIABLE == "VAR_INFO_VARNAME" & vi_dd$DATAVALUE == v][1]
                           vi_dd$DATAVALUE[vi_dd$GROUP_ID == g & vi_dd$VARIABLE == "VAR_INFO_UNIT"][1] }
  dd_hdr <- strsplit(readLines(ddf, n = 1), ",", fixed = TRUE)[[1]]
  for (f in c("RECO_NT_CUT", "GPP_NT_CUT")) {
    v <- paste0(f, "_REF"); if (!v %in% dd_hdr) next
    dd <- readr::read_csv(ddf, col_select = dplyr::all_of(c("TIMESTAMP", v)), col_types = readr::cols(TIMESTAMP = "c", .default = "d"),
                          na = c("-9999", "NA", ""), show_col_types = FALSE, progress = FALSE)
    dd$date <- as.Date(dd$TIMESTAMP, "%Y%m%d")
    j <- inner_join(out[, c("date", f)], data.frame(date = dd$date, dd = to_umol_m2_s(dd[[v]], unit_dd(v))), by = "date")
    dif <- j[[f]] - j$dd
    uchk[[paste(site, f)]] <- data.frame(site_id = site, variable = v, hh_unit = vi$unit[vi$varname == v][1], dd_unit = unit_dd(v),
      n_days = sum(is.finite(dif)), median_abs_diff_umol = stats::median(abs(dif), na.rm = TRUE),
      max_abs_diff_umol = max(abs(dif), na.rm = TRUE), frac_within_0.001 = mean(abs(dif) <= 1e-3, na.rm = TRUE))
  }
  message(site, ": ", nrow(out), " days; Analysis A ", um[[site]]$analysis_A_ustar, "; ", um[[site]]$partitioning)
}
uc <- bind_rows(uchk)
bad <- uc[uc$frac_within_0.001 < 0.99, ]
log_unknowns(if (nrow(bad)) data.frame(date = format(Sys.Date()), site = bad$site_id, item = paste0(bad$variable, " DD vs HH"),
  question = sprintf(paste("The FLUXNET DD value differs from the mean of the HH values by more than 0.001 umol m-2 s-1 on %.0f%% of days",
    "(median |diff| %.4f, max %.3f umol m-2 s-1). Not a unit factor: RECO agrees to ~1e-5 at most sites. Drivers use the HH mean;",
    "is the DD product computed differently (e.g. negative GPP handling, day coverage)?"),
    100 * (1 - bad$frac_within_0.001), bad$median_abs_diff_umol, bad$max_abs_diff_umol), script = SCRIPT) else
  data.frame(date = character(0), site = character(0), item = character(0), question = character(0), script = character(0)), SCRIPT)
rnd <- function(df) mutate(df, across(where(is.double), ~ signif(.x, 5)))
f1 <- file.path(P2_OUT_DIR, "ustar_method_by_analysis.csv"); readr::write_csv(bind_rows(um), f1)
f2 <- file.path(P2_OUT_DIR, "driver_file_summary.csv"); readr::write_csv(bind_rows(summ), f2)
f3 <- file.path(P2_OUT_DIR, "unit_check_dd_vs_hh.csv"); readr::write_csv(rnd(uc), f3)
si <- write_session_info(file.path(P2_OUT_DIR, "session_info_07.txt"))
nt <- paste("Metadata and agreement statistics only; the daily driver files are in data/processed/ (gitignored).",
            "Fluxes: daily mean of HH *_REF converted with to_umol_m2_s() (R/units.R; tests/test_unit_conversion.R).",
            "US-Wkg 2025 rows dropped (Rule 12).",
            "Rule 3 amended 2026-12-16 (afternoon): RECO, GPP and rain use all days; their *_qc50 flags are informational only.")
for (p in c(f1, f2, f3, si)) write_meta(rel(p), SCRIPT, p2_inputs(list(daily_inputs = "data/processed/qa_daily_, temperature_, soil_moisture_<SITE>.csv (gitignored)",
                                        dd_files = "data/extracted/<product>/ FLUXMET_DD and BIFVARINFO_DD (unit check only)")),
                                        nt, "out/P2_qaqc/session_info_07.txt", run_time)
message("Script 07 complete: ", length(SITE_IDS), " driver files written, 0 excluded here, ", nrow(bad), " unknown.")
