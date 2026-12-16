## R/05_soil_moisture.R — P2 step 3: soil moisture per site (Rule 5; Rules 11, 15).
## Core and sensitivity sites only (Rule 14: no moisture term at secondary sites).
##
## Sensors
##   Tower: the shallowest SWC_F_MDS_n (BIFVARINFO depth), QC = 0 half-hours only
##     (Rule 15), daily mean of those half-hours on Rule 3 days (>= 24 QC = 0 and
##     >= 24 present). US-Wkg: Fsoil Rules 11/12 applied to the half-hours first if
##     R/04 passed the identity test (out/P2_qaqc/wkg_corrections_decision.csv).
##   US-Wkg MET: Russ Scott's Kendall met-station 5 cm series
##     (data/external/met_station/, gitignored), stamps = interval ends, read as in
##     Fsoil R/01_read_eddy.R; daily mean on days with >= 24 of 48 readings.
##   US-Whs LHMet: SWRC Lucky Hills met station (site 3001; 2 m from the tower in
##     SWRC Table 1), SM5 column of metDAP ls*.out (data/external/swrc/, gitignored);
##     interval-end stamps; missing 6999; daily mean on days with >= 50% of the day's
##     expected readings (the logging interval differs by year).
## Exclusions: config/exclusions.csv rows (Rule 6, Rule 12) set values to NA first.
## Screens (report only; every candidate sensor, usable record):
##   runs of identical daily means lasting >= 5 days; steps of >= 3 points between
##   consecutive years in the dry-season floor (5th percentile of May-June daily
##   means, years with >= 30 May-June days); measured values outside 0-60%;
##   whole-percent resolution (fraction of measured readings that are integers).
##   A suspected floor step goes to the unknown log, uncorrected (Rule 11).
## Inclusion of an independent sensor (choice recorded in SESSION_LOG): it enters the
##   index if it overlaps the tower record and shows no floor step and no value outside
##   0-60%. Runs and whole-percent resolution are reported but do not exclude (the
##   Kendall MET sensor in the frozen H is whole-percent).
## Index: W = (x - p01)/(p99 - p01) per sensor, percentiles of its usable daily means;
##   index = mean of available W (not clipped); index_ref = median index.
##   US-Wkg H (full record, 2008-2024): tower SWC5 scaled separately before and from
##   2017-02-28 (the one regime split allowed, Rule 11) plus MET.
##   US-Wkg H_frozen: the same daily series scaled with the frozen Fsoil 2013-2020
##   percentiles and H_ref from Fsoil out/derived/reco_moisture_index_scaling.csv.
##
## Run from the project root:  Rscript R/05_soil_moisture.R   (after R/03, R/04)
## Outputs: data/processed/soil_moisture_<SITE>.csv          (daily; gitignored)
##          out/P2_qaqc/soil_moisture_choice.csv             (one row per sensor)
##          out/P2_qaqc/soil_moisture_screens_by_year.csv    (site-sensor-year summary)
##          out/P2_qaqc/whs_lhmet_vs_tower.csv               (yearly comparison stats)
##          out/P2_qaqc/session_info_05.txt, each with a .meta.json

source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
run_time <- Sys.time()
SCRIPT <- "R/05_soil_moisture.R"

FSOIL_SCALING <- path.expand("~/Research/R/Fsoil_aridlands/out/derived/reco_moisture_index_scaling.csv")  # read-only
MET_FILE <- "data/external/met_station/metsoilmoistureWkg.xlsx"
SWRC_DIR <- "data/external/swrc"
for (f in c(FSOIL_SCALING, MET_FILE)) if (!file.exists(f)) stop("Missing input: ", f)
decision <- utils::read.csv(file.path(P2_OUT_DIR, "wkg_corrections_decision.csv"), stringsAsFactors = FALSE)
APPLY_WKG <- isTRUE(as.logical(decision$corrections_applied))
excl <- utils::read.csv("config/exclusions.csv", stringsAsFactors = FALSE)
H_BREAK <- as.Date("2017-02-28")

excluded_days <- function(site, var, dates) {
  e <- excl[excl$site_id == site & (excl$variable_regex == "ALL" | vapply(excl$variable_regex, function(r) grepl(r, var), TRUE)), ]
  out <- rep(FALSE, length(dates))
  for (i in seq_len(nrow(e))) out <- out | (dates >= as.Date(e$from_date[i]) & dates <= as.Date(e$to_date[i]))
  out
}

# ── Sensor readers: return list(hh = data.frame(date, value), daily = data.frame(date, value, n, measured)) ──
tower_sensor <- function(site) {
  vi <- read_varinfo(site)
  cand <- vi[grepl("^SWC_F_MDS_[0-9]+$", vi$varname), ]
  v <- cand$varname[which.max(cand$height_m)]                 # shallowest = height closest to 0
  depth <- cand$height_m[cand$varname == v][1]
  x <- read_hh(site, c(v, paste0(v, "_QC")))
  val <- x[[v]]; qc <- x[[paste0(v, "_QC")]]
  if (site == "US-Wkg" && APPLY_WKG && v == "SWC_F_MDS_1") {
    w <- x$TIMESTAMP_END >= "201703010000" & x$TIMESTAMP_END <= "201812312330"
    val[w] <- val[w] - 8.00                                    # Fsoil Rule 11
  }
  meas <- !is.na(val) & !is.na(qc) & qc == 0                   # Rule 15: QC = 0 only
  d <- data.frame(date = x$date, value = ifelse(meas, val, NA), present = !is.na(val), qc0 = meas) |>
    group_by(date) |>
    summarise(n_present = sum(present), n_qc0 = sum(qc0), value = if (n_qc0 > 0) mean(value, na.rm = TRUE) else NA_real_,
              .groups = "drop") |>
    mutate(measured = n_qc0 >= MIN_QC0_HH & n_present >= MIN_HH_PRESENT)
  list(name = paste0("tower ", v), var = v, depth_m = abs(depth), source = "FLUXNET FLUXMET_HH (QC = 0 half-hours)",
       hh = data.frame(date = x$date, value = ifelse(meas, val, NA)), daily = d)
}

met_wkg_sensor <- function() {
  m <- readxl::read_excel(MET_FILE, col_names = c("year", "doy", "decyear", "sm5", "sm15"))
  stamp <- as.POSIXct(sprintf("%04d-01-01", m$year), tz = "UTC") + round((m$doy - 1) * 86400)
  date <- as.Date(stamp - 60)
  val <- 100 * m$sm5
  d <- data.frame(date, value = val) |> group_by(date) |>
    summarise(n_present = sum(!is.na(value)), value = if (n_present > 0) mean(value, na.rm = TRUE) else NA_real_, .groups = "drop") |>
    mutate(n_qc0 = n_present, measured = n_present >= MIN_HH_PRESENT)
  list(name = "MET Kendall met station SM 5 cm", var = "MET_SM5", depth_m = 0.05,
       source = "Russ Scott (USDA-ARS SWRC), data/external/met_station/metsoilmoistureWkg.xlsx",
       hh = data.frame(date, value = val), daily = d)
}

lhmet_sensor <- function() {
  fs <- list.files(SWRC_DIR, pattern = "^ls[0-9]+\\.out$", full.names = TRUE)
  if (!length(fs)) return(NULL)
  x <- bind_rows(lapply(fs, function(f) {
    l <- readLines(f, warn = FALSE); l <- l[grepl("^[[:space:]]*[0-9]", l)]
    t <- utils::read.table(text = gsub(",", " ", l), header = FALSE)
    names(t)[1:12] <- c("site", "year", "doy", "hr", "mn", "SHF", "SM5", "SM15", "ST1", "ST2", "ST6", "STsur")
    t[, c("year", "doy", "hr", "mn", "SM5")]
  }))
  ts <- as.POSIXct(sprintf("%04d-01-01", x$year), tz = "UTC") + ((x$doy - 1) * 86400 + x$hr * 3600 + x$mn * 60)
  val <- ifelse(abs(x$SM5) == 6999, NA, x$SM5)
  hh <- data.frame(ts, date = as.Date(ts - 60), value = val) |> distinct(ts, .keep_all = TRUE) |> arrange(ts)
  step <- hh |> mutate(year = format(ts, "%Y"), dt = as.numeric(difftime(ts, lag(ts), units = "mins"))) |>
    group_by(year) |> summarise(step_min = as.numeric(names(which.max(table(dt)))), .groups = "drop")
  d <- hh |> mutate(year = format(ts, "%Y")) |> left_join(step, by = "year") |> group_by(date) |>
    summarise(n_present = sum(!is.na(value)), expected = 1440 / first(step_min),
              value = if (n_present > 0) mean(value, na.rm = TRUE) else NA_real_, .groups = "drop") |>
    mutate(n_qc0 = n_present, measured = n_present >= 0.5 * expected) |> select(-expected)
  list(name = "LHMet SWRC Lucky Hills met station SM 5 cm", var = "LHMet_SM5", depth_m = 0.05,
       source = "USDA-ARS SWRC metDAP MeteorologicalSiteData/ls*.out (site 3001), downloaded 2026-12-16",
       hh = hh[, c("date", "value")], daily = d, step = step)
}

# ── Screens ──────────────────────────────────────────────────────────────────
screen <- function(s, site) {
  d <- s$daily |> filter(measured, !excluded_days(site, s$var, date))
  usable <- d$value
  # runs of identical daily means on consecutive days
  rl <- rle(paste(d$value, c(0, cumsum(diff(as.numeric(d$date)) != 1))))
  runs <- rl$lengths[rl$lengths >= 5]
  yrs <- d |> mutate(year = as.integer(format(date, "%Y")), mo = as.integer(format(date, "%m")))
  floor_y <- yrs |> filter(mo %in% 5:6) |> group_by(year) |>
    summarise(n_mayjun = n(), floor_p05 = if (n() >= 30) stats::quantile(value, 0.05, names = FALSE) else NA_real_, .groups = "drop")
  fl <- floor_y |> filter(!is.na(floor_p05)) |> arrange(year) |>
    mutate(prev_year = lag(year), step = floor_p05 - lag(floor_p05))
  steps <- fl |> filter(!is.na(step), abs(step) >= 3, year - prev_year == 1)
  hh <- s$hh |> filter(!is.na(value), !excluded_days(site, s$var, date))
  hh <- hh[hh$date %in% d$date, ]
  integ <- hh |> mutate(year = as.integer(format(date, "%Y"))) |> group_by(year) |>
    summarise(frac_integer = mean(abs(value - round(value)) < 1e-9), .groups = "drop")
  by_year <- yrs |> count(year, name = "n_days_usable") |>
    full_join(floor_y, by = "year") |> full_join(integ, by = "year") |>
    mutate(site_id = site, sensor = s$name) |> arrange(year)
  list(d = d, steps = steps, by_year = by_year,
       summary = data.frame(
         n_days_usable = nrow(d), period_used = if (nrow(d)) paste(min(d$date), "to", max(d$date)) else NA,
         n_runs_identical_ge5d = length(runs), longest_run_identical_days = if (length(rl$lengths)) max(rl$lengths) else 0,
         floor_steps_ge3 = if (nrow(steps)) paste(sprintf("%d->%d: %+.1f", steps$prev_year, steps$year, steps$step), collapse = "; ") else "none",
         n_values_outside_0_60 = sum(hh$value < 0 | hh$value > 60),
         whole_percent_years = paste(integ$year[integ$frac_integer >= 0.95], collapse = " "),
         p01 = if (nrow(d)) stats::quantile(usable, 0.01, names = FALSE) else NA,
         p99 = if (nrow(d)) stats::quantile(usable, 0.99, names = FALSE) else NA))
}
scale01 <- function(x, p01, p99) (x - p01) / (p99 - p01)

choice <- list(); byyear <- list(); unk <- list(); cmp_out <- NULL
for (site in MOISTURE_SITES) {
  sensors <- list(tower_sensor(site))
  if (site == "US-Wkg") sensors[[2]] <- met_wkg_sensor()
  if (site == "US-Whs") { lh <- lhmet_sensor(); if (!is.null(lh)) sensors[[2]] <- lh }
  sc <- lapply(sensors, screen, site = site)
  # Independent sensors: inclusion rule
  incl <- rep(TRUE, length(sensors)); why <- rep("default: shallowest tower probe (Rule 5 default)", length(sensors))
  if (length(sensors) > 1) for (k in 2:length(sensors)) {
    tower_days <- sc[[1]]$d$date
    ov <- sum(sc[[k]]$d$date %in% tower_days)
    ok <- ov > 0 && sc[[k]]$summary$floor_steps_ge3 == "none" && sc[[k]]$summary$n_values_outside_0_60 == 0
    if (site == "US-Wkg") { incl[k] <- TRUE; why[k] <- "Kendall MET sensor, part of H by Rule 10 (H kept as frozen) and Fsoil Rule 19" }
    else { incl[k] <- ok; why[k] <- paste0(if (ok) "included" else "not included", ": ", ov, " overlapping usable days; floor steps ",
                                           sc[[k]]$summary$floor_steps_ge3, "; values outside 0-60%: ", sc[[k]]$summary$n_values_outside_0_60) }
  }
  for (k in seq_along(sensors)) {
    st <- sc[[k]]$steps
    if (nrow(st)) unk[[length(unk) + 1]] <- data.frame(date = format(Sys.Date()), site = site, item = sensors[[k]]$name,
      question = paste0("Suspected step in the dry-season floor (5th percentile of May-June daily means) of >= 3 points: ",
                        sc[[k]]$summary$floor_steps_ge3, ". Not corrected (Rule 11). Is it a sensor change?",
                        if (site == "US-Wkg" && k == 1 && grepl("2016->2017", sc[[k]]$summary$floor_steps_ge3))
                          " It coincides with the rain gauge 82 break at 2017-02-28, which H already scales separately (the one split Rule 11 allows)." else "",
                        if (site == "US-Wkg" && k == 2) " H uses 2008-2024 only." else ""), script = SCRIPT)
  }

  # Daily index
  all_dates <- sort(unique(unlist(lapply(sc, function(z) as.character(z$d$date)))))
  daily <- data.frame(date = as.Date(sensors[[1]]$daily$date)) |>
    full_join(data.frame(date = as.Date(all_dates)), by = "date") |> distinct(date) |> arrange(date)
  Wcols <- character(0); pct_note <- character(length(sensors))
  for (k in seq_along(sensors)) {
    s <- sensors[[k]]; z <- sc[[k]]$d
    nm <- gsub("[^A-Za-z0-9]+", "_", s$var)
    daily[[paste0(nm, "_value")]] <- z$value[match(daily$date, z$date)]
    daily[[paste0(nm, "_measured")]] <- daily$date %in% z$date
    if (!incl[k]) next
    if (site == "US-Wkg" && k == 1) {                         # RG82/tower: two regimes
      W <- rep(NA_real_, nrow(daily)); pn <- character(0)
      for (reg in c("before", "from")) {
        r <- if (reg == "before") daily$date < H_BREAK else daily$date >= H_BREAK
        v <- daily[[paste0(nm, "_value")]][r & daily$date >= as.Date("2008-01-01") & daily$date <= as.Date("2024-12-31")]
        p <- stats::quantile(v, c(0.01, 0.99), na.rm = TRUE, names = FALSE)
        W[r] <- scale01(daily[[paste0(nm, "_value")]][r], p[1], p[2])
        pn <- c(pn, sprintf("%s 2017-02-28: p01 %.3f, p99 %.3f", reg, p[1], p[2]))
      }
      pct_note[k] <- paste(pn, collapse = "; ")
    } else {
      v <- daily[[paste0(nm, "_value")]]
      if (site == "US-Wkg") v[daily$date < as.Date("2008-01-01") | daily$date > as.Date("2024-12-31")] <- NA
      p <- stats::quantile(v, c(0.01, 0.99), na.rm = TRUE, names = FALSE)
      W <- scale01(daily[[paste0(nm, "_value")]], p[1], p[2])
      pct_note[k] <- sprintf("p01 %.3f, p99 %.3f", p[1], p[2])
    }
    daily[[paste0("W_", nm)]] <- W; Wcols <- c(Wcols, paste0("W_", nm))
  }
  idx <- rowMeans(as.matrix(daily[, Wcols, drop = FALSE]), na.rm = TRUE); idx[is.nan(idx)] <- NA
  if (site == "US-Wkg") idx[daily$date < as.Date("2008-01-01") | daily$date > as.Date("2024-12-31")] <- NA
  daily$sm_index <- idx
  daily$sm_index_n_sensors <- rowSums(!is.na(as.matrix(daily[, Wcols, drop = FALSE])))
  idx_ref <- stats::median(idx, na.rm = TRUE)
  daily$sm_index_ref <- idx_ref
  if (site == "US-Wkg") {                                     # frozen Fsoil 2013-2020 scaling
    fz <- utils::read.csv(FSOIL_SCALING, stringsAsFactors = FALSE)
    g <- function(sn, reg, col) fz[[col]][fz$sensor == sn & fz$regime == reg]
    tv <- daily$SWC_F_MDS_1_value; mv <- daily$MET_SM5_value
    Wt <- ifelse(daily$date < H_BREAK, scale01(tv, g("RG82", "before 2017-02-28", "p01"), g("RG82", "before 2017-02-28", "p99")),
                 scale01(tv, g("RG82", "from 2017-02-28", "p01"), g("RG82", "from 2017-02-28", "p99")))
    Wm <- scale01(mv, g("MET", "2013-2020", "p01"), g("MET", "2013-2020", "p99"))
    hf <- rowMeans(cbind(Wt, Wm), na.rm = TRUE); hf[is.nan(hf)] <- NA
    hf[daily$date < as.Date("2008-01-01") | daily$date > as.Date("2024-12-31")] <- NA
    daily$H_frozen <- hf; daily$H_frozen_ref <- fz$H_ref[1]
  }
  readr::write_csv(daily, file.path(PROCESSED_DIR, paste0("soil_moisture_", site, ".csv")), na = "")

  for (k in seq_along(sensors)) {
    s <- sensors[[k]]
    choice[[length(choice) + 1]] <- data.frame(site_id = site, sensor = s$name, variable = s$var, depth_m = s$depth_m,
      source = s$source, sc[[k]]$summary, included_in_index = incl[k],
      index = if (site == "US-Wkg") "H (full record 2008-2024); also H_frozen (Fsoil 2013-2020 scaling)" else "sm_index",
      scaling = if (incl[k]) pct_note[k] else "", index_ref_median = round(idx_ref, 4),
      corrections = if (site == "US-Wkg" && k == 1) paste0("Fsoil Rule 11 applied: ", APPLY_WKG) else "none",
      reason = why[k])
    byyear[[length(byyear) + 1]] <- sc[[k]]$by_year
  }
  if (site == "US-Whs" && length(sensors) > 1) {
    cmp_out <- daily |> filter(SWC_F_MDS_1_measured, LHMet_SM5_measured) |> mutate(year = as.integer(format(date, "%Y"))) |>
      group_by(year) |> summarise(n_paired_days = n(), r = stats::cor(SWC_F_MDS_1_value, LHMet_SM5_value),
        mean_tower_minus_lhmet = mean(SWC_F_MDS_1_value - LHMet_SM5_value),
        median_tower_minus_lhmet = stats::median(SWC_F_MDS_1_value - LHMet_SM5_value), .groups = "drop") |>
      mutate(site_id = site) |> relocate(site_id)
  }
  message(site, ": sensors ", paste(vapply(sensors, `[[`, "", "name"), collapse = " | "), "; included ", paste(incl, collapse = "/"))
}
log_unknowns(if (length(unk)) bind_rows(unk) else data.frame(date = character(0), site = character(0), item = character(0),
             question = character(0), script = character(0)), SCRIPT)
rnd <- function(df) mutate(df, across(where(is.double), ~ round(.x, 4)))
f1 <- file.path(P2_OUT_DIR, "soil_moisture_choice.csv"); readr::write_csv(rnd(bind_rows(choice)), f1, na = "")
f2 <- file.path(P2_OUT_DIR, "soil_moisture_screens_by_year.csv")
readr::write_csv(rnd(bind_rows(byyear) |> relocate(site_id, sensor)), f2, na = "")
outs <- c(f1, f2)
if (!is.null(cmp_out)) { f3 <- file.path(P2_OUT_DIR, "whs_lhmet_vs_tower.csv"); readr::write_csv(rnd(cmp_out), f3); outs <- c(outs, f3) }
si <- write_session_info(file.path(P2_OUT_DIR, "session_info_05.txt")); outs <- c(outs, si)
inp <- p2_inputs(list(exclusions = "config/exclusions.csv", wkg_decision = "out/P2_qaqc/wkg_corrections_decision.csv",
  met_station = paste0(MET_FILE, " (gitignored; SWRC data supplied by Russ Scott; never committed)"),
  lhmet = "data/external/swrc/ls*.out (gitignored; https://www.tucson.ars.ag.gov/metDAP/MeteorologicalSiteData/)",
  fsoil_scaling = paste0("Fsoil_aridlands out/derived/reco_moisture_index_scaling.csv @ ",
                         system("git -C ~/Research/R/Fsoil_aridlands rev-parse HEAD", intern = TRUE), " (read-only)")))
nt <- paste("Summaries only (percentiles, screen counts, yearly floor and comparison statistics); no daily values.",
            "Independent sensors enter the index if they overlap the tower record and show no floor step and no value outside 0-60%.")
for (p in outs) write_meta(rel(p), SCRIPT, inp, nt, "out/P2_qaqc/session_info_05.txt", run_time)
message("Script 05 complete: ", length(MOISTURE_SITES), " sites processed, ", length(unk), " unknown.")
