## R/fsoil_adapter.R — adapter for the vendored Fsoil code in R/vendor/ (Rule 13).
## NOT vendored code: this file holds everything needed to run the vendored scripts here
## without editing them.
##
## run_vendored() evaluates one vendored script in a fresh environment in which:
##   source()      of ".../00_setup.R" loads R/vendor/fsoil_00_setup.R into the same env;
##   read_csv()    of a Fsoil path (e.g. "out/derived/years_sum1_DM.csv") reads the file
##                 mapped to that path in `inputs` (stops if unmapped);
##   write_csv(), writeLines(<path>)  are captured in env$.captured (nothing is written);
##   ggsave(), dir.create()  do nothing (no figures, no Fsoil folders created here);
##   warnings      are recorded in env$.warnings and re-raised as messages.
## The vendored logic (fits, bounds, starts, seeds, switches, CV, metrics) is untouched.
##
## run_reco_models() runs 07, 07b, 19 and the 116 excerpt on one daily input file and one
## H scaling file, and returns the captured tables and the fitted objects.
## Sourced by tests/test_bridge_step1.R and R/11_bridge_steps.R.

# Packages the vendored code needs (fsoil_00_setup.R loads them with require() from a vector,
# which renv cannot see). minpack.lm 1.2-4 (the version in Fsoil's lockfile) was added to this
# repo's renv in P3 for fit_nlsLM(); the others were already locked. ggpubr and broom, also
# required by 00_setup, are not used by the Reco code and are not installed.
for (.p in c("minpack.lm", "dplyr", "tidyr", "readr", "lubridate", "ggplot2", "purrr", "stringr", "scales", "rlang"))
  if (!requireNamespace(.p, quietly = TRUE)) stop("Package needed by R/vendor/: ", .p)
stopifnot(utils::packageVersion("minpack.lm") == "1.2.4")
invisible(minpack.lm::nls.lm.control)   # explicit reference so renv records minpack.lm

VENDOR_DIR <- file.path("R", "vendor")
FSOIL_REPO <- path.expand("~/Research/R/Fsoil_aridlands")
FSOIL_TAG  <- "analysis-freeze-2026-12-16"
FSOIL_TAG_COMMIT <- "e7e928457890c190fe351f8a2b468c7d27c99031"
# On-disk years_sum1_DM.csv (gitignored in Fsoil), accepted by the PI on 2026-12-16
# (logs/prompts/2026-12-16_P3-continued.md) by this sha256 (out/P3_bridge/fsoil_provenance_check.csv).
FSOIL_YS1_PATH   <- file.path(FSOIL_REPO, "out", "derived", "years_sum1_DM.csv")
FSOIL_YS1_SHA256 <- "7d47365aa407fd65252aa007598acfcb0b80f5cef3545fe0d8d8261173c553d6"

#' Path to the frozen daily input, after verifying its sha256. Stops if it differs.
frozen_ys1_path <- function() {
  h <- unname(tools::sha256sum(FSOIL_YS1_PATH))
  if (!identical(h, FSOIL_YS1_SHA256))
    stop("STOP: years_sum1_DM.csv sha256 is ", h, ", not the accepted ", FSOIL_YS1_SHA256, ".")
  FSOIL_YS1_PATH
}

#' Copy a tracked Fsoil file at the tag to a temp file (git show; read-only) and return its path.
fsoil_tag_file <- function(path) {
  tmp <- tempfile(fileext = paste0(".", tools::file_ext(path)))
  st <- system2("git", c("-C", shQuote(FSOIL_REPO), "show", shQuote(paste0(FSOIL_TAG, ":", path))), stdout = tmp)
  if (st != 0) stop("git show failed for ", FSOIL_TAG, ":", path)
  tmp
}

#' Evaluate a vendored script (file name in R/vendor/) with redirected I/O.
#' @param inputs named list: Fsoil path (as written in the script) -> local file to read.
#' @param objects named list of objects to define in the environment first.
#' @param setup_first source the vendored 00_setup.R into the env before the script
#'   (for the 116 excerpt, which has no source() line of its own).
#' @param after_setup optional function(env), called right after the vendored 00_setup.R has
#'   been sourced into env (P4: holds a = 0 at the secondary sites; see p4_fix_a_zero()).
run_vendored <- function(script, inputs = list(), objects = list(), setup_first = FALSE, quiet = TRUE,
                         after_setup = NULL) {
  env <- new.env(parent = globalenv())
  env$.captured <- list(); env$.warnings <- character(0)
  env$source <- function(file, ...) {
    if (basename(file) != "00_setup.R") stop("adapter: unexpected source() of ", file)
    base::source(file.path(VENDOR_DIR, "fsoil_00_setup.R"), local = env)
    if (!is.null(after_setup)) after_setup(env)
  }
  env$read_csv <- function(file, ...) {
    if (!file %in% names(inputs)) stop("adapter: no input mapped for read_csv('", file, "')")
    readr::read_csv(inputs[[file]], ...)
  }
  env$write_csv <- function(x, file, ...) { env$.captured[[file]] <- x; invisible(x) }
  env$writeLines <- function(text, con = stdout(), ...) {
    if (is.character(con)) { env$.captured[[con]] <- text; invisible(NULL) } else base::writeLines(text, con, ...)
  }
  env$ggsave <- function(...) invisible(NULL)
  env$dir.create <- function(...) invisible(FALSE)
  for (nm in names(objects)) assign(nm, objects[[nm]], envir = env)
  run <- function() {
    if (setup_first) base::source(file.path(VENDOR_DIR, "fsoil_00_setup.R"), local = env)
    base::source(file.path(VENDOR_DIR, script), local = env)
  }
  withCallingHandlers({
    if (quiet) suppressMessages(utils::capture.output(run(), type = "output")) else run()
  }, warning = function(w) {
    msg <- conditionMessage(w)
    # package-loading warnings from 00_setup's require() of packages not used by the Reco code
    if (!grepl("there is no package called", msg)) env$.warnings <- c(env$.warnings, msg)
    invokeRestart("muffleWarning")
  })
  env
}

#' Write a data frame to a temp CSV with readr (the format the vendored scripts read).
temp_csv <- function(df) { f <- tempfile(fileext = ".csv"); readr::write_csv(df, f, na = "NA"); f }

#' Run the vendored pulse definition (02) on a daily table with `date` and `sum_R`.
#' Returns the captured years_sum1 table (input columns + max_pulse_duration,
#' rain_event, days_since_rain_event).
run_pulses <- function(summary_df) {
  e <- run_vendored("fsoil_02_define_pulses.R", inputs = list("out/derived/USWkg12_20_summary.csv" = temp_csv(summary_df)))
  e$.captured[["out/derived/years_sum1_DM.csv"]]
}

#' Run 07 (Mean + threshold), 07b (P-NP), 19 (observed pulse share) and the 116 excerpt
#' (observed and predicted annual pulse share) on one daily input.
run_reco_models <- function(ys1_path, scaling_path, quiet = TRUE) {
  inp <- list("out/derived/years_sum1_DM.csv" = ys1_path, "out/derived/reco_moisture_index_scaling.csv" = scaling_path)
  e07  <- run_vendored("fsoil_07_threshold15_RECO.R", inp, quiet = quiet)
  e07b <- run_vendored("fsoil_07b_pnp_RECO.R", inp, quiet = quiet)
  e19  <- run_vendored("fsoil_19_pulse_share_by_season.R", inp, quiet = quiet)
  p15  <- temp_csv(e07$.captured[["out/derived/RECO_predictions_15.csv"]])
  ppnp <- temp_csv(e07b$.captured[["out/derived/RECO_predictions_PNP.csv"]])
  e116 <- run_vendored("fsoil_116_pulse_fracs_excerpt.R",
                       inputs = list(pred15 = p15, predPNP = ppnp, obs = ys1_path),
                       objects = list(f_pred15 = "pred15", f_predPNP = "predPNP", f_obs = "obs"),
                       setup_first = TRUE, quiet = quiet)
  list(e07 = e07, e07b = e07b, e19 = e19, e116 = e116,
       captured = c(e07$.captured, e07b$.captured, e19$.captured),
       warnings = c(e07$.warnings, e07b$.warnings, e19$.warnings, e116$.warnings))
}
