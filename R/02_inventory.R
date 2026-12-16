## R/02_inventory.R — P1 report tables: what was retrieved for each site.
## Metadata only: product, version, DOI, native resolution, years present,
## file sizes, which HH variables exist, and soil-sensor depths from
## BIFVARINFO. Reads column headers, timestamp columns and BIF/BIFVARINFO
## files only. No flux, meteorological or soil values are written to out/.
##
## Run from the project root after R/01_retrieve.R:  Rscript R/02_inventory.R
## Inputs : config/site_manifest.csv, out/P1_retrieval/file_inventory.csv,
##          data/extracted/<product>/ (gitignored)
## Outputs: out/P1_retrieval/site_summary.csv        (one row per site)
##          out/P1_retrieval/hh_variables.csv        (site x checked HH variable)
##          out/P1_retrieval/soil_sensor_depths.csv  (BIFVARINFO_HH entries for TS/SWC)
##          out/P1_retrieval/sites/<SITE>.csv        (per-site inventory, long form)
##          out/P1_retrieval/session_info_02.txt
##          each with a .meta.json.

source("config/pipeline_config.R")
source("R/helpers_meta.R")
invisible(check_pipeline_config(require_credentials = FALSE))

run_time <- Sys.time()
inv_path <- file.path(P1_OUT_DIR, "file_inventory.csv")
if (!file.exists(inv_path)) stop("Run R/01_retrieve.R first (", inv_path, " missing).")
inv <- utils::read.csv(inv_path, stringsAsFactors = FALSE)
manifest <- utils::read.csv(SITE_MANIFEST_PATH, stringsAsFactors = FALSE, check.names = FALSE)
manifest <- manifest[match(SITE_IDS, manifest$site_id), ]
site_dir <- file.path(P1_OUT_DIR, "sites")
dir.create(site_dir, recursive = TRUE, showWarnings = FALSE)

read_header <- function(f) strsplit(readLines(f, n = 1, warn = FALSE), ",", fixed = TRUE)[[1]]

# Years present: from TIMESTAMP_START (HH) or TIMESTAMP (DD) only. A year counts as present if the file
# has at least one row stamped in it; "complete" = a full year of rows.
years_in_file <- function(f, res) {
  tcol <- intersect(c("TIMESTAMP_START", "TIMESTAMP"), read_header(f))[1]
  ts <- readr::read_csv(f, col_select = dplyr::all_of(tcol), col_types = "c",
                        progress = FALSE, show_col_types = FALSE)[[1]]
  yr <- as.integer(substr(ts, 1, 4))
  n  <- table(yr)
  y  <- as.integer(names(n))
  per_day <- switch(res, HH = 48L, HR = 24L, DD = 1L)
  full <- ifelse((y %% 4 == 0 & y %% 100 != 0) | y %% 400 == 0, 366L, 365L) * per_day
  list(years = y, complete = as.integer(n) == full, n_rows = length(ts),
       first = ts[1], last = ts[length(ts)])
}
span <- function(y) if (!length(y)) NA_character_ else {
  br <- c(0, which(diff(y) != 1), length(y))
  paste(vapply(seq_len(length(br) - 1), function(i) {
    a <- y[br[i] + 1]; b <- y[br[i + 1]]; if (a == b) a else paste0(a, "-", b)
  }, ""), collapse = ", ")
}

read_bifvarinfo <- function(f) {
  b <- utils::read.csv(f, stringsAsFactors = FALSE, colClasses = "character")
  prod <- b[b$VARIABLE_GROUP == "GRP_ONEFLUX", ]
  vi <- b[b$VARIABLE_GROUP == "GRP_VAR_INFO", ]
  wide <- do.call(rbind, lapply(split(vi, vi$GROUP_ID), function(g) {
    v <- stats::setNames(g$DATAVALUE, g$VARIABLE)
    data.frame(group_id = g$GROUP_ID[1],
               varname = unname(v["VAR_INFO_VARNAME"]), height_m = unname(v["VAR_INFO_HEIGHT"]),
               var_info_date = unname(v["VAR_INFO_DATE"]), instrument = unname(v["VAR_INFO_MODEL"]),
               unit = unname(v["VAR_INFO_UNIT"]), stringsAsFactors = FALSE)
  }))
  list(product = stats::setNames(prod$DATAVALUE, prod$VARIABLE), varinfo = wide)
}

flux_vars <- c(outer(c("NEE", "RECO_NT", "RECO_DT", "GPP_NT", "GPP_DT"),
                     c("VUT", "CUT"), paste, sep = "_"))
flux_vars <- paste0(flux_vars[order(match(sub("_(VUT|CUT)$", "", flux_vars),
                                          c("NEE", "RECO_NT", "RECO_DT", "GPP_NT", "GPP_DT")))], "_REF")
met_vars <- c("P_F", "P_ERA", "TA_F", "TA_F_MDS")

summ <- list(); vars_all <- list(); depth_all <- list()
for (k in seq_along(SITE_IDS)) {
  site <- SITE_IDS[k]
  fi <- inv[inv$site_id == site, ]
  path_of <- function(ds, res) {
    p <- fi$path[fi$dataset == ds & fi$time_resolution %in% res]
    if (length(p)) file.path(PROJECT_ROOT, p[1]) else NA_character_
  }
  hh_res <- intersect(c("HH", "HR"), fi$time_resolution[fi$dataset == "FLUXMET"])
  hh <- path_of("FLUXMET", c("HH", "HR")); dd <- path_of("FLUXMET", "DD")
  bvi <- path_of("BIFVARINFO", c("HH", "HR"))
  notes <- character(0)

  b <- if (!is.na(bvi)) read_bifvarinfo(bvi) else NULL
  native_res <- if (!is.null(b)) unname(b$product["PRODUCT_TIME_RESOLUTION"]) else NA_character_
  if (!identical(native_res, if (length(hh_res)) hh_res[1] else NA_character_)) {
    notes <- c(notes, paste0("BIFVARINFO resolution (", native_res, ") differs from file name (",
                             paste(hh_res, collapse = "/"), ")"))
  }

  yh <- if (!is.na(hh)) years_in_file(hh, hh_res[1]) else NULL
  yd <- if (!is.na(dd)) years_in_file(dd, "DD") else NULL
  hdr <- if (!is.na(hh)) read_header(hh) else character(0)
  era <- path_of("ERA5", c("HH", "HR"))
  era_hdr <- if (!is.na(era)) read_header(era) else character(0)

  # Variable checks at HH
  chk <- function(v, qc = paste0(v, "_QC"), section) {
    data.frame(site_id = site, section = section, variable = v, present = v %in% hdr,
               qc_column = qc, qc_present = if (is.na(qc)) NA else qc %in% hdr,
               stringsAsFactors = FALSE)
  }
  rows <- c(
    lapply(flux_vars, function(v) chk(v, if (startsWith(v, "NEE")) paste0(v, "_QC") else
      paste0(sub("^(RECO|GPP)_(NT|DT)_", "NEE_", v), "_QC"), "flux")),
    lapply(met_vars, function(v) chk(v, if (v == "P_ERA") NA_character_ else paste0(v, "_QC"), "met"))
  )
  ts_f  <- sort(grep("^TS_F_MDS_[0-9]+$", hdr, value = TRUE))
  swc_f <- sort(grep("^SWC_F_MDS_[0-9]+$", hdr, value = TRUE))
  rows <- c(rows, lapply(ts_f, chk, section = "soil_gapfilled"),
            lapply(swc_f, chk, section = "soil_gapfilled"))
  raw_soil <- setdiff(grep("^(SWC|TS)_", hdr, value = TRUE),
                      grep("^(SWC|TS)_F_MDS_", hdr, value = TRUE))
  if (length(raw_soil)) rows <- c(rows, lapply(raw_soil, function(v)
    data.frame(site_id = site, section = "soil_raw", variable = v, present = TRUE,
               qc_column = NA, qc_present = NA)))
  vt <- do.call(rbind, rows)
  vt$note <- ""
  vt$note[vt$section == "flux" & !startsWith(vt$variable, "NEE")] <-
    "no own QC column in FLUXNET; QC column listed is the NEE QC of the same USTAR method"
  vt$note[vt$variable == "P_ERA"] <- paste0("no QC column (ERA5-derived); also in ERA5 file: ",
                                           "P_ERA" %in% era_hdr)

  # Depths from BIFVARINFO (TS_F_MDS_*, SWC_F_MDS_* and any raw SWC_/TS_)
  if (!is.null(b)) {
    d <- b$varinfo[grepl("^(TS|SWC)_", b$varinfo$varname) & !grepl("_QC$", b$varinfo$varname), ]
    d$site_id <- rep(site, nrow(d))
    d <- d[order(d$varname, d$var_info_date), c("site_id", "varname", "height_m", "var_info_date", "instrument", "unit")]
    depth_all[[site]] <- d
    dep <- tapply(d$height_m, d$varname, function(h) paste(unique(h), collapse = ";"))
    vt$depth_m <- if (nrow(d)) as.character(unname(dep[vt$variable])) else NA_character_
    multi <- names(which(table(d$varname) > 1))
    if (length(multi)) notes <- c(notes, paste0("several BIFVARINFO entries (instrument/depth history) for: ",
                                                paste(multi, collapse = ", ")))
    nodepth <- setdiff(c(ts_f, swc_f), d$varname)
    if (length(nodepth)) notes <- c(notes, paste0("no BIFVARINFO depth for: ", paste(nodepth, collapse = ", ")))
  } else vt$depth_m <- NA
  vars_all[[site]] <- vt

  miss <- vt$variable[!vt$present]
  if (length(miss)) notes <- c(notes, paste0("missing at HH: ", paste(miss, collapse = ", ")))
  if (!length(swc_f)) notes <- c(notes, "no SWC_F_MDS at HH")
  if (!length(ts_f)) notes <- c(notes, "no TS_F_MDS at HH")
  if (!is.null(yh) && any(!yh$complete)) notes <- c(notes, paste0("HH years with fewer rows than a full year: ",
                                                                 span(yh$years[!yh$complete])))

  zip <- file.path(FLUXNET_DOWNLOAD_DIR, manifest$fluxnet_product_name[k])
  fsz <- function(p) if (!is.na(p) && file.exists(p)) file.size(p) else NA_real_
  summ[[site]] <- data.frame(
    site_id = site, site_group = manifest$site_group[k], site_name = manifest$site_name[k],
    igbp = manifest$igbp[k],
    product = sub("\\.zip$", "", manifest$fluxnet_product_name[k]),
    product_version = sub("^.*_(v[0-9.]+_r[0-9]+)\\.zip$", "\\1", manifest$fluxnet_product_name[k]),
    oneflux_version = if (!is.null(b)) unname(b$product["PRODUCT_ONEFLUX_VERSION"]) else NA,
    processing_date = if (!is.null(b)) unname(b$product["PRODUCT_PROCESSING_DATE"]) else NA,
    doi = manifest$product_id[k],
    manifest_years = paste0(manifest$first_year[k], "-", manifest$last_year[k]),
    native_resolution = native_res,
    native_resolution_source = "BIFVARINFO_HH PRODUCT_TIME_RESOLUTION and file name (no resolution column in the manifest)",
    hh_years = if (!is.null(yh)) span(yh$years) else NA,
    hh_n_years = if (!is.null(yh)) length(yh$years) else 0L,
    hh_complete_years = if (!is.null(yh)) sum(yh$complete) else 0L,
    hh_first_timestamp = if (!is.null(yh)) yh$first else NA,
    hh_last_timestamp = if (!is.null(yh)) yh$last else NA,
    dd_years = if (!is.null(yd)) span(yd$years) else NA,
    dd_n_years = if (!is.null(yd)) length(yd$years) else 0L,
    zip_mb = round(fsz(zip) / 1e6, 1),
    fluxmet_hh_mb = round(fsz(hh) / 1e6, 1), fluxmet_dd_mb = round(fsz(dd) / 1e6, 1),
    era5_hh_mb = round(fsz(era) / 1e6, 1),
    extracted_total_mb = round(sum(fi$file_bytes, na.rm = TRUE) / 1e6, 1),
    n_hh_columns = length(hdr),
    n_ts_f_mds = length(ts_f), n_swc_f_mds = length(swc_f),
    raw_soil_columns = paste(raw_soil, collapse = " "),
    notes = paste(notes, collapse = "; "),
    stringsAsFactors = FALSE
  )

  # Per-site long CSV
  sc <- rbind(
    data.frame(section = "product", item = names(summ[[site]]),
               value = vapply(summ[[site]], as.character, ""), qc_column = NA, qc_present = NA, depth_m = NA, note = ""),
    data.frame(section = vt$section, item = vt$variable, value = ifelse(vt$present, "present", "MISSING"),
               qc_column = vt$qc_column, qc_present = vt$qc_present, depth_m = vt$depth_m, note = vt$note),
    data.frame(section = "file", item = basename(fi$path), value = as.character(fi$file_bytes),
               qc_column = NA, qc_present = NA, depth_m = NA, note = "bytes")
  )
  utils::write.csv(sc, file.path(site_dir, paste0(site, ".csv")), row.names = FALSE)
  message(site, ": HH ", summ[[site]]$hh_years, " (", native_res, "); DD ", summ[[site]]$dd_years,
          if (length(notes)) paste0(" | ", paste(notes, collapse = "; ")) else "")
}

summ <- do.call(rbind, summ); vars_all <- do.call(rbind, vars_all); depth_all <- do.call(rbind, depth_all)
outs <- c(file.path(P1_OUT_DIR, c("site_summary.csv", "hh_variables.csv", "soil_sensor_depths.csv")))
utils::write.csv(summ, outs[1], row.names = FALSE)
utils::write.csv(vars_all, outs[2], row.names = FALSE)
utils::write.csv(depth_all, outs[3], row.names = FALSE)

si <- write_session_info(file.path(P1_OUT_DIR, "session_info_02.txt"))
dois <- stats::setNames(as.list(paste0("https://doi.org/", manifest$product_id)), manifest$site_id)
inputs <- list(
  site_manifest = "config/site_manifest.csv",
  snapshot = "fluxnet-annual-2026/data/snapshots/fluxnet_shuttle_snapshot_20260920T102211.csv @ b9895555f20f69febe0ee30f7c7430bd39b4ce01",
  file_inventory = "out/P1_retrieval/file_inventory.csv",
  extracted_data = "data/extracted/ (gitignored): FLUXMET HH/DD headers and TIMESTAMP_START, ERA5 HH header, BIFVARINFO_HH",
  site_dois = dois
)
nt <- "Metadata only; no data values written. Years present = calendar years with at least one row (TIMESTAMP_START at HH, TIMESTAMP at DD)."
all_out <- c(outs, file.path(site_dir, paste0(SITE_IDS, ".csv")), si)
for (p in all_out) write_meta(sub(paste0(PROJECT_ROOT, "/"), "", p, fixed = TRUE), "R/02_inventory.R",
                              inputs, nt, "out/P1_retrieval/session_info_02.txt", run_time)
message("Script 02 complete: ", nrow(summ), " sites inventoried, 0 excluded, 0 unknown.")
