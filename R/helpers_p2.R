## R/helpers_p2.R — shared helpers for the P2 scripts (R/03 to R/07).
## Sourced after config/pipeline_config.R. No data values are written to out/.

suppressPackageStartupMessages({ library(dplyr); library(readr) })

P2_OUT_DIR     <- file.path(PROJECT_ROOT, "out", "P2_qaqc")
PROCESSED_DIR  <- file.path(PROJECT_ROOT, "data", "processed")   # gitignored
dir.create(P2_OUT_DIR, recursive = TRUE, showWarnings = FALSE)
dir.create(PROCESSED_DIR, recursive = TRUE, showWarnings = FALSE)

HH_PER_DAY      <- 48L    # every site is half-hourly (P1 report)
MEASURED_FRAC   <- 0.50   # Rule 3: at least 50% of the day's half-hours have QC = 0
MIN_HH_PRESENT  <- 24L    # Rule 3 / Fsoil Rule 16: soil moisture and soil temperature
MIN_QC0_HH      <- ceiling(MEASURED_FRAC * HH_PER_DAY)   # = 24

MOISTURE_SITES  <- c(SITE_GROUPS$core, SITE_GROUPS$sensitivity)   # Rule 14
SECONDARY_SITES <- SITE_GROUPS$secondary

inventory <- function() utils::read.csv(file.path(P1_OUT_DIR, "file_inventory.csv"), stringsAsFactors = FALSE)

site_file <- function(site, dataset, res) {
  inv <- inventory()
  p <- inv$path[inv$site_id == site & inv$dataset == dataset & inv$time_resolution %in% res]
  if (length(p) != 1) stop("Expected one ", dataset, "/", paste(res, collapse = "|"), " file for ", site)
  f <- file.path(PROJECT_ROOT, p)
  if (!file.exists(f)) stop("Missing input: ", f)
  f
}

hh_header <- function(site) strsplit(readLines(site_file(site, "FLUXMET", "HH"), n = 1), ",", fixed = TRUE)[[1]]

#' Read selected FLUXMET_HH columns. Missing (-9999) -> NA. Timestamps kept as
#' character YYYYMMDDHHMM; `date` = calendar date of TIMESTAMP_START (as in Fsoil).
read_hh <- function(site, cols) {
  hdr <- hh_header(site)
  keep <- intersect(unique(c("TIMESTAMP_START", "TIMESTAMP_END", cols)), hdr)
  x <- readr::read_csv(site_file(site, "FLUXMET", "HH"), col_select = dplyr::all_of(keep),
                       col_types = readr::cols(TIMESTAMP_START = "c", TIMESTAMP_END = "c", .default = "d"),
                       na = c("-9999", "NA", ""), progress = FALSE, show_col_types = FALSE)
  x$date <- as.Date(substr(x$TIMESTAMP_START, 1, 8), "%Y%m%d")
  x
}

#' BIFVARINFO_HH entries (one row per variable group): varname, height_m, unit.
read_varinfo <- function(site) {
  b <- utils::read.csv(site_file(site, "BIFVARINFO", "HH"), stringsAsFactors = FALSE, colClasses = "character")
  vi <- b[b$VARIABLE_GROUP == "GRP_VAR_INFO", ]
  do.call(rbind, lapply(split(vi, vi$GROUP_ID), function(g) {
    v <- stats::setNames(g$DATAVALUE, g$VARIABLE)
    data.frame(varname = unname(v["VAR_INFO_VARNAME"]), height_m = suppressWarnings(as.numeric(unname(v["VAR_INFO_HEIGHT"]))),
               unit = unname(v["VAR_INFO_UNIT"]), stringsAsFactors = FALSE)
  }))
}

#' Replace this script's earlier rows in a log, then append the new ones
#' (so reruns do not duplicate entries). `key` is the log's script column.
write_log_rows <- function(path, rows, script, key) {
  old <- utils::read.csv(path, stringsAsFactors = FALSE, colClasses = "character")
  old <- old[old[[key]] != script, , drop = FALSE]
  rows <- as.data.frame(lapply(rows, as.character), stringsAsFactors = FALSE)
  out <- rbind(old, rows[, names(old), drop = FALSE])
  utils::write.csv(out, path, row.names = FALSE, na = "")
}
log_exclusions <- function(rows, script) write_log_rows("logs/exclusion_log.csv", rows, script, "excluded_by")
log_unknowns   <- function(rows, script) write_log_rows("logs/unknown_log.csv", rows, script, "script")

p2_inputs <- function(extra = list()) {
  man <- utils::read.csv(SITE_MANIFEST_PATH, stringsAsFactors = FALSE)
  c(list(fluxnet_files = "data/extracted/<product>/ FLUXMET_HH and BIFVARINFO_HH (gitignored; see out/P1_retrieval/file_inventory.csv)",
         snapshot = "fluxnet-annual-2026/data/snapshots/fluxnet_shuttle_snapshot_20260920T102211.csv @ b9895555f20f69febe0ee30f7c7430bd39b4ce01",
         site_dois = stats::setNames(as.list(paste0("https://doi.org/", man$product_id)), man$site_id)), extra)
}

rel <- function(p) sub(paste0(PROJECT_ROOT, "/"), "", p, fixed = TRUE)
