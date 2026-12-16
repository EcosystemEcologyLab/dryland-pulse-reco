## R/01_retrieve.R — P1: list, download and extract FLUXNET HH/HR and DD data
## for the 13 project sites. No analysis.
##
## Run from the project root:  Rscript R/01_retrieve.R
## Inputs : config/site_manifest.csv (rows of the annual repo's pinned shuttle
##          snapshot fluxnet_shuttle_snapshot_20260920T102211.csv)
## Outputs: data/raw/*.zip, data/extracted/ (gitignored; data, never committed)
##          out/P1_retrieval/retrieval_status.csv  (per-site status, sizes)
##          out/P1_retrieval/listall_vs_manifest.csv (live listing vs pinned manifest)
##          out/P1_retrieval/file_inventory.csv     (flux_discover_files(), relative paths)
##          out/P1_retrieval/check_pipeline_config.txt, session_info_01.txt
##          each with a .meta.json. No daily or half-hourly values go to out/.
## Download links come from the pinned manifest, not the live listing.
## A failed site is retried once; a second failure is logged to
## logs/unknown_log.csv and the run continues.

source("config/pipeline_config.R")
source("R/helpers_meta.R")

run_time <- Sys.time()
dir.create(P1_OUT_DIR, recursive = TRUE, showWarnings = FALSE)

# ── 1. Configuration check: print every warning ───────────────────────────────
cfg_warnings <- character(0)
cfg_messages <- character(0)
shuttle_version_installed <- withCallingHandlers(
  check_pipeline_config(require_credentials = TRUE),
  warning = function(w) {
    cfg_warnings <<- c(cfg_warnings, conditionMessage(w))
    message("WARNING (check_pipeline_config): ", conditionMessage(w))
    invokeRestart("muffleWarning")
  },
  message = function(m) {
    cfg_messages <<- c(cfg_messages, trimws(conditionMessage(m)))
  }
)
cfg_txt <- file.path(P1_OUT_DIR, "check_pipeline_config.txt")
writeLines(c("check_pipeline_config() output", "", "Messages:", cfg_messages, "",
             "Warnings:", if (length(cfg_warnings)) cfg_warnings else "(none)"), cfg_txt)

suppressMessages(library(fluxnet))

manifest <- utils::read.csv(SITE_MANIFEST_PATH, stringsAsFactors = FALSE, check.names = FALSE)
snapshot_cols <- setdiff(names(manifest), c("site_group", "source_path", "source_commit"))
manifest <- manifest[match(SITE_IDS, manifest$site_id), ]

log_unknown <- function(site, item, question) {
  row <- data.frame(date = format(Sys.Date()), site = site, item = item,
                    question = question, script = "R/01_retrieve.R")
  utils::write.table(row, "logs/unknown_log.csv", sep = ",", append = TRUE,
                     col.names = FALSE, row.names = FALSE, qmethod = "double")
}

# ── 2. flux_listall(): live listing, compared with the pinned manifest ────────
listall <- tryCatch(
  flux_listall(cache_dir = FLUXNET_LISTALL_CACHE, venv = FLUXNET_SHUTTLE_VENV,
               shuttle_version = FLUXNET_SHUTTLE_GIT_REF),
  error = function(e) { message("flux_listall() failed: ", conditionMessage(e)); NULL }
)
cmp <- data.frame(site_id = SITE_IDS,
                  manifest_product = manifest$fluxnet_product_name,
                  manifest_first_year = manifest$first_year,
                  manifest_last_year = manifest$last_year)
if (!is.null(listall)) {
  live <- as.data.frame(listall)[, c("site_id", "fluxnet_product_name", "first_year", "last_year")]
  names(live)[2:4] <- c("live_product", "live_first_year", "live_last_year")
  cmp <- merge(cmp, live, by = "site_id", all.x = TRUE, sort = FALSE)
  cmp$same_product <- cmp$manifest_product == cmp$live_product
  message("flux_listall(): ", nrow(listall), " sites listed live; ",
          sum(cmp$same_product, na.rm = TRUE), " of ", nrow(cmp),
          " project sites have the same product as the pinned manifest.")
} else {
  cmp$live_product <- NA; cmp$live_first_year <- NA; cmp$live_last_year <- NA
  cmp$same_product <- NA
}
cmp <- cmp[match(SITE_IDS, cmp$site_id), ]
cmp_csv <- file.path(P1_OUT_DIR, "listall_vs_manifest.csv")
utils::write.csv(cmp, cmp_csv, row.names = FALSE)

# ── 3. flux_download() and flux_extract(), per site, one retry ────────────────
dir.create(FLUXNET_DOWNLOAD_DIR, recursive = TRUE, showWarnings = FALSE)
dir.create(FLUXNET_EXTRACT_DIR, recursive = TRUE, showWarnings = FALSE)

zip_ok <- function(p) file.exists(p) && isTRUE(fluxnet:::check_zip(p))

attempt <- function(fun, label, site) {
  errs <- character(0)
  for (i in 1:2) {
    res <- tryCatch({ fun(); NULL }, error = function(e) conditionMessage(e))
    if (is.null(res)) return(list(ok = TRUE, attempts = i, error = paste(errs, collapse = " | ")))
    errs <- c(errs, paste0("attempt ", i, ": ", res))
    message(label, " failed for ", site, " (attempt ", i, "): ", res)
  }
  list(ok = FALSE, attempts = 2, error = paste(errs, collapse = " | "))
}

status <- vector("list", length(SITE_IDS))
for (k in seq_along(SITE_IDS)) {
  site <- SITE_IDS[k]
  row  <- manifest[k, snapshot_cols]
  zip_path <- file.path(FLUXNET_DOWNLOAD_DIR, row$fluxnet_product_name)
  message("── ", site, " (", manifest$site_group[k], "): ", row$fluxnet_product_name)

  dl <- attempt(function() {
    flux_download(file_list_df = row, download_dir = FLUXNET_DOWNLOAD_DIR,
                  user_info = list(ameriflux = flux_amf_credentials()))
    if (!zip_ok(zip_path)) stop("ZIP missing or invalid after download: ", basename(zip_path))
  }, "flux_download()", site)

  ex <- list(ok = FALSE, attempts = 0, error = "not attempted (download failed)")
  if (dl$ok) {
    ex <- attempt(function() {
      flux_extract(zip_dir = FLUXNET_DOWNLOAD_DIR, output_dir = FLUXNET_EXTRACT_DIR,
                   site_ids = site, resolutions = FLUXNET_EXTRACT_RESOLUTIONS,
                   extract_varinfo = TRUE)
      got <- list.files(FLUXNET_EXTRACT_DIR, pattern = site, recursive = TRUE)
      if (!length(got)) stop("no extracted files found for ", site)
    }, "flux_extract()", site)
  }
  if (!dl$ok) log_unknown(site, "download", paste0("Download failed twice: ", dl$error,
                                                   ". Site has no data for P2."))
  if (dl$ok && !ex$ok) log_unknown(site, "extract", paste0("Extraction failed twice: ", ex$error,
                                                           ". Site has no data for P2."))
  status[[k]] <- data.frame(
    site_id = site, site_group = manifest$site_group[k],
    product = row$fluxnet_product_name,
    download_ok = dl$ok, download_attempts = dl$attempts,
    extract_ok = ex$ok, extract_attempts = ex$attempts,
    zip_bytes = if (file.exists(zip_path)) file.size(zip_path) else NA_real_,
    errors = trimws(paste(dl$error, ex$error[!ex$ok]))
  )
}
status <- do.call(rbind, status)

# ── 4. flux_discover_files() ─────────────────────────────────────────────────
inv <- tryCatch(as.data.frame(flux_discover_files(FLUXNET_EXTRACT_DIR)),
                error = function(e) { message("flux_discover_files() failed: ", conditionMessage(e)); NULL })
inv_csv <- file.path(P1_OUT_DIR, "file_inventory.csv")
if (!is.null(inv) && nrow(inv)) {
  inv <- inv[inv$site_id %in% SITE_IDS, , drop = FALSE]
  path_cols <- names(inv)[vapply(inv, function(x) is.character(x) && any(grepl(PROJECT_ROOT, x, fixed = TRUE)), logical(1))]
  for (pc in path_cols) inv[[pc]] <- sub(paste0(PROJECT_ROOT, "/"), "", inv[[pc]], fixed = TRUE)
  ff <- file.path(PROJECT_ROOT, inv$path)
  inv$file_bytes <- ifelse(file.exists(ff), file.size(ff), NA_real_)
  utils::write.csv(inv, inv_csv, row.names = FALSE)
  ext_bytes <- tapply(inv$file_bytes, inv$site_id, sum, na.rm = TRUE)
  status$extracted_bytes <- as.numeric(ext_bytes[status$site_id])
  status$n_files_extracted <- as.integer(table(factor(inv$site_id, levels = SITE_IDS))[status$site_id])
} else {
  utils::write.csv(data.frame(site_id = character(0)), inv_csv, row.names = FALSE)
  status$extracted_bytes <- NA_real_; status$n_files_extracted <- 0L
}
status_csv <- file.path(P1_OUT_DIR, "retrieval_status.csv")
utils::write.csv(status, status_csv, row.names = FALSE)

# ── 5. Provenance ────────────────────────────────────────────────────────────
si <- write_session_info(file.path(P1_OUT_DIR, "session_info_01.txt"))
dois <- stats::setNames(as.list(paste0("https://doi.org/", manifest$product_id)), manifest$site_id)
inputs <- list(
  site_manifest = "config/site_manifest.csv",
  snapshot = "fluxnet-annual-2026/data/snapshots/fluxnet_shuttle_snapshot_20260920T102211.csv @ b9895555f20f69febe0ee30f7c7430bd39b4ce01",
  site_dois = dois,
  fluxnet_package = paste0(packageVersion("fluxnet"), " @ ", packageDescription("fluxnet")$RemoteSha),
  fluxnet_shuttle = shuttle_version_installed
)
nt <- paste0("Downloads use the pinned manifest's links. Extract resolutions: ",
             paste(FLUXNET_EXTRACT_RESOLUTIONS, collapse = " "), ". ZIPs kept. ",
             if (length(cfg_warnings)) paste("Config warnings:", paste(cfg_warnings, collapse = "; ")) else "")
for (p in c(cfg_txt, cmp_csv, inv_csv, status_csv, si)) {
  write_meta(sub(paste0(PROJECT_ROOT, "/"), "", p, fixed = TRUE), "R/01_retrieve.R", inputs, nt,
             "out/P1_retrieval/session_info_01.txt", run_time)
}

n_ok <- sum(status$download_ok & status$extract_ok)
message("Script 01 complete: ", nrow(status), " sites processed, ", n_ok,
        " downloaded and extracted, ", nrow(status) - n_ok, " failed (logged).")
