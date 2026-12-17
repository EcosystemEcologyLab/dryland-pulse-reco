## tests/test_bridge_step1.R — Rule 10 step 1 and Rule 13: the vendored Fsoil code, run on the
## frozen Fsoil daily inputs, reproduces the frozen Reco outputs to within 1e-8.
##
## Inputs (read-only, CLAUDE.md R1):
##   Fsoil out/derived/years_sum1_DM.csv on disk (gitignored in Fsoil), accepted by the PI by
##     its sha256 (logs/prompts/2026-12-16_P3-continued.md); the sha256 is verified first and
##     the test STOPS if it differs;
##   tracked frozen outputs at tag analysis-freeze-2026-12-16, read with `git show`.
## Checks:
##   0. vendor integrity (tests/test_vendor_integrity.R);
##   1. the vendored pulse definition (02) on the frozen daily rain gives the frozen
##      max_pulse_duration, rain_event and days_since_rain_event exactly;
##   2. 07, 07b and 19 outputs vs the frozen files: the same columns and rows; character
##      columns identical; numeric columns within 1e-8 (absolute), NA in the same places;
##      the 19 summary .md identical text. Both sides pass through a readr CSV round trip
##      ("" read as NA, as an empty cell in the frozen files is).
##   Extra (reported, not required): the per-day prediction files RECO_predictions_15/PNP,
##      which are gitignored in Fsoil and read from its working tree.
## Output: out/P3_bridge/step1_reproduction.csv (+ .meta.json, session_info_test_step1.txt).
## Run from the project root:  Rscript tests/test_bridge_step1.R   (stops on failure)

source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
source("R/fsoil_adapter.R")
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
run_time <- Sys.time()
TOL <- 1e-8
P3_OUT_DIR <- file.path(PROJECT_ROOT, "out", "P3_bridge")

source("tests/test_vendor_integrity.R")

ys1_path <- frozen_ys1_path()              # stops if the sha256 differs
message("years_sum1_DM.csv sha256 verified: ", FSOIL_YS1_SHA256)
scaling_path <- fsoil_tag_file("out/derived/reco_moisture_index_scaling.csv")

# "" and NA are both read as NA (the frozen params files store "no parameter at a bound" as an empty cell)
roundtrip <- function(df) readr::read_csv(I(readr::format_csv(df, na = "NA")), show_col_types = FALSE, na = c("", "NA"))
compare <- function(name, got, ref, required = TRUE) {
  got <- roundtrip(got); ref <- roundtrip(ref)
  base <- data.frame(output = name, required = required, nrow_got = nrow(got), nrow_ref = nrow(ref),
                     same_columns = identical(names(got), names(ref)))
  if (!base$same_columns || nrow(got) != nrow(ref))
    return(cbind(base, n_numeric_cols = NA, max_abs_diff = NA, max_rel_diff = NA, char_mismatches = NA, na_mismatches = NA, pass = FALSE))
  num <- names(ref)[vapply(ref, is.numeric, TRUE) & vapply(got, is.numeric, TRUE)]
  oth <- setdiff(names(ref), num)
  d <- unlist(lapply(num, function(k) abs(got[[k]] - ref[[k]])))
  rel <- unlist(lapply(num, function(k) abs(got[[k]] - ref[[k]]) / pmax(abs(ref[[k]]), 1e-300)))
  nam <- sum(vapply(num, function(k) sum(is.na(got[[k]]) != is.na(ref[[k]])), 0))
  chm <- sum(vapply(oth, function(k) { a <- as.character(got[[k]]); b <- as.character(ref[[k]])
                                       sum(xor(is.na(a), is.na(b)) | (!is.na(a) & !is.na(b) & a != b)) }, 0))
  mx <- if (length(d) && any(is.finite(d))) max(d, na.rm = TRUE) else 0
  cbind(base, n_numeric_cols = length(num), max_abs_diff = mx,
        max_rel_diff = if (length(rel) && any(is.finite(rel))) max(rel[is.finite(rel)], na.rm = TRUE) else 0,
        char_mismatches = chm, na_mismatches = nam, pass = mx <= TOL && chm == 0 && nam == 0)
}

ys1 <- readr::read_csv(ys1_path, show_col_types = FALSE)

## 1. Pulse definition (02) on the frozen daily rain
pul <- run_pulses(dplyr::select(ys1, -max_pulse_duration, -rain_event, -days_since_rain_event))
res <- list(compare("02: years_sum1 pulse columns (max_pulse_duration, rain_event, days_since_rain_event)",
                    pul[, c("date", "max_pulse_duration", "rain_event", "days_since_rain_event")],
                    ys1[, c("date", "max_pulse_duration", "rain_event", "days_since_rain_event")]))

## 2. Reco models and pulse share
t0 <- Sys.time()
r <- run_reco_models(ys1_path, scaling_path)
message(sprintf("Vendored 07, 07b, 19, 116 ran in %.1f min", as.numeric(difftime(Sys.time(), t0, units = "mins"))))
tracked <- c("metrics_RECO_15.csv", "params_RECO_15.csv", "reco_threshold_grid.csv", "reco_threshold_selected.csv",
             "reco_threshold_cv_folds.csv", "metrics_RECO_PNP.csv", "params_RECO_PNP.csv", "reco_pnp_cv_folds.csv",
             "pulse_share_by_season.csv", "pulse_share_by_season_pooled.csv", "pulse_share_timing_decomposition.csv")
for (f in tracked) {
  k <- paste0("out/derived/", f)
  ref <- readr::read_csv(fsoil_tag_file(k), show_col_types = FALSE)
  res[[length(res) + 1]] <- compare(k, r$captured[[k]], ref)
}
md_ref <- readLines(fsoil_tag_file("out/derived/pulse_share_by_season_summary.md"), warn = FALSE)
md_got <- r$captured[["out/derived/pulse_share_by_season_summary.md"]]
res[[length(res) + 1]] <- data.frame(output = "out/derived/pulse_share_by_season_summary.md", required = TRUE,
  nrow_got = length(md_got), nrow_ref = length(md_ref), same_columns = NA, n_numeric_cols = NA, max_abs_diff = NA,
  max_rel_diff = NA, char_mismatches = sum(md_got != md_ref), na_mismatches = NA, pass = identical(md_got, md_ref))
for (f in c("RECO_predictions_15.csv", "RECO_predictions_PNP.csv")) {
  k <- paste0("out/derived/", f)
  ref <- readr::read_csv(file.path(FSOIL_REPO, k), show_col_types = FALSE)
  res[[length(res) + 1]] <- compare(paste0(k, " (extra: gitignored in Fsoil, read from its working tree)"),
                                    r$captured[[k]], ref, required = FALSE)
}
out <- dplyr::bind_rows(res)
out$tolerance <- TOL
f1 <- file.path(P3_OUT_DIR, "step1_reproduction.csv"); readr::write_csv(out, f1, na = "")
si <- write_session_info(file.path(P3_OUT_DIR, "session_info_test_step1.txt"))
inp <- list(fsoil_daily_input = paste0("~/Research/R/Fsoil_aridlands/out/derived/years_sum1_DM.csv (sha256 ", FSOIL_YS1_SHA256, ")"),
            fsoil_frozen_outputs = paste0("out/derived/*.csv at tag ", FSOIL_TAG, " (", FSOIL_TAG_COMMIT, ") via git show"),
            vendored_code = "R/vendor/ (R/09_vendor_fsoil.R); adapter R/fsoil_adapter.R")
nt <- paste("Comparison statistics only; no daily values. Tolerance 1e-8 absolute on numeric columns.",
            "Warnings raised by the vendored code:", if (length(r$warnings)) paste(unique(r$warnings), collapse = " | ") else "none")
for (p in c(f1, si)) write_meta(rel(p), "tests/test_bridge_step1.R", inp, nt, "out/P3_bridge/session_info_test_step1.txt", run_time)
print(out[, c("output", "required", "max_abs_diff", "char_mismatches", "na_mismatches", "pass")], row.names = FALSE)
req <- out[out$required, ]
if (!all(req$pass)) stop("Bridge step 1 FAILED: ", paste(req$output[!req$pass], collapse = "; "))
message(sprintf("Bridge step 1 PASSED: %d required outputs reproduced; largest absolute difference %.3g (tolerance %g).",
                nrow(req), max(req$max_abs_diff, na.rm = TRUE), TOL))
