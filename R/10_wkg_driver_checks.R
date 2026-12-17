## R/10_wkg_driver_checks.R — P3 step 3: daily driver checks at US-Wkg, 2013-2020.
## Frozen Fsoil daily inputs (years_sum1_DM.csv, sha256-verified) against the P2 FLUXNET
## series. Neither series is changed; this script only compares them.
##
##   SWC5   frozen meanSWC5 (Fsoil Rule 11 corrected; mean of finite HH, >= 24)
##          vs P2 SWC_F_MDS_1_value (Rule 11 corrected; mean of QC = 0 HH, >= 24)
##   SWC15  frozen meanSWC15 (Fsoil Rule 12 mask and 2019 offset; mean of finite HH, no minimum)
##          vs FLUXNET SWC_F_MDS_2 with the same Rule 12 mask and offset (on TIMESTAMP_END),
##          daily mean of QC = 0 HH with >= 24 (the P2 convention; P2 kept no SWC15 driver)
##   ST5    frozen meanST5 (TS_1_1_1; finite HH, >= 24) vs P2 temp (TS_F_MDS_1, 5 cm; QC = 0, >= 24)
##   rain   frozen sum_R (sum of site P) vs P2 P_F (daily sum of FLUXNET P_F)
##   H      frozen meanH vs P2 H_frozen (FLUXNET SWC5 + MET, frozen 2013-2020 scaling)
## Tolerances: 0.05 (SWC, % points; temperature, deg C), 0.1 mm (rain) per the prompt;
## 0.001 for H (not set by the prompt; chosen here, tight relative to its 0-1 range).
## Difference types per day: identical (|d| <= 1e-6); within tolerance or beyond, each split by
## whether the half-hour counts behind the two daily means are equal (Fsoil finite count vs
## FLUXNET QC = 0 count); present in one series only; in neither.
##
## Pulse labels: the vendored Fsoil pulse definition (R/vendor/fsoil_02_define_pulses.R) run on
## FLUXNET P_F over the frozen rows, against the frozen labels (pulse day = max_pulse_duration > 0).
## RECO and GPP: FLUXNET NT VUT (P2 drivers) vs the site-supplied meanRECO / meanGPP used by
## Fsoil, by year and by Fsoil season (Winter DOY 305-366 and 1-59 by calendar year, Spring
## 60-181, Summer 182-304; R/19): mean difference, RMSE, ratio of sums over common days.
##
## Run from the project root:  Rscript R/10_wkg_driver_checks.R
## Outputs (summary statistics only; out/P3_bridge/):
##   driver_check_summary.csv, driver_check_difference_types.csv, driver_check_by_year.csv,
##   pulse_label_check.csv, reco_gpp_check.csv, session_info_10.txt; each with a .meta.json

source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
source("R/fsoil_adapter.R")
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
run_time <- Sys.time()
SCRIPT <- "R/10_wkg_driver_checks.R"
P3_OUT_DIR <- file.path(PROJECT_ROOT, "out", "P3_bridge")
D0 <- as.Date("2013-01-01"); D1 <- as.Date("2020-12-31")

fz_all <- readr::read_csv(frozen_ys1_path(), show_col_types = FALSE)     # sha256 verified
fz <- fz_all |> filter(date >= D0, date <= D1)
dr <- readr::read_csv(file.path(PROCESSED_DIR, "drivers_US-Wkg.csv"), show_col_types = FALSE)
sm <- readr::read_csv(file.path(PROCESSED_DIR, "soil_moisture_US-Wkg.csv"), show_col_types = FALSE)
qa <- readr::read_csv(file.path(PROCESSED_DIR, "qa_daily_US-Wkg.csv"), show_col_types = FALSE)

# SWC15 from FLUXNET HH with the Fsoil Rule 12 mask and 2019 offset (TIMESTAMP_END windows)
hh <- read_hh("US-Wkg", c("SWC_F_MDS_2", "SWC_F_MDS_2_QC"))
v <- hh$SWC_F_MDS_2
v[hh$TIMESTAMP_END >= "201808062130" & hh$TIMESTAMP_END <= "201812312330"] <- NA          # mask
off <- hh$TIMESTAMP_END >= "201901010000" & hh$TIMESTAMP_END <= "201912312330"
v[off] <- v[off] - 2.00                                                                     # 2019 offset
q0 <- !is.na(v) & !is.na(hh$SWC_F_MDS_2_QC) & hh$SWC_F_MDS_2_QC == 0
swc15 <- data.frame(date = hh$date, v = ifelse(q0, v, NA), q0 = q0) |> group_by(date) |>
  summarise(n_qc0_SWC15 = sum(q0), SWC15_p2 = if (sum(q0) >= MIN_QC0_HH) mean(v, na.rm = TRUE) else NA_real_, .groups = "drop")

j <- fz |>
  left_join(select(dr, date, RECO_NT_VUT, GPP_NT_VUT, P_F, temp, H_frozen), by = "date") |>
  left_join(select(sm, date, SWC_F_MDS_1_value), by = "date") |>
  left_join(select(qa, date, SWC_F_MDS_1_QC_n0, TS_F_MDS_1_QC_n0, P_F_QC_n0, P_F_n), by = "date") |>
  left_join(swc15, by = "date")
stopifnot(nrow(j) == nrow(fz), !anyDuplicated(j$date))

checks <- list(
  list(var = "SWC5 (% vol)", fz = "meanSWC5", p2 = "SWC_F_MDS_1_value", tol = 0.05, n_fz = "n_hh_SWC5", n_p2 = "SWC_F_MDS_1_QC_n0"),
  list(var = "SWC15 (% vol)", fz = "meanSWC15", p2 = "SWC15_p2", tol = 0.05, n_fz = NA, n_p2 = "n_qc0_SWC15"),
  list(var = "soil temperature 5 cm (deg C)", fz = "meanST5", p2 = "temp", tol = 0.05, n_fz = "n_hh_ST5", n_p2 = "TS_F_MDS_1_QC_n0"),
  list(var = "daily rain (mm)", fz = "sum_R", p2 = "P_F", tol = 0.1, n_fz = NA, n_p2 = "P_F_QC_n0"),
  list(var = "H (two-probe index)", fz = "meanH", p2 = "H_frozen", tol = 0.001, n_fz = NA, n_p2 = NA))

summ <- list(); types <- list(); byyr <- list()
for (ck in checks) {
  a <- j[[ck$fz]]; b <- j[[ck$p2]]; d <- b - a
  both <- is.finite(a) & is.finite(b)
  cnt_eq <- if (!is.na(ck$n_fz)) j[[ck$n_fz]] == j[[ck$n_p2]] else if (!is.na(ck$n_p2)) j[[ck$n_p2]] == 48 else rep(NA, nrow(j))
  cnt_lab <- if (!is.na(ck$n_fz)) c("HH counts equal", "HH counts differ") else if (!is.na(ck$n_p2)) c("all 48 FLUXNET HH QC = 0", "some FLUXNET HH not QC = 0") else c("", "")
  ty <- ifelse(!is.finite(a) & !is.finite(b), "in neither series",
        ifelse(is.finite(a) & !is.finite(b), "frozen only",
        ifelse(!is.finite(a) & is.finite(b), "P2 FLUXNET only",
        ifelse(abs(d) <= 1e-6, "identical (|diff| <= 1e-6)",
        paste0(ifelse(abs(d) <= ck$tol, "within tolerance", "BEYOND tolerance"),
               ifelse(is.na(cnt_eq), "", paste0("; ", ifelse(cnt_eq, cnt_lab[1], cnt_lab[2]))))))))
  tt <- as.data.frame(table(ty), stringsAsFactors = FALSE)
  types[[ck$var]] <- data.frame(variable = ck$var, difference_type = tt$ty, n_days = tt$Freq,
    max_abs_diff = vapply(tt$ty, function(t) { z <- abs(d[ty == t]); if (any(is.finite(z))) max(z, na.rm = TRUE) else NA_real_ }, 0))
  summ[[ck$var]] <- data.frame(variable = ck$var, frozen_column = ck$fz, p2_column = ck$p2, tolerance = ck$tol,
    n_days_in_period = nrow(j), n_days_compared = sum(both), n_frozen_only = sum(is.finite(a) & !is.finite(b)),
    n_p2_only = sum(!is.finite(a) & is.finite(b)), mean_diff_p2_minus_frozen = mean(d[both]),
    max_abs_diff = max(abs(d[both])), frac_within_tolerance = mean(abs(d[both]) <= ck$tol),
    frac_identical_1e6 = mean(abs(d[both]) <= 1e-6))
  byyr[[ck$var]] <- data.frame(year = j$year, both, d) |> group_by(year) |>
    summarise(n_days_compared = sum(both), mean_diff = mean(d[both]), max_abs_diff = if (any(both)) max(abs(d[both])) else NA_real_,
              frac_within_tolerance = mean(abs(d[both]) <= ck$tol), .groups = "drop") |>
    mutate(variable = ck$var, .before = 1)
}

# Pulse labels: vendored Fsoil 02 on P_F over the frozen rows (all rows, 2012-12-31 to 2020-12-30)
pf <- fz_all |> select(-max_pulse_duration, -rain_event, -days_since_rain_event) |>
  left_join(select(dr, date, P_F), by = "date")
stopifnot(all(is.finite(pf$P_F)))
pul_pf <- run_pulses(mutate(pf, sum_R = P_F) |> select(-P_F))
lab <- data.frame(date = fz_all$date, year = fz_all$year, pulse_fz = fz_all$max_pulse_duration > 0,
                  pulse_pf = pul_pf$max_pulse_duration > 0, dur_fz = fz_all$max_pulse_duration, dur_pf = pul_pf$max_pulse_duration,
                  ev_fz = fz_all$sum_R > 5, ev_pf = pul_pf$sum_R > 5) |> filter(date >= D0, date <= D1)
lab_summ <- function(df) summarise(df, n_days = n(), pulse_days_frozen = sum(pulse_fz), pulse_days_P_F = sum(pulse_pf),
  days_label_differs = sum(pulse_fz != pulse_pf), pulse_frozen_only = sum(pulse_fz & !pulse_pf),
  pulse_P_F_only = sum(!pulse_fz & pulse_pf), days_window_length_differs = sum(dur_fz != dur_pf),
  rain_event_days_frozen = sum(ev_fz), rain_event_days_P_F = sum(ev_pf), .groups = "drop")
pulse <- bind_rows(lab |> group_by(year) |> lab_summ() |> mutate(year = as.character(year)),
                   lab |> lab_summ() |> mutate(year = "2013-2020", .before = 1))

# RECO and GPP: FLUXNET NT VUT vs site-supplied, by year and Fsoil season
seas <- function(doy) ifelse(doy >= 60 & doy <= 181, "Spring", ifelse(doy >= 182 & doy <= 304, "Summer", "Winter"))
rg <- j |> mutate(season = seas(as.integer(format(date, "%j"))))
cmp <- function(df, f, s) {
  ok <- is.finite(df[[f]]) & is.finite(df[[s]]); d <- df[[f]][ok] - df[[s]][ok]
  data.frame(n_days = sum(ok), mean_fluxnet = mean(df[[f]][ok]), mean_fsoil = mean(df[[s]][ok]), mean_diff_fluxnet_minus_fsoil = mean(d),
             rmse = sqrt(mean(d^2)), ratio_of_sums_fluxnet_to_fsoil = sum(df[[f]][ok]) / sum(df[[s]][ok]),
             r = if (sum(ok) > 2) stats::cor(df[[f]][ok], df[[s]][ok]) else NA_real_)
}
rgc <- bind_rows(lapply(list(c("RECO", "RECO_NT_VUT", "meanRECO"), c("GPP", "GPP_NT_VUT", "meanGPP")), function(p) {
  bind_rows(
    lapply(sort(unique(rg$year)), function(y) cbind(variable = p[1], year = as.character(y), season = "Annual", cmp(rg[rg$year == y, ], p[2], p[3]))),
    lapply(c("Winter", "Spring", "Summer"), function(s) cbind(variable = p[1], year = "2013-2020", season = s, cmp(rg[rg$season == s, ], p[2], p[3]))),
    lapply(sort(unique(rg$year)), function(y) bind_rows(lapply(c("Winter", "Spring", "Summer"), function(s)
      cbind(variable = p[1], year = as.character(y), season = s, cmp(rg[rg$year == y & rg$season == s, ], p[2], p[3]))))),
    list(cbind(variable = p[1], year = "2013-2020", season = "Annual", cmp(rg, p[2], p[3]))))
})) |> mutate(fluxnet = ifelse(variable == "RECO", "RECO_NT_VUT_REF (daily mean of HH)", "GPP_NT_VUT_REF (daily mean of HH)"),
              fsoil = ifelse(variable == "RECO", "meanRECO (site-supplied RECO)", "meanGPP (site-supplied GPP)"), .after = variable)

rnd <- function(df) mutate(df, across(where(is.double), ~ signif(.x, 6)))
outs <- c(
  f1 <- file.path(P3_OUT_DIR, "driver_check_summary.csv"),
  f2 <- file.path(P3_OUT_DIR, "driver_check_difference_types.csv"),
  f3 <- file.path(P3_OUT_DIR, "driver_check_by_year.csv"),
  f4 <- file.path(P3_OUT_DIR, "pulse_label_check.csv"),
  f5 <- file.path(P3_OUT_DIR, "reco_gpp_check.csv"))
readr::write_csv(rnd(bind_rows(summ)), f1); readr::write_csv(rnd(bind_rows(types)), f2)
readr::write_csv(rnd(bind_rows(byyr)), f3); readr::write_csv(pulse, f4); readr::write_csv(rnd(rgc), f5)
si <- write_session_info(file.path(P3_OUT_DIR, "session_info_10.txt"))
inp <- c(p2_inputs(), list(fsoil_daily_input = paste0("~/Research/R/Fsoil_aridlands/out/derived/years_sum1_DM.csv (sha256 ", FSOIL_YS1_SHA256, ")"),
         p2_daily = "data/processed/drivers_, soil_moisture_, qa_daily_US-Wkg.csv (gitignored)",
         vendored = "R/vendor/fsoil_02_define_pulses.R (pulse labels from P_F)"))
nt <- paste("Summary statistics only; no daily values. US-Wkg 2013-01-01 to 2020-12-31 (the frozen file ends 2020-12-30).",
            "Neither series is changed. Tolerances: SWC and temperature 0.05, rain 0.1 mm (prompt); H 0.001 (chosen here).")
for (p in c(outs, si)) write_meta(rel(p), SCRIPT, inp, nt, "out/P3_bridge/session_info_10.txt", run_time)
print(bind_rows(summ)[, c("variable", "n_days_compared", "n_frozen_only", "n_p2_only", "mean_diff_p2_minus_frozen", "max_abs_diff", "frac_within_tolerance")])
print(bind_rows(types)); print(pulse)
message("Script 10 complete.")
