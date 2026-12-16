## R/04_rules_wkg_identity.R — P2 step 2: Rule 6 / Rule 12 exclusions, and the
## US-Wkg sensor-identity test that decides whether Fsoil Rules 11 and 12 apply.
##
## (a) Exclusions: config/exclusions.csv is the single list (Rule 6 and Rule 12).
##     Each row is written to logs/exclusion_log.csv with the number of days and
##     half-hours it covers. The later scripts (R/05-R/07) apply the same rows.
##     Interpretation recorded in SESSION_LOG: "soil moisture" = every SWC_F_MDS_n
##     depth at that site.
## (b) Identity test, US-Wkg, 2013-2020 by TIMESTAMP_END:
##     FLUXNET SWC_F_MDS_1 / SWC_F_MDS_2 on QC = 0 half-hours vs Fsoil's raw tower
##     SWC_1_1_1 / SWC_1_2_1 (Fsoil_aridlands data/, read-only), matched on
##     TIMESTAMP_END. Windows (Fsoil Rules 11, 12; TIMESTAMP_END, inclusive):
##       SWC5 offset  2017-03-01 00:00 to 2018-12-31 23:30 (tower = RG82 + 8.00)
##       SWC15 mask   2018-08-06 21:30 to 2018-12-31 23:30
##       SWC15 offset 2019-01-01 00:00 to 2019-12-31 23:30 (tower = RG82 + 2.00)
##     Pass (prompt): |FLUXNET - Fsoil raw| <= 0.05 on >= 99% of measured half-hours
##     outside the windows (each sensor), and the +8.00 shown inside the SWC5 window.
##     "+8.00 shown" is tested two ways, both required (conservative):
##       (i)  FLUXNET - (Fsoil raw - 8.00) = 8.00 +- 0.05 on >= 99% inside the window,
##            i.e. FLUXNET carries the same +8.00 that Fsoil Rule 11 removes;
##       (ii) FLUXNET - RG82 5 cm = 8.00 +- 0.05 on >= 99% of paired half-hours inside
##            (SWRC rain gauge 82 files from Fsoil side_projects/swrc_soil_moisture/,
##            read-only; 2016-2019 only).
##     The SWC15 checks (identity inside its windows; FLUXNET - RG82 15 cm in 2019) are
##     reported, not required.
##     If the test fails, the corrections are not applied and an UNKNOWN is logged.
##
## Run from the project root:  Rscript R/04_rules_wkg_identity.R
## Outputs: logs/exclusion_log.csv (rows from this script replaced on rerun)
##          out/P2_qaqc/exclusions_applied.csv
##          out/P2_qaqc/wkg_swc_identity.csv           (match statistics only)
##          out/P2_qaqc/wkg_corrections_decision.csv   (applied TRUE/FALSE, why)
##          out/P2_qaqc/session_info_04.txt, each with a .meta.json

source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
run_time <- Sys.time()
SCRIPT <- "R/04_rules_wkg_identity.R"

FSOIL <- path.expand("~/Research/R/Fsoil_aridlands")       # read-only (Rule R1)
FSOIL_HH <- file.path(FSOIL, "data", c(
  "AddedPartionedCflux_US-Wkg_HH_201212312330_201812312330.csv",
  "Wkg_Ameriflux_2017-2020 with added partitioning/GapfilledPartitionedFluxes_US-Wkg_HH_201812312330_201912312330.csv",
  "Wkg_Ameriflux_2017-2020 with added partitioning/GapfilledPartitionedFluxes_US-Wkg_HH_201912312330_202012302330.csv"))
RG82_DIR <- file.path(FSOIL, "side_projects", "swrc_soil_moisture", "data", "external", "swrc")
for (f in FSOIL_HH) if (!file.exists(f)) stop("Missing Fsoil input (read-only): ", f)

TOL <- 0.05; PASS_FRAC <- 0.99
W5      <- c("201703010000", "201812312330")
W15MASK <- c("201808062130", "201812312330")
W15OFF  <- c("201901010000", "201912312330")
inwin <- function(ts, w) ts >= w[1] & ts <= w[2]

# ── (a) Exclusions ───────────────────────────────────────────────────────────
excl <- utils::read.csv("config/exclusions.csv", stringsAsFactors = FALSE)
ex_rows <- list(); ex_tab <- list()
for (i in seq_len(nrow(excl))) {
  e <- excl[i, ]
  hdr <- hh_header(e$site_id)
  vars <- if (e$variable_regex == "ALL") "ALL" else grep(e$variable_regex, hdr, value = TRUE)
  vars <- vars[!grepl("_QC$", vars)]
  x <- read_hh(e$site_id, character(0))
  inr <- x$date >= as.Date(e$from_date) & x$date <= as.Date(e$to_date)
  n_days <- length(unique(x$date[inr])); n_hh <- sum(inr)
  for (v in vars) {
    ex_rows[[length(ex_rows) + 1]] <- data.frame(
      site_id = e$site_id, variable = v, timestamp = paste0(e$from_date, "/", e$to_date),
      reason = paste0(e$reason, "; ", n_days, " days, ", n_hh, " half-hours in the FLUXNET record"),
      threshold = paste0(e$rule, " (config/exclusions.csv)"), excluded_by = SCRIPT)
    ex_tab[[length(ex_tab) + 1]] <- data.frame(site_id = e$site_id, variable = v, from_date = e$from_date,
      to_date = e$to_date, rule = e$rule, days_in_record = n_days, halfhours_in_record = n_hh)
  }
}

# ── (b) US-Wkg identity test ─────────────────────────────────────────────────
fx <- read_hh("US-Wkg", c("SWC_F_MDS_1", "SWC_F_MDS_1_QC", "SWC_F_MDS_2", "SWC_F_MDS_2_QC")) |>
  filter(TIMESTAMP_END > "201301010000", TIMESTAMP_END <= "202101010000")
raw <- bind_rows(lapply(FSOIL_HH, function(f) readr::read_csv(f,
          col_select = c(TIMESTAMP_END, SWC_1_1_1, SWC_1_2_1), na = c("-9999", "NaN", "NA", ""),
          col_types = readr::cols(TIMESTAMP_END = "c", .default = "d"), show_col_types = FALSE, progress = FALSE)))
n_dup <- sum(duplicated(raw$TIMESTAMP_END))
raw <- raw[!duplicated(raw$TIMESTAMP_END), ]

# RG82 (SWRC; stamps are interval ends; missing code 6999; duplicate stamps averaged)
read_rg82 <- function(yy, depth) {
  f <- list.files(RG82_DIR, pattern = sprintf("^rg82vt%02d%s\\.(out|OUT)$", yy, if (depth == 5) "" else depth), full.names = TRUE)
  if (length(f) != 1) return(NULL)
  l <- readLines(f, warn = FALSE); l <- l[grepl("^[[:space:]]*[0-9]", l)]   # drop end-of-file marker line
  x <- utils::read.table(text = l, header = FALSE, sep = if (grepl(",", l[1])) "," else "")
  if (ncol(x) == 5) { names(x) <- c("doy", "hr", "mn", "SM", "ST"); x$year <- 2000 + yy }
  else names(x) <- c("site", "year", "doy", "hr", "mn", "SM", "ST")
  ts <- as.POSIXct(sprintf("%04d-01-01", x$year), tz = "UTC") + ((x$doy - 1) * 86400 + x$hr * 3600 + x$mn * 60)
  data.frame(TIMESTAMP_END = format(ts, "%Y%m%d%H%M"), depth = depth, value = ifelse(abs(x$SM) == 6999, NA, x$SM)) |>
    group_by(TIMESTAMP_END, depth) |> summarise(value = mean(value, na.rm = TRUE), .groups = "drop") |>
    mutate(value = ifelse(is.nan(value), NA, value))
}
rg <- if (dir.exists(RG82_DIR)) bind_rows(lapply(15:19, function(y) bind_rows(read_rg82(y, 5), read_rg82(y, 15)))) else NULL

m <- inner_join(fx, raw, by = "TIMESTAMP_END")
if (!is.null(rg)) {
  m <- m |> left_join(rg |> filter(depth == 5) |> select(TIMESTAMP_END, RG82_5 = value), by = "TIMESTAMP_END") |>
    left_join(rg |> filter(depth == 15) |> select(TIMESTAMP_END, RG82_15 = value), by = "TIMESTAMP_END")
}
stat <- function(d, sensor, period, comparison, expected) {
  ok <- is.finite(d)
  data.frame(sensor = sensor, period = period, comparison = comparison, expected_diff = expected,
             n_halfhours = sum(ok), frac_within_tol = if (sum(ok)) mean(abs(d[ok] - expected) <= TOL + 1e-9) else NA,   # 1e-9: floating point
             median_diff = if (sum(ok)) stats::median(d[ok]) else NA, mean_diff = if (sum(ok)) mean(d[ok]) else NA,
             max_abs_dev = if (sum(ok)) max(abs(d[ok] - expected)) else NA)
}
s5 <- m |> filter(SWC_F_MDS_1_QC == 0)
s15 <- m |> filter(SWC_F_MDS_2_QC == 0)
in5 <- inwin(s5$TIMESTAMP_END, W5)
in15 <- inwin(s15$TIMESTAMP_END, W15MASK) | inwin(s15$TIMESTAMP_END, W15OFF)
tab <- bind_rows(
  stat((s5$SWC_F_MDS_1 - s5$SWC_1_1_1)[!in5], "SWC5", "outside window, 2013-2020", "FLUXNET - Fsoil raw", 0),
  stat((s5$SWC_F_MDS_1 - s5$SWC_1_1_1)[in5], "SWC5", "inside Rule 11 window", "FLUXNET - Fsoil raw", 0),
  stat((s5$SWC_F_MDS_1 - (s5$SWC_1_1_1 - 8))[in5], "SWC5", "inside Rule 11 window", "FLUXNET - (Fsoil raw - 8.00)", 8),
  stat((s15$SWC_F_MDS_2 - s15$SWC_1_2_1)[!in15], "SWC15", "outside windows, 2013-2020", "FLUXNET - Fsoil raw", 0),
  stat((s15$SWC_F_MDS_2 - s15$SWC_1_2_1)[inwin(s15$TIMESTAMP_END, W15MASK)], "SWC15", "inside Rule 12 mask window", "FLUXNET - Fsoil raw", 0),
  stat((s15$SWC_F_MDS_2 - s15$SWC_1_2_1)[inwin(s15$TIMESTAMP_END, W15OFF)], "SWC15", "inside Rule 12 2019 window", "FLUXNET - Fsoil raw", 0)
)
if (!is.null(rg)) {
  out5 <- !in5 & s5$TIMESTAMP_END >= "201601010030" & s5$TIMESTAMP_END <= "201912312330"
  tab <- bind_rows(tab,
    stat((s5$SWC_F_MDS_1 - s5$RG82_5)[out5], "SWC5", "outside window, 2016-2019", "FLUXNET - RG82 5 cm", 0),
    stat((s5$SWC_F_MDS_1 - s5$RG82_5)[in5], "SWC5", "inside Rule 11 window", "FLUXNET - RG82 5 cm", 8),
    stat((s15$SWC_F_MDS_2 - s15$RG82_15)[!in15 & s15$TIMESTAMP_END >= "201601010030" & s15$TIMESTAMP_END <= "201912312330"],
         "SWC15", "outside windows, 2016-2019", "FLUXNET - RG82 15 cm", 0),
    stat((s15$SWC_F_MDS_2 - s15$RG82_15)[inwin(s15$TIMESTAMP_END, W15OFF)], "SWC15", "inside Rule 12 2019 window", "FLUXNET - RG82 15 cm", 2))
}
tab$passes <- tab$frac_within_tol >= PASS_FRAC
crit <- c(
  outside_SWC5  = isTRUE(tab$passes[tab$sensor == "SWC5" & tab$period == "outside window, 2013-2020"]),
  outside_SWC15 = isTRUE(tab$passes[tab$sensor == "SWC15" & tab$period == "outside windows, 2013-2020"]),
  plus8_vs_fsoil_corrected = isTRUE(tab$passes[tab$comparison == "FLUXNET - (Fsoil raw - 8.00)"]),
  plus8_vs_RG82 = isTRUE(tab$passes[tab$comparison == "FLUXNET - RG82 5 cm" & tab$period == "inside Rule 11 window"]))
apply_corr <- all(crit)
decision <- data.frame(site_id = "US-Wkg", corrections_applied = apply_corr,
  criteria = paste(paste0(names(crit), "=", crit), collapse = "; "),
  corrections = "SWC_F_MDS_1 -8.00 on TIMESTAMP_END 2017-03-01 00:00..2018-12-31 23:30; SWC_F_MDS_2 masked 2018-08-06 21:30..2018-12-31 23:30 and -2.00 on 2019-01-01 00:00..2019-12-31 23:30",
  tolerance = TOL, pass_fraction = PASS_FRAC, fsoil_duplicate_stamps_dropped = n_dup)

if (apply_corr) {
  ex_rows[[length(ex_rows) + 1]] <- data.frame(site_id = "US-Wkg", variable = "SWC_F_MDS_2",
    timestamp = "TIMESTAMP_END 2018-08-06 21:30/2018-12-31 23:30",
    reason = "Fsoil Rule 12 SWC15 mask (SWRC withholds RG82 15 cm), applied under Rule 6 after the identity test passed",
    threshold = "Rule 6 / Fsoil Rule 12", excluded_by = SCRIPT)
} else {
  log_unknowns(data.frame(date = format(Sys.Date()), site = "US-Wkg", item = "SWC corrections",
    question = paste0("Identity test failed (", decision$criteria, "); Fsoil Rule 11/12 corrections NOT applied. ",
                      "Is the FLUXNET SWC_F_MDS_1/2 the same sensor, and should the corrections apply?"),
    script = SCRIPT), SCRIPT)
}
log_exclusions(bind_rows(ex_rows), SCRIPT)
if (apply_corr) log_unknowns(data.frame(date = character(0), site = character(0), item = character(0),
                                        question = character(0), script = character(0)), SCRIPT)

f1 <- file.path(P2_OUT_DIR, "exclusions_applied.csv"); readr::write_csv(bind_rows(ex_tab), f1)
f2 <- file.path(P2_OUT_DIR, "wkg_swc_identity.csv"); readr::write_csv(mutate(tab, across(where(is.double), ~ round(.x, 4))), f2)
f3 <- file.path(P2_OUT_DIR, "wkg_corrections_decision.csv"); readr::write_csv(decision, f3)
si <- write_session_info(file.path(P2_OUT_DIR, "session_info_04.txt"))
inp <- p2_inputs(list(exclusions = "config/exclusions.csv",
  fsoil_raw_hh = paste0("Fsoil_aridlands (read-only) @ ", system(paste("git -C", shQuote(FSOIL), "rev-parse HEAD"), intern = TRUE), ": ",
                        paste(sub(paste0(FSOIL, "/"), "", FSOIL_HH), collapse = "; ")),
  rg82 = "Fsoil_aridlands side_projects/swrc_soil_moisture/data/external/swrc/rg82vt*.out (SWRC metDAP; read-only, not committed)"))
nt <- paste0("Statistics only. Corrections applied: ", apply_corr, ". Tolerance ", TOL, " percentage points; pass fraction ", PASS_FRAC, ".")
for (p in c(f1, f2, f3, si)) write_meta(rel(p), SCRIPT, inp, nt, "out/P2_qaqc/session_info_04.txt", run_time)
message("Identity test: ", decision$criteria, " -> corrections applied: ", apply_corr)
message("Script 04 complete: ", nrow(excl), " exclusion rules, ", length(ex_rows), " exclusion log rows, ",
        if (apply_corr) 0 else 1, " unknown.")
