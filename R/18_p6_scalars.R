## R/18_p6_scalars.R — P6 sections 0-2: soil anchors and the land-model respiration scalars.
##
## Usage (project root):  Rscript R/18_p6_scalars.R
## Sites: US-Wkg, US-Whs, US-SRG, US-SRM (core), on the P5 Part A fitted days
##   (data/processed/p5/p5_partA_daily_<SITE>.csv) that also have a measured tower SWC day at the
##   shallowest probe (SWC_F_MDS_1, Rule 3: >= 24 QC = 0 half-hours; P2 soil_moisture_<SITE>.csv).
## Anchor sets (R/p6_engine.R): A1 Scott et al. (2000) Table 3 and A2 Table 6 at US-Wkg (Kendall)
##   and US-Whs (Lucky Hills); A3 observed percentiles at every core site. US-SRM has no A1 (the
##   ReESH curve was not used: P6-continued prompt) and US-SRG none; both A3 only, no
##   matric-potential forms (CLM5, CLM4.5, CLASSIC).
## Drivers, half-hourly (FLUXMET_HH): SWC_F_MDS_1 (QC = 0 only, Rule 15; US-Wkg Fsoil Rule 11
##   correction as R/05: -8.00 from 2017-03-01 to 2018-12-31; config/exclusions.csv applied),
##   TS_F_MDS_1 (soil T) and TA_F (air T). theta = SWC / 100 (m3 m-3); negative values set to 0.
## Scalar per day = mean over the day's half-hours at which every driver of the form is present.
## Daily-driver sensitivity (US-Wkg, A1): scalars from the daily mean SWC (P2), the P5 soil T driver
##   and the daily mean TA_F.
##
## Outputs:
##   data/processed/p6/p6_inputs_<SITE>.rds  (daily and half-hourly; gitignored, Rule D2)
##   out/P6_lsm/anchors.csv, forms.csv, scalar_inputs_check.csv, session_info_18.txt (+ .meta.json)
##   logs/unknown_log.csv rows (script key "R/18_p6_scalars.R")

source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
source("R/fsoil_adapter.R")
source("R/p4_engine.R")
source("R/p5_engine.R")
source("R/p6_engine.R")
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
run_time <- Sys.time()
SCRIPT <- "R/18_p6_scalars.R"
dir.create(P6_OUT_DIR, recursive = TRUE, showWarnings = FALSE); dir.create(P6_DATA_DIR, recursive = TRUE, showWarnings = FALSE)

decision <- utils::read.csv(file.path(P2_OUT_DIR, "wkg_corrections_decision.csv"), stringsAsFactors = FALSE)
APPLY_WKG <- isTRUE(as.logical(decision$corrections_applied))
excl <- utils::read.csv("config/exclusions.csv", stringsAsFactors = FALSE)
excluded_days <- function(site, var, dates) {          # as R/05
  e <- excl[excl$site_id == site & (excl$variable_regex == "ALL" | vapply(excl$variable_regex, function(r) grepl(r, var), TRUE)), ]
  out <- rep(FALSE, length(dates))
  for (i in seq_len(nrow(e))) out <- out | (dates >= as.Date(e$from_date[i]) & dates <= as.Date(e$to_date[i]))
  out
}
day_mean <- function(v, day, n_days) {
  ok <- is.finite(v); s <- rowsum(v[ok], day[ok]); c <- rowsum(rep(1, sum(ok)), day[ok])
  out <- rep(NA_real_, n_days); out[as.integer(rownames(s))] <- s[, 1] / c[, 1]; out
}

anchors_all <- list(); checks <- list(); unk <- list()
for (site in P6_SITES) {
  message(site)
  p5 <- readr::read_csv(file.path(P5_PRED_DIR, sprintf("p5_partA_daily_%s.csv", site)), show_col_types = FALSE)
  sm <- readr::read_csv(file.path(PROCESSED_DIR, paste0("soil_moisture_", site, ".csv")), show_col_types = FALSE)
  drv <- readr::read_csv(file.path(PROCESSED_DIR, paste0("drivers_", site, ".csv")), show_col_types = FALSE)
  inp <- p4_site_input(site, "primary")
  meas <- sm$SWC_F_MDS_1_measured[match(p5$date, sm$date)] %in% TRUE
  days <- p5[meas, ] |> mutate(gpp = drv[[inp$gpp_col]][match(date, drv$date)], y = obs,
                               swc_daily = sm$SWC_F_MDS_1_value[match(date, sm$date)] / 100,
                               ts_daily = drv$temp[match(date, drv$date)])
  stopifnot(!anyNA(days$gpp), !anyNA(days$swc_daily), !anyNA(days$ts_daily))
  stopifnot(all.equal(days$gpp, inp$ys1$meanGPP[match(days$date, inp$ys1$date)]) == TRUE)
  n_days <- nrow(days)

  x <- read_hh(site, c("SWC_F_MDS_1", "SWC_F_MDS_1_QC", "TS_F_MDS_1", "TA_F"))
  val <- x$SWC_F_MDS_1
  if (site == "US-Wkg" && APPLY_WKG) {
    w <- x$TIMESTAMP_END >= "201703010000" & x$TIMESTAMP_END <= "201812312330"
    val[w] <- val[w] - 8.00                                                   # Fsoil Rule 11 (as R/05)
  }
  qc0 <- !is.na(val) & !is.na(x$SWC_F_MDS_1_QC) & x$SWC_F_MDS_1_QC == 0 & !excluded_days(site, "SWC_F_MDS_1", x$date)
  theta_raw <- ifelse(qc0, val / 100, NA_real_)
  per <- x$date >= inp$from & x$date <= inp$to
  anc <- p6_anchor_sets(site, theta_raw[per])

  hh <- data.frame(date = x$date, day = match(x$date, days$date), TS = x$TS_F_MDS_1, TA = x$TA_F, theta_raw = theta_raw) |>
    filter(!is.na(day)) |> mutate(theta = pmax(theta_raw, 0))
  # Check: the day mean of the QC = 0 half-hours equals the P2 daily SWC (same half-hours, same correction)
  th_mean <- day_mean(hh$theta_raw, hh$day, n_days)
  chk_swc <- max(abs(th_mean - days$swc_daily))
  ts_mean <- day_mean(hh$TS, hh$day, n_days)
  n_hh_swc <- tabulate(hh$day[is.finite(hh$theta)], n_days)
  n_hh_all <- tabulate(hh$day[is.finite(hh$theta) & is.finite(hh$TS)], n_days)
  checks[[site]] <- data.frame(site_id = site, p5_fitted_days = nrow(p5), p6_fitted_days = n_days,
    p5_days_without_tower_swc = sum(!meas),
    p5_days_without_tower_swc_by_year = paste(sprintf("%s: %d", names(table(p5$year[!meas])), table(p5$year[!meas])), collapse = "; "),
    max_abs_diff_daymean_qc0_swc_vs_p2_daily = chk_swc,
    hh_qc0_swc_negative_set_to_0 = sum(hh$theta_raw < 0, na.rm = TRUE),
    hh_qc0_swc_used = sum(is.finite(hh$theta)), min_hh_per_day_swc_and_ts = min(n_hh_all), median_hh_per_day_swc_and_ts = stats::median(n_hh_all),
    hh_TS_missing_on_qc0_swc = sum(is.finite(hh$theta) & !is.finite(hh$TS)), hh_TA_missing = sum(!is.finite(hh$TA)),
    min_TS_hh = min(hh$TS, na.rm = TRUE), max_TS_hh = max(hh$TS, na.rm = TRUE),
    hh_TS_below_0 = sum(hh$TS < 0, na.rm = TRUE), hh_TS_above_46 = sum(hh$TS > 46, na.rm = TRUE),
    mean_abs_diff_daymean_TS_hh_vs_p5_daily_T = mean(abs(ts_mean - days$ts_daily), na.rm = TRUE),
    wkg_rule11_applied = site == "US-Wkg" && APPLY_WKG)
  if (chk_swc > 1e-9) stop(site, ": day mean of QC = 0 half-hourly SWC differs from the P2 daily SWC by ", chk_swc)

  # Scalars per anchor set
  for (i in seq_len(nrow(anc))) {
    A <- anc[i, ]; set <- A$anchor_set
    for (fn in names(P6_FORMS)) {
      f <- P6_FORMS[[fn]]
      if (f$psi && !A$curve) next
      if (f$struct %in% c("dalec", "q10fit")) next
      T <- if (f$tvar == "TS") hh$TS else hh$TA
      v <- p6_hh_scalar(f, T, hh$theta, A)
      days[[paste0("S_", fn, "_", set)]] <- day_mean(v, hh$day, n_days)
    }
    hh[[paste0("fw_CBAL_", set)]] <- P6_FORMS$JSBACH_CBALANCE$fW(hh$theta, A)
    # anchors: share of fitted days below WP and above FC (daily mean SWC)
    anc$n_fitted_days[i] <- n_days
    anc$share_days_below_WP[i] <- mean(days$swc_daily < A$WP)
    anc$share_days_above_FC[i] <- mean(days$swc_daily > A$FC)
    anc$share_days_above_sat[i] <- mean(days$swc_daily > A$sat)
    if (anc$share_days_below_WP[i] > 0.25) unk[[length(unk) + 1]] <- data.frame(date = format(Sys.Date()), site = site,
      item = paste0("P6 anchor set ", set, " (", A$source_table, "): fitted days below WP"),
      question = sprintf("%.1f%% of the %d fitted days have a daily mean SWC (5 cm) below WP = %.4f m3 m-3 (%s). Anchors not changed (P6 prompt). Is this anchor set appropriate for the 5 cm probe?",
                         100 * anc$share_days_below_WP[i], n_days, A$WP, A$definition), script = SCRIPT)
  }
  # JULES RothC singularity check
  if (any(hh$TS + 273.15 <= 254.85, na.rm = TRUE)) stop(site, ": soil T at or below 254.85 K (JULES RothC singular)")

  # Daily-driver sensitivity (US-Wkg, A1)
  hh_daily <- NULL
  if (site == "US-Wkg") {
    A <- anc[anc$anchor_set == "A1", ]
    ta_d <- day_mean(hh$TA, hh$day, n_days)
    th_d <- pmax(days$swc_daily, 0)
    for (fn in names(P6_FORMS)) {
      f <- P6_FORMS[[fn]]
      if (f$struct %in% c("dalec", "q10fit")) next
      T <- if (f$tvar == "TS") days$ts_daily else ta_d
      days[[paste0("Sdaily_", fn, "_A1")]] <- p6_hh_scalar(f, T, th_d, A)
    }
    hh_daily <- data.frame(day = seq_len(n_days), TS = days$ts_daily, TA = ta_d, theta = th_d,
                           fw_CBAL_A1 = P6_FORMS$JSBACH_CBALANCE$fW(th_d, A))
  }
  saveRDS(list(site = site, days = days, hh = hh[, setdiff(names(hh), c("date", "theta_raw"))], hh_daily = hh_daily, anchors = anc,
               from = inp$from, to = inp$to, gpp_col = inp$gpp_col),
          file.path(P6_DATA_DIR, sprintf("p6_inputs_%s.rds", site)))
  anchors_all[[site]] <- anc
}

anchors <- bind_rows(anchors_all) |> relocate(n_fitted_days, share_days_below_WP, share_days_above_FC, share_days_above_sat, .after = sat)
checks <- bind_rows(checks)

# Forms table
runs_for <- function(f) {
  r <- bind_rows(lapply(anchors_all, function(a) a[if (f$psi) a$curve else rep(TRUE, nrow(a)), c("site_id", "anchor_set")]))
  if (f$struct == "dalec") return("all core sites (no moisture term: independent of the anchor set; reported once per site as anchor set 'none')")
  paste(vapply(split(r$anchor_set, r$site_id)[P6_SITES], function(z) paste(z, collapse = "/"), ""), P6_SITES, sep = " at ", collapse = "; ")
}
forms <- bind_rows(
  bind_rows(lapply(names(P6_FORMS), function(fn) { f <- P6_FORMS[[fn]]
    data.frame(form = fn, model = f$model, md_section = f$section, run = TRUE,
      structure = switch(f$struct, whole = "Reco = RE25 x S", aGPP = "Reco = a x GPP + Rb x S", dalec = "Reco = a x GPP + Rb x exp(theta x T)",
                         q10fit = "Reco = a x GPP + Rb x S(Q10)"),
      fitted_parameters = switch(f$struct, whole = "RE25", aGPP = "a, Rb", dalec = "a, Rb, theta", q10fit = "a, Rb, Q10"),
      k_per_fit = p6_k(f), equations = f$eq, moisture_variable = f$wvar,
      temperature_variable = if (f$tvar == "TS") "TS_F_MDS_1 (shallowest soil T)" else "TA_F (air T)",
      needs_retention_curve = f$psi, runs = runs_for(f), notes = f$notes, reason_not_run = "") })),
  transmute(P6_NOT_RUN, form, model, md_section = paste0(model, " section"), run = FALSE, structure = "", fitted_parameters = "", k_per_fit = NA_integer_,
            equations = "", moisture_variable = "", temperature_variable = "", needs_retention_curve = NA, runs = "none",
            notes = "Listed, not run (parameters not documented in the md file)", reason_not_run = reason))

# Unknown log: ambiguities and choices (P6 prompt: ambiguous definitions are logged)
amb <- data.frame(site = c("US-SRM", "ALL", "ALL", "ALL", "ALL", "ALL", "ALL", "ALL", "US-Wkg"),
  item = c("ReESH soil water retention curve (P6 anchor set A1)", "P6 LPJmL4 theta", "P6 JSBACH CBALANCE w_rel and Q10", "P6 LPJ-GUESS temperature function",
           "P6 DALEC temperature variable", "P6 CLASSIC lumped pool and Psi_sat", "P6 CLM4.5 Psi_max", "P6 lumped Rh pool and depths",
           "P6 Part B (Rsoil at US-Wkg)"),
  question = c("ReESH US-SRM curve not used; download skipped after the first session stopped; PI to supply the files. US-SRM is run with anchor set A3 (observed percentiles) only and without matric-potential forms (CLM5, CLM4.5, CLASSIC), as US-SRG.",
    "The md file does not say whether LPJmL4 theta is relative to saturation or to field capacity. Read literally as the volumetric soil fraction (m3 m-3). Keep this reading?",
    "JSBACH CBALANCE: w_rel = W/W_max read as theta/saturation (most literal reading; W_max may be field capacity in JSBACH). Q10 is not documented in the md file, so it is fitted (bounds 1 to exp(2)). Keep both?",
    "LPJ-GUESS f(Tsoil): T^1.652 is undefined for T < 0 C (the md file does not say how negative T is handled), so T < 0 is set to 0; above about 46 C the printed function is negative and is floored at 0. Keep?",
    "DALEC: the temperature variable of exp(theta x T) is not documented in the md file. TA_F (air) is used. Use soil T instead?",
    "CLASSIC: one lumped pool with the soil C moisture function f(Psi)_H (litter has no wet-end term) and soil T; |Psi_sat| is not given for CLASSIC, so CLM4.5 eq. 15.7 (Table 1 sand and clay) is used. Keep?",
    "CLM4.5: Psi_max = Psi_sat; the van Genuchten Psi at saturation is 0, so Psi_sat comes from CLM4.5 eq. 15.7 with Table 1 sand and clay of the probe horizon. Keep?",
    "Where a model splits litter (air or surface T, 1 cm moisture) and soil pools (deeper T and moisture), one lumped Rh pool with the shallowest soil T and the 5 cm SWC is used (P6 prompt); printed depths (ISBA-A-gs T at 20 cm, ISBA-CC 1 cm litter moisture, CLM 29 cm, LPJ 50 cm) are not matched. Accept?",
    "The frozen Fsoil chamber daily series used for Fsoil Rule 20 cannot be read through R/fsoil_adapter.R: the adapter maps only the vendored Reco scripts' inputs (years_sum1_DM.csv, checked by its accepted sha256) and has no reader or accepted checksum for the chamber files. Part B skipped (P6 prompt: if not, log and skip). Add an accepted chamber input?"),
  script = SCRIPT) |> mutate(date = format(Sys.Date()), .before = 1)
log_unknowns(bind_rows(amb, bind_rows(unk)), SCRIPT)

w <- function(df, f) { p <- file.path(P6_OUT_DIR, f); readr::write_csv(df, p, na = ""); p }
outs <- c(w(anchors, "anchors.csv"), w(forms, "forms.csv"), w(checks, "scalar_inputs_check.csv"))
si <- write_session_info(file.path(P6_OUT_DIR, "session_info_18.txt"))
inp_src <- c(p2_inputs(), list(p5_days = "data/processed/p5/p5_partA_daily_<SITE>.csv (P5 Part A fitted days; gitignored)",
  soil_moisture = "data/processed/soil_moisture_<SITE>.csv (P2; gitignored)", drivers = "data/processed/drivers_<SITE>.csv (gitignored)",
  anchors = "config/soil_anchors.csv (Scott et al. 2000 Tables 1, 3, 6, transcribed in the P6 prompt)",
  equations = "docs/respiration_equations_by_model.md (sha256 ce5f6c2789f8c13ef1dab427dc797444e176107e777c9d9da4d59876223e03e0)",
  exclusions = "config/exclusions.csv", wkg_decision = "out/P2_qaqc/wkg_corrections_decision.csv"))
nt <- paste0("P6 anchors and scalar inputs. Half-hourly scalars averaged to daily over the half-hours with every driver of the form present (SWC QC = 0 only). ",
             "ReESH not used (P6-continued prompt): US-SRM and US-SRG A3 only. Fitted days: P5 Part A days with a measured tower SWC day. ",
             "Daily and half-hourly values are in data/processed/p6/ (gitignored).")
for (p in c(outs, si)) write_meta(rel(p), SCRIPT, inp_src, nt, rel(si), run_time)
message("Script 18 complete: ", nrow(anchors), " anchor rows; ", length(unk), " below-WP entries logged.")
