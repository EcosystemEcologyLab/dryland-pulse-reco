## R/14_p4_check_wkg.R — P4 check: the primary US-Wkg run restricted to 2013-2020 with H_frozen
## against P3 bridge step 3 (out/P3_bridge/bridge_*.csv), tolerance 1e-8.
##
## Two runs through the P4 code path (R/p4_engine.R: p4_site_input, p4_run_models, p4_collect):
##   (1) AS SPECIFIED: primary settings, US-Wkg 2013-01-01..2020-12-31, X = P2 H_frozen,
##       X_ref = P2 H_frozen_ref (the frozen Fsoil H_ref), pulses from P_F computed on the whole
##       driver record (as in every P4 run) and then restricted.
##   (2) DIAGNOSTIC, same code path with the step 3 inputs exactly: rows 2013-01-01..2020-12-30
##       (the frozen rows), X = the frozen Fsoil meanH, X_ref = frozen H_ref, pulses computed from
##       2013-01-01 on. Separates input differences from code-path differences.
## Also checks the R/19 replication in p4_r19_blocks() against the vendored R/19 output on (2).
##
## Run from the project root:  Rscript R/14_p4_check_wkg.R
## Outputs: out/P4_fits/checks/wkg_2013_2020_vs_p3_step3.csv, input_differences.csv,
##          r19_replication.csv, session_info_14.txt; each with a .meta.json

source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
source("R/fsoil_adapter.R")
source("R/p4_engine.R")
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
run_time <- Sys.time()
SCRIPT <- "R/14_p4_check_wkg.R"
OUT <- file.path(P4_OUT_DIR, "checks"); dir.create(OUT, recursive = TRUE, showWarnings = FALSE)
TOL <- 1e-8

p3m <- readr::read_csv("out/P3_bridge/bridge_metrics.csv", show_col_types = FALSE) |> filter(step == "3")
p3p <- readr::read_csv("out/P3_bridge/bridge_params.csv", show_col_types = FALSE) |> filter(step == "3")
p3f <- readr::read_csv("out/P3_bridge/bridge_cutoff_folds.csv", show_col_types = FALSE) |> filter(step == "3")
fz  <- readr::read_csv(frozen_ys1_path(), show_col_types = FALSE)
sm  <- readr::read_csv(file.path(PROCESSED_DIR, "soil_moisture_US-Wkg.csv"), show_col_types = FALSE)
H_REF_FROZEN <- readr::read_csv(fsoil_tag_file("out/derived/reco_moisture_index_scaling.csv"), show_col_types = FALSE)$H_ref[1]
stopifnot(abs(sm$H_frozen_ref[1] - H_REF_FROZEN) < 1e-12)

inp1 <- p4_site_input("US-Wkg", "primary", period = c("2013-01-01", "2020-12-31"), x_col = "H_frozen", x_ref = sm$H_frozen_ref[1])
inp2 <- p4_site_input("US-Wkg", "primary", period = c("2013-01-01", "2020-12-30"), x_ref = H_REF_FROZEN, pulses_after_restrict = TRUE)
inp2$ys1$meanH <- fz$meanH[match(inp2$ys1$date, fz$date)]
runs <- list("(1) as specified" = inp1, "(2) diagnostic: step 3 inputs" = inp2)

compare <- function(label, x) {
  met <- x$metrics; par <- x$params; cut <- x$cutoffs
  mm <- inner_join(select(met, model, N, RMSE, R2, MBE, AIC, CV_RMSE, cutoff), select(p3m, model, N, RMSE, R2, MBE, AIC, CV_RMSE, cutoff),
                   by = "model", suffix = c("", "_p3"))
  rows <- list()
  for (k in c("N", "RMSE", "R2", "MBE", "AIC", "CV_RMSE", "cutoff"))
    rows[[k]] <- data.frame(table = "metrics", quantity = k, max_abs_diff = max(abs(mm[[k]] - mm[[paste0(k, "_p3")]]), na.rm = TRUE))
  key <- function(d) paste(d$analysis_model, d$model)
  pp <- inner_join(mutate(par, key = key(par)), mutate(p3p, key = paste(analysis, model)), by = "key", suffix = c("", "_p3"))
  stopifnot(nrow(pp) == nrow(p3p))
  for (k in c("n_obs", "Fref", "Fref_se", "a", "a_se", "b4", "b4_se", "n", "n_se", "RSS", "AIC"))
    rows[[paste0("p_", k)]] <- data.frame(table = "params", quantity = k, max_abs_diff = max(abs(pp[[k]] - pp[[paste0(k, "_p3")]])))
  fc <- inner_join(filter(cut, fold == "nested CV") |> select(year, cutoff, test_rmse), select(p3f, year, threshold_fold_cutoff, threshold_fold_test_rmse), by = "year")
  rows$fold_cut <- data.frame(table = "cutoffs", quantity = "fold cutoffs", max_abs_diff = max(abs(fc$cutoff - fc$threshold_fold_cutoff)))
  rows$fold_rmse <- data.frame(table = "cutoffs", quantity = "fold test RMSE (threshold)", max_abs_diff = max(abs(fc$test_rmse - fc$threshold_fold_test_rmse)))
  bind_rows(rows) |> mutate(run = label, .before = 1) |> mutate(tolerance = TOL, pass = max_abs_diff <= TOL)
}
res <- list(); cmp <- list()
for (nm in names(runs)) {
  r <- p4_run_models(runs[[nm]])
  res[[nm]] <- p4_collect("US-Wkg", "primary", runs[[nm]], r)
  cmp[[nm]] <- compare(nm, res[[nm]])
}
cmp <- bind_rows(cmp)

# What differs between the inputs of (1) and of P3 step 3 (= the inputs of (2))
a <- inp1$ys1; b <- inp2$ys1
j <- full_join(select(a, date, H1 = meanH, P1 = max_pulse_duration), select(b, date, H2 = meanH, P2 = max_pulse_duration), by = "date")
idiff <- data.frame(
  difference = c("days in (1) but not in step 3", "days where H differs (|diff| > 1e-12)", "max |H diff|",
                 "days where the pulse label differs", "days where the pulse window length differs"),
  value = c(sum(is.na(j$H2) & !is.na(j$date)), sum(abs(j$H1 - j$H2) > 1e-12, na.rm = TRUE), max(abs(j$H1 - j$H2), na.rm = TRUE),
            sum((j$P1 > 0) != (j$P2 > 0), na.rm = TRUE), sum(j$P1 != j$P2, na.rm = TRUE)),
  detail = c(paste(format(j$date[is.na(j$H2)]), collapse = " "), paste(format(j$date[which(abs(j$H1 - j$H2) > 1e-12)]), collapse = " "), "",
             paste(format(j$date[which((j$P1 > 0) != (j$P2 > 0))]), collapse = " "), paste(format(j$date[which(j$P1 != j$P2)]), collapse = " ")))

# R/19 replication: vendored R/19 vs p4_r19_blocks on the (2) input (all of it is 2013-2020)
v19 <- run_vendored("fsoil_19_pulse_share_by_season.R", list("out/derived/years_sum1_DM.csv" = temp_csv(inp2$ys1)))
mine <- p4_r19_blocks(inp2$ys1)
cmp_tab <- function(nm, g, m) {
  g <- as.data.frame(g); m <- as.data.frame(m)
  num <- names(g)[vapply(g, is.numeric, TRUE)]
  data.frame(output = nm, same_rows = nrow(g) == nrow(m),
             max_abs_diff = max(vapply(num, function(k) max(abs(g[[k]] - m[[k]]), na.rm = TRUE), 0)))
}
r19 <- bind_rows(cmp_tab("pulse_share_by_season (by year and season)", v19$.captured[["out/derived/pulse_share_by_season.csv"]], mine$by_year_season),
                 cmp_tab("pulse_share_by_season_pooled (with bootstrap CI)", v19$.captured[["out/derived/pulse_share_by_season_pooled.csv"]], mine$pooled)) |>
  mutate(pass = same_rows & max_abs_diff <= 1e-12)

f1 <- file.path(OUT, "wkg_2013_2020_vs_p3_step3.csv"); readr::write_csv(cmp, f1)
f2 <- file.path(OUT, "input_differences.csv"); readr::write_csv(idiff, f2)
f3 <- file.path(OUT, "r19_replication.csv"); readr::write_csv(r19, f3)
si <- write_session_info(file.path(OUT, "session_info_14.txt"))
inp <- c(p2_inputs(), list(p3_step3 = "out/P3_bridge/bridge_metrics.csv, bridge_params.csv, bridge_cutoff_folds.csv (step 3)",
                           fsoil_daily_input = paste0("years_sum1_DM.csv (sha256 ", FSOIL_YS1_SHA256, "): meanH for run (2)")))
nt <- "Comparison statistics only. (1) is the check as specified; (2) feeds the P4 code path the exact P3 step 3 inputs."
for (p in c(f1, f2, f3, si)) write_meta(rel(p), SCRIPT, inp, nt, rel(si), run_time)
print(cmp, row.names = FALSE); print(idiff[, 1:2]); print(r19)
message("Script 14 complete.")
