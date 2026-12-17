## R/03_hh_qa.R — P2 step 1: half-hourly QA table, and Rule 3 measured-day flags.
##
## For every site, day and variable: half-hours present and half-hours in each QC
## class. Counts only; the one rule applied is Rule 3, as flags.
##   NEE_VUT_REF / NEE_CUT_REF: QC 0 measured, 1 good fill, 2 medium, 3 poor.
##   RECO_* and GPP_* (NT, DT): no QC of their own; they take the NEE QC of the same
##     u* method (VUT or CUT). Where that NEE QC is absent (US-Whs VUT) the flag is NA.
##   P_F_QC: 0 measured, 1 MDS fill, 2 ERA5. Daily sums of P_F, P_ERA, and of P_F over
##     QC = 0 half-hours only (measured-only P).
##   TA_F_QC, TS_F_MDS_n_QC, SWC_F_MDS_n_QC: 0 measured.
## Aggregation: fluxes, TA, TS, SWC are averaged; P is summed.
##   <v>_mean     mean of all present half-hours (gap-filled ones included);
##   <v>_mean_qc0 mean of the QC = 0 half-hours only (TA, TS, SWC);
##   P_F_sum, P_ERA_sum, P_F_measured_sum.
## Rule 3 (CLAUDE.md, amended 2026-12-16 afternoon):
##   TA, TS, SWC: <v>_rule3 = TRUE when >= 24 of the day's 48 half-hours have QC = 0
##     (for TS and SWC also >= 24 half-hours present). Applied downstream.
##   RECO, GPP (via NEE QC) and P_F: the 50% requirement is SUSPENDED; they use all
##     days. <v>_qc50 (>= 24 QC = 0 half-hours) is kept as an informational flag only,
##     for a later sensitivity test; it is not applied anywhere.
##
## Run from the project root:  Rscript R/03_hh_qa.R
## Inputs : data/extracted/ FLUXMET_HH (all 13 sites)
## Outputs: data/processed/qa_daily_<SITE>.csv          (daily; gitignored)
##          out/P2_qaqc/measured_days_by_site_year.csv  (site-year summary)
##          out/P2_qaqc/rain_sources_by_site_year.csv   (site-year summary)
##          out/P2_qaqc/session_info_03.txt, each with a .meta.json

source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
run_time <- Sys.time()

flux_base <- c("NEE", "RECO_NT", "RECO_DT", "GPP_NT", "GPP_DT")

qa_site <- function(site) {
  hdr <- hh_header(site)
  soil <- grep("^(TS|SWC)_F_MDS_[0-9]+$", hdr, value = TRUE)
  fluxes <- intersect(as.vector(outer(flux_base, c("VUT", "CUT"), function(a, b) paste0(a, "_", b, "_REF"))), hdr)
  cols <- c(fluxes, "NEE_VUT_REF_QC", "NEE_CUT_REF_QC", "P_F", "P_F_QC", "P_ERA", "TA_F", "TA_F_QC",
            soil, paste0(soil, "_QC"))
  x <- read_hh(site, cols)
  g <- x$date
  days <- sort(unique(g))
  cnt  <- function(l) as.integer(rowsum(as.integer(l & !is.na(l)), g, reorder = TRUE)[, 1])
  ssum <- function(v) rowsum(ifelse(is.na(v), 0, v), g, reorder = TRUE)[, 1]
  mn   <- function(v, keep = TRUE) { k <- keep & !is.na(v); s <- ssum(ifelse(k, v, NA)); n <- cnt(k); ifelse(n > 0, s / n, NA_real_) }
  out <- data.frame(date = days, year = as.integer(format(days, "%Y")), n_hh_rows = cnt(rep(TRUE, nrow(x))))

  # NEE QC classes, per u* method
  nee_flag <- list()
  for (m in c("VUT", "CUT")) {
    q <- paste0("NEE_", m, "_REF_QC")
    if (q %in% names(x)) {
      for (k in 0:3) out[[paste0(q, "_n", k)]] <- cnt(x[[q]] == k)
      nee_flag[[m]] <- out[[paste0(q, "_n0")]] >= MIN_QC0_HH   # informational (Rule 3 amended)
    } else nee_flag[[m]] <- rep(NA, length(days))
  }
  for (v in fluxes) {
    m <- if (grepl("_VUT_", v)) "VUT" else "CUT"
    out[[paste0(v, "_n")]] <- cnt(!is.na(x[[v]]))
    out[[paste0(v, "_mean")]] <- mn(x[[v]])
    out[[paste0(v, "_qc50")]] <- nee_flag[[m]]           # QC of NEE, same u* method; informational
  }
  # Precipitation
  out$P_F_n <- cnt(!is.na(x$P_F))
  for (k in 0:2) out[[paste0("P_F_QC_n", k)]] <- cnt(x$P_F_QC == k)
  out$P_F_sum <- ifelse(out$P_F_n > 0, ssum(x$P_F), NA_real_)
  out$P_ERA_sum <- ifelse(cnt(!is.na(x$P_ERA)) > 0, ssum(x$P_ERA), NA_real_)
  out$P_F_measured_sum <- ssum(ifelse(x$P_F_QC == 0, x$P_F, NA))
  for (k in 0:2) out[[paste0("P_F_sum_qc", k)]] <- ssum(ifelse(x$P_F_QC == k, x$P_F, NA))
  out$P_F_qc50 <- out$P_F_QC_n0 >= MIN_QC0_HH          # informational (Rule 3 amended)
  # Air temperature and soil
  for (v in c("TA_F", soil)) {
    q <- paste0(v, "_QC")
    out[[paste0(v, "_n")]] <- cnt(!is.na(x[[v]]))
    for (k in 0:3) out[[paste0(q, "_n", k)]] <- cnt(x[[q]] == k)
    out[[paste0(v, "_mean")]] <- mn(x[[v]])
    out[[paste0(v, "_mean_qc0")]] <- mn(x[[v]], x[[q]] == 0)
    r3 <- out[[paste0(q, "_n0")]] >= MIN_QC0_HH
    if (v != "TA_F") r3 <- r3 & out[[paste0(v, "_n")]] >= MIN_HH_PRESENT
    out[[paste0(v, "_rule3")]] <- r3
  }
  out
}

meas_rows <- list(); rain_rows <- list()
for (site in SITE_IDS) {
  d <- qa_site(site)
  readr::write_csv(d, file.path(PROCESSED_DIR, paste0("qa_daily_", site, ".csv")), na = "")
  # Site-year summary: fraction of days meeting Rule 3, per variable
  r3 <- grep("_(rule3|qc50)$", names(d), value = TRUE)
  r3 <- r3[!grepl("^(RECO|GPP)_", r3)]                 # RECO/GPP share the NEE flag
  for (v in r3) {
    s <- d |> group_by(year) |>
      summarise(n_days = n(), n_days_flag_na = sum(is.na(.data[[v]])),
                n_days_measured = sum(.data[[v]], na.rm = TRUE), .groups = "drop") |>
      mutate(site_id = site, variable = sub("_(rule3|qc50)$", "", v),
             rule3_status = if (grepl("_qc50$", v)) "suspended: informational only (Rule 3 amended 2026-12-16)" else "applied: >= 24 QC = 0 half-hours",
             frac_days_measured = ifelse(n_days > n_days_flag_na, n_days_measured / (n_days - n_days_flag_na), NA))
    meas_rows[[paste(site, v)]] <- s
  }
  if (!"NEE_VUT_REF_QC_n0" %in% names(d)) {
    meas_rows[[paste(site, "NEE_VUT")]] <- data.frame(year = sort(unique(d$year)), n_days = as.integer(table(d$year)),
      n_days_flag_na = as.integer(table(d$year)), n_days_measured = 0L, site_id = site,
      variable = "NEE_VUT_REF", rule3_status = "suspended: informational only (Rule 3 amended 2026-12-16)", frac_days_measured = NA)
  }
  rain_rows[[site]] <- d |> group_by(year) |>
    summarise(n_days = n(), P_F_total_mm = sum(P_F_sum, na.rm = TRUE),
              P_F_measured_mm = sum(P_F_sum_qc0, na.rm = TRUE), P_F_mds_mm = sum(P_F_sum_qc1, na.rm = TRUE),
              P_F_era5_mm = sum(P_F_sum_qc2, na.rm = TRUE), P_ERA_total_mm = sum(P_ERA_sum, na.rm = TRUE),
              hh_total = sum(P_F_n), hh_qc0 = sum(P_F_QC_n0), hh_qc1 = sum(P_F_QC_n1), hh_qc2 = sum(P_F_QC_n2),
              .groups = "drop") |>
    mutate(site_id = site,
           share_mm_measured = ifelse(P_F_total_mm > 0, P_F_measured_mm / P_F_total_mm, NA),
           share_mm_mds = ifelse(P_F_total_mm > 0, P_F_mds_mm / P_F_total_mm, NA),
           share_mm_era5 = ifelse(P_F_total_mm > 0, P_F_era5_mm / P_F_total_mm, NA),
           share_hh_era5 = hh_qc2 / hh_total, share_hh_mds = hh_qc1 / hh_total)
  message(site, ": ", nrow(d), " days")
}
meas <- bind_rows(meas_rows) |> select(site_id, variable, rule3_status, year, n_days, n_days_flag_na, n_days_measured, frac_days_measured) |>
  arrange(match(site_id, SITE_IDS), variable, year)
rain <- bind_rows(rain_rows) |> relocate(site_id) |> arrange(match(site_id, SITE_IDS), year)
mutate_round <- function(df) mutate(df, across(where(is.double), ~ round(.x, 4)))
f1 <- file.path(P2_OUT_DIR, "measured_days_by_site_year.csv"); readr::write_csv(mutate_round(meas), f1, na = "")
f2 <- file.path(P2_OUT_DIR, "rain_sources_by_site_year.csv"); readr::write_csv(mutate_round(rain), f2, na = "")
si <- write_session_info(file.path(P2_OUT_DIR, "session_info_03.txt"))
nt <- paste("Site-year summaries only. A day is measured for a variable when >= 24 of 48 half-hours have QC = 0;",
            "TS and SWC also need >= 24 half-hours present. Rule 3 as amended 2026-12-16 (afternoon) applies this to TA, TS and SWC;",
            "for NEE (standing for RECO and GPP of the same u* method) and P_F it is suspended and the counts are informational (rule3_status).",
            "US-Whs has no NEE_VUT_REF_QC, so its VUT flag is NA (frac_days_measured NA).",
            "Rain shares are by amount (mm) and by half-hours, from P_F_QC (0 measured, 1 MDS, 2 ERA5).")
for (p in c(f1, f2, si)) write_meta(rel(p), "R/03_hh_qa.R", p2_inputs(), nt, "out/P2_qaqc/session_info_03.txt", run_time)
message("Script 03 complete: ", length(SITE_IDS), " sites processed, 0 excluded, 0 unknown.")
