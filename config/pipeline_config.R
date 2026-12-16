# config/pipeline_config.R — settings for dryland-pulse-reco (P1 retrieval onward)
#
# Conventions follow EcosystemEcologyLab/fluxnet-annual-2026 R/pipeline_config.R
# (commit b9895555f20f69febe0ee30f7c7430bd39b4ce01), adapted for this repo:
#   - every path is set explicitly inside this repository; nothing is read from
#     FLUXNET_DATA_ROOT or any other variable that could point elsewhere;
#   - no setting points into fluxnet-annual-2026 or to any DuckDB file;
#   - extraction keeps half-hourly/hourly (h) and daily (d) files.
# Credentials are read from the environment only (AMERIFLUX_USER_NAME,
# AMERIFLUX_USER_EMAIL, AMERIFLUX_INTENDED_USE, as in the annual repo). Their
# values are never printed, written to a file, or logged.
#
# Source this file from the project root: source("config/pipeline_config.R").

if (!file.exists(file.path("config", "pipeline_config.R")) ||
    !file.exists(file.path("config", "site_manifest.csv"))) {
  stop("Run from the dryland-pulse-reco project root (config/pipeline_config.R not found).")
}

PROJECT_ROOT <- getwd()

# fluxnet-shuttle version, pinned to the value in fluxnet-annual-2026
# R/pipeline_config.R (default of FLUXNET_SHUTTLE_VERSION there). The shuttle is
# installed from its git tag 0.3.7 into this repo's own virtualenv
# (R/00_install_shuttle.R); the annual repo's virtualenvs are never used.
FLUXNET_SHUTTLE_VERSION <- "0.3.7.post0+dirty"
FLUXNET_SHUTTLE_GIT_REF <- "0.3.7"
FLUXNET_SHUTTLE_VENV    <- file.path(PROJECT_ROOT, ".venv-fluxnet-shuttle")

# Site manifest: rows for the 13 project sites copied from the annual repo's
# pinned snapshot data/snapshots/fluxnet_shuttle_snapshot_20260920T102211.csv.
SITE_MANIFEST_PATH <- file.path(PROJECT_ROOT, "config", "site_manifest.csv")

# Resolutions to extract (flux_extract() codes): h = HH/HR, d = DD.
FLUXNET_EXTRACT_RESOLUTIONS <- strsplit("h d", "\\s+")[[1]]

# Data paths, explicitly in this repository (both gitignored).
FLUXNET_DOWNLOAD_DIR <- file.path(PROJECT_ROOT, "data", "raw")
FLUXNET_EXTRACT_DIR  <- file.path(PROJECT_ROOT, "data", "extracted")
# flux_listall() snapshot cache, kept in this repo (the package default is a
# user-wide cache shared with other projects, which it prunes).
FLUXNET_LISTALL_CACHE <- file.path(FLUXNET_DOWNLOAD_DIR, "listall_cache")

# ZIPs are kept after extraction (conservative; the annual repo deletes them).
FLUXNET_DELETE_ZIPS <- FALSE

# Report folder for P1 (metadata, reports and summary tables only; never daily
# or half-hourly values).
P1_OUT_DIR <- file.path(PROJECT_ROOT, "out", "P1_retrieval")

SITE_GROUPS <- list(
  core        = c("US-Wkg", "US-Whs", "US-SRG", "US-SRM"),
  secondary   = c("US-CMW", "US-Mpj", "US-Seg", "US-Ses", "US-Vcm", "US-Vcp", "US-Wjs"),
  sensitivity = c("US-LS1", "US-LS2")
)
SITE_IDS <- unlist(SITE_GROUPS, use.names = FALSE)

# Use this repo's shuttle virtualenv for reticulate. Must run before Python is
# initialised; ~/.Renviron may point RETICULATE_PYTHON at a shared virtualenv.
# (Do not normalizePath(): that resolves the venv symlink and loses the venv.)
Sys.setenv(RETICULATE_PYTHON = file.path(FLUXNET_SHUTTLE_VENV, "bin", "python"))

#' Check the configuration. Stops on fatal problems, warns otherwise.
check_pipeline_config <- function(require_credentials = TRUE) {
  # Credentials: presence only, never values.
  for (v in c("AMERIFLUX_USER_NAME", "AMERIFLUX_USER_EMAIL")) {
    if (!nzchar(trimws(Sys.getenv(v)))) {
      if (require_credentials) stop(v, " is not set in the environment.")
      warning(v, " is not set in the environment.")
    }
  }
  if (!nzchar(trimws(Sys.getenv("AMERIFLUX_INTENDED_USE")))) {
    message("AMERIFLUX_INTENDED_USE is not set; the fluxnet package default applies.")
  }

  # Paths must stay inside this repo and away from any DuckDB.
  paths <- c(SITE_MANIFEST_PATH, FLUXNET_DOWNLOAD_DIR, FLUXNET_EXTRACT_DIR,
             FLUXNET_LISTALL_CACHE, FLUXNET_SHUTTLE_VENV, P1_OUT_DIR)
  outside <- paths[!startsWith(paths, PROJECT_ROOT)]
  if (length(outside)) stop("Path(s) outside this repo: ", paste(outside, collapse = ", "))
  if (any(grepl("fluxnet-annual-2026|duckdb", paths, ignore.case = TRUE))) {
    stop("A configured path points to fluxnet-annual-2026 or a DuckDB file.")
  }
  if (nzchar(Sys.getenv("FLUXNET_DATA_ROOT"))) {
    warning("FLUXNET_DATA_ROOT is set in the environment; this repo ignores it.")
  }

  # Shuttle version.
  exe <- file.path(FLUXNET_SHUTTLE_VENV, "bin", "fluxnet-shuttle")
  installed <- if (file.exists(exe)) {
    trimws(sub("^.*\\s+", "", system2(exe, "--version", stdout = TRUE, stderr = FALSE)[1]))
  } else NA_character_
  if (is.na(installed)) {
    stop("fluxnet-shuttle not found in ", FLUXNET_SHUTTLE_VENV, "; run R/00_install_shuttle.R.")
  }
  if (!identical(installed, FLUXNET_SHUTTLE_VERSION)) {
    warning("Installed fluxnet-shuttle version (", installed, ") does not match ",
            "FLUXNET_SHUTTLE_VERSION (", FLUXNET_SHUTTLE_VERSION, ").")
  } else {
    message("fluxnet-shuttle version OK: ", installed)
  }

  valid <- c("y", "m", "w", "d", "h")
  if (length(setdiff(FLUXNET_EXTRACT_RESOLUTIONS, valid))) stop("Invalid extract resolution(s).")

  man <- utils::read.csv(SITE_MANIFEST_PATH, stringsAsFactors = FALSE)
  miss <- setdiff(SITE_IDS, man$site_id)
  if (length(miss)) stop("Site(s) missing from the manifest: ", paste(miss, collapse = ", "))

  message("Manifest: ", SITE_MANIFEST_PATH, " (", nrow(man), " sites)")
  message("Download dir: ", FLUXNET_DOWNLOAD_DIR)
  message("Extract dir: ", FLUXNET_EXTRACT_DIR)
  message("Extract resolutions: ", paste(FLUXNET_EXTRACT_RESOLUTIONS, collapse = " "))
  message("Delete ZIPs after extraction: ", FLUXNET_DELETE_ZIPS)
  invisible(installed)
}
