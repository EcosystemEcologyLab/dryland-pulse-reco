## R/16_p5_pulsiness.R — P5 item 4: rainfall pulsiness per site-year and per site, and the
## CGIAR Global Aridity Index per site.
##
## Usage (project root):  Rscript R/16_p5_pulsiness.R
## Site-year = calendar year, from the full P_F record of that year (drivers_<SITE>.csv), for every
## year of the site's P4 primary period (secondary sites: the whole record). Metrics:
##   annual_P_F_mm            sum of daily P_F;
##   skewness_daily           moment skewness of daily P_F, all days: mean((x-m)^3) / mean((x-m)^2)^1.5;
##   gini_daily               Gini coefficient of daily P_F, all days: sum((2i - n - 1) x_(i)) / (n sum(x));
##   share_gt10mm, share_gt20mm  share of annual P_F falling on days with P_F > 10 mm, > 20 mm;
##   n_events_gt5mm           days with rain_event = 1 in the vendored R/02 output (P_F > 5 mm; each
##                            such day opens a pulse window);
##   mean_dry_spell_days      mean length of runs of non-event days that lie between two event days
##                            within the calendar year (NA with fewer than two event days);
##   share_JAS                July-September share of annual P_F;
##   share_days_pulse         share of the year's days in pulse windows (vendored R/02
##                            max_pulse_duration > 0, windows computed on the whole record, as P4);
##   share_era5_filled        P_F summed over half-hours with P_F_QC = 2, over annual P_F (P2 qa_daily);
##                            era5_flag = share_era5_filled > 0.10.
## Per site: the mean of each metric over the complete calendar years of the period.
## Aridity index: CGIAR Global-AI annual layer at the site coordinates (config/site_manifest.csv),
## v3.1 (the version the DOI 10.6084/m9.figshare.7504448 resolves to; v3.0 deprecated by the
## authors) and v3.0 (Zomer, Xu and Trabucco 2022), both read with terra; stored values x 0.0001
## (both readmes: "Global-AI values need to be multiplied by 0.0001"). Files in
## data/external/aridity/ (gitignored). terra was added for this extraction (P5 prompt item 4).
##
## Outputs (out/P5_oos/), each with .meta.json: pulsiness_site_year.csv, pulsiness_site.csv,
##   aridity_index.csv, session_info_16.txt.

source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
source("R/fsoil_adapter.R")
source("R/p4_engine.R")
source("R/p5_engine.R")
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
run_time <- Sys.time()
SCRIPT <- "R/16_p5_pulsiness.R"
dir.create(P5_OUT_DIR, recursive = TRUE, showWarnings = FALSE)

skew_moment <- function(x) { m <- mean(x); s2 <- mean((x - m)^2); if (s2 > 0) mean((x - m)^3) / s2^1.5 else NA_real_ }
gini <- function(x) { x <- sort(x); n <- length(x); if (sum(x) > 0) sum((2 * seq_len(n) - n - 1) * x) / (n * sum(x)) else NA_real_ }
dry_spells <- function(ev) { i <- which(ev == 1L); g <- diff(i) - 1L; g <- g[g >= 1L]; if (length(g)) mean(g) else NA_real_ }

site_year <- bind_rows(lapply(names(P4_SITES), function(site) {
  inp <- p4_site_input(site, "primary")
  qa <- readr::read_csv(file.path(PROCESSED_DIR, paste0("qa_daily_", site, ".csv")), show_col_types = FALSE, progress = FALSE,
                        col_select = c("date", "P_F_sum", "P_F_sum_qc0", "P_F_sum_qc1", "P_F_sum_qc2"))
  y <- inp$ys1 |> select(date, sum_R, max_pulse_duration, rain_event) |> left_join(qa, by = "date")
  stopifnot(all(abs(y$sum_R - y$P_F_sum) < 1e-9))
  y |> mutate(year = as.integer(format(date, "%Y")), month = as.integer(format(date, "%m"))) |>
    group_by(year) |>
    summarise(n_days = n(),
              annual_P_F_mm = sum(sum_R),
              skewness_daily = skew_moment(sum_R),
              gini_daily = gini(sum_R),
              share_gt10mm = if (sum(sum_R) > 0) sum(sum_R[sum_R > 10]) / sum(sum_R) else NA_real_,
              share_gt20mm = if (sum(sum_R) > 0) sum(sum_R[sum_R > 20]) / sum(sum_R) else NA_real_,
              n_events_gt5mm = sum(rain_event),
              mean_dry_spell_days = dry_spells(rain_event[order(date)]),
              share_JAS = if (sum(sum_R) > 0) sum(sum_R[month %in% 7:9]) / sum(sum_R) else NA_real_,
              share_days_pulse = mean(max_pulse_duration > 0),
              P_F_era5_mm = sum(P_F_sum_qc2), P_F_qc1_mm = sum(P_F_sum_qc1),
              .groups = "drop") |>
    mutate(share_era5_filled = ifelse(annual_P_F_mm > 0, P_F_era5_mm / annual_P_F_mm, NA_real_),
           era5_flag = share_era5_filled > 0.10,
           complete_year = n_days == ifelse((year %% 4 == 0 & year %% 100 != 0) | year %% 400 == 0, 366L, 365L),
           site_id = site, site_group = P4_SITES[[site]]$group, .before = 1)
}))
stopifnot(all(site_year$P_F_qc1_mm == 0))

METRICS_YEAR <- c("annual_P_F_mm", "skewness_daily", "gini_daily", "share_gt10mm", "share_gt20mm", "n_events_gt5mm",
                  "mean_dry_spell_days", "share_JAS", "share_days_pulse", "share_era5_filled")
site_lvl <- site_year |> filter(complete_year) |> group_by(site_id, site_group) |>
  summarise(first_year = min(year), last_year = max(year), n_years = n(), n_years_era5_flag = sum(era5_flag, na.rm = TRUE),
            across(all_of(METRICS_YEAR), ~ mean(.x, na.rm = TRUE)), .groups = "drop")
incomplete <- site_year |> filter(!complete_year) |> transmute(site_id, year, n_days)

# Aridity index
man <- utils::read.csv(SITE_MANIFEST_PATH, stringsAsFactors = FALSE)
AI_DIR <- file.path(PROJECT_ROOT, "data", "external", "aridity")
ai_files <- list(
  v3.1 = list(file = "Global-AI_ET0__annual_v3_1/ai_v31_yr.tif", zip = "Global-AI_ET0__annual_v3_1.zip",
              doi = "10.6084/m9.figshare.7504448.v7", figshare_file_id = 56300327,
              readme = "Global AI_ET0 v3.1 - Readme.docx", status = "current (figshare v7); used in the relationships"),
  v3.0 = list(file = "Global-AI_ET0_v3_annual/ai_v3_yr.tif", zip = "Global-AI_ET0_annual_v3.zip",
              doi = "10.6084/m9.figshare.7504448.v6", figshare_file_id = 34377245,
              readme = "Global-AI_PET_v3 - Readme.pdf", status = "deprecated by the authors (figshare v7 note: net longwave radiation error, drier AI); reported for comparison"))
SCALE <- 1e-4
sha256 <- function(f) sub(" .*", "", system2("shasum", c("-a", "256", shQuote(f)), stdout = TRUE))
ai_err <- NULL
ai <- tryCatch(bind_rows(lapply(names(ai_files), function(v) {
  a <- ai_files[[v]]; f <- file.path(AI_DIR, a$file)
  r <- terra::rast(f)
  pts <- terra::vect(data.frame(x = man$location_long, y = man$location_lat), geom = c("x", "y"), crs = "EPSG:4326")
  raw <- terra::extract(r, pts, ID = FALSE)[[1]]
  cell <- terra::cellFromXY(r, cbind(man$location_long, man$location_lat))
  data.frame(site_id = man$site_id, lat = man$location_lat, lon = man$location_long, version = v, raw_value = raw,
             aridity_index = raw * SCALE, cell = cell, file = a$file, file_sha256 = sha256(f), zip = a$zip, zip_sha256 = sha256(file.path(AI_DIR, a$zip)),
             doi = a$doi, figshare_file_id = a$figshare_file_id, scale_factor = SCALE,
             scale_source = paste0(a$readme, ": 'Global-AI values need to be multiplied by 0.0001'"), status = a$status)
})), error = function(e) { ai_err <<- conditionMessage(e); NULL })

w <- function(df, f) { p <- file.path(P5_OUT_DIR, f); readr::write_csv(df, p, na = ""); p }
outs <- c(w(site_year, "pulsiness_site_year.csv"), w(site_lvl, "pulsiness_site.csv"),
          if (!is.null(ai)) w(ai, "aridity_index.csv"))
si <- write_session_info(file.path(P5_OUT_DIR, "session_info_16.txt"))
inp <- c(p2_inputs(), list(drivers = "data/processed/drivers_<SITE>.csv (P_F; gitignored)",
                           qa_daily = "data/processed/qa_daily_<SITE>.csv (P_F_sum_qc0/1/2; gitignored)",
                           pulses = "vendored R/02 via R/fsoil_adapter.R run_pulses(), whole record, as P4",
                           aridity = "CGIAR Global-AI annual layers v3.1 and v3.0 in data/external/aridity/ (gitignored); figshare 10.6084/m9.figshare.7504448",
                           coordinates = "config/site_manifest.csv location_lat, location_long"))
nt <- paste0("Calendar years of each site's P4 primary period. Incomplete calendar years (excluded from site means): ",
             if (nrow(incomplete)) paste(sprintf("%s %d (%d d)", incomplete$site_id, incomplete$year, incomplete$n_days), collapse = "; ") else "none",
             ". ERA5 flag: share_era5_filled > 0.10. P_F_QC = 1 never occurs (checked). ",
             if (is.null(ai)) paste("Aridity index extraction FAILED:", ai_err) else "Aridity index: raw x 0.0001.")
for (p in c(outs, si)) write_meta(rel(p), SCRIPT, inp, nt, rel(si), run_time)
unk <- data.frame(date = format(Sys.Date()), site = "all", item = "P5 aridity index version",
  question = paste0("The P5 prompt names CGIAR Global-AI 'v3' (Zomer, Xu and Trabucco 2022) with DOI 10.6084/m9.figshare.7504448. ",
                    "That DOI now resolves to v3.1 (figshare v7), and the authors deprecate v3.0 (net longwave radiation error; drier AI). ",
                    "P5 uses v3.1 in the relationships and reports v3.0 beside it (out/P5_oos/aridity_index.csv)",
                    if (!is.null(ai)) { w <- tidyr::pivot_wider(ai[, c("site_id", "version", "aridity_index")], names_from = version, values_from = aridity_index)
                      paste0("; site ranks ", if (identical(rank(w$v3.1), rank(w$v3.0))) "are the same" else "differ", " between versions") } else "",
                    ". Keep v3.1, or use v3.0?"), script = SCRIPT)
if (!is.null(ai_err)) unk <- rbind(unk, data.frame(date = format(Sys.Date()), site = "all", item = "P5 aridity index extraction failed",
  question = paste0(ai_err, ". P5 continued without AI. Retry or supply the raster?"), script = SCRIPT))
log_unknowns(unk, SCRIPT)
message("Script 16 complete: ", nrow(site_year), " site-years; ", sum(site_year$era5_flag, na.rm = TRUE), " ERA5-flagged; AI ",
        if (is.null(ai)) "FAILED" else "ok")
