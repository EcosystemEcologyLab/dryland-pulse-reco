## VENDORED CODE. Do not edit; adapter code is in R/fsoil_adapter.R.
## Source repository: EcosystemEcologyLab/Fsoil_aridlands
## Tag:    analysis-freeze-2026-12-16
## Commit: e7e928457890c190fe351f8a2b468c7d27c99031
## Source path: R/19_pulse_share_by_season.R
## Source git blob: d6a66da3acd797f79cd90b6491a3ef617c33a94a
## Lines: whole file
## Provides: observed pulse share of Reco by year and season, pooled with a year-block bootstrap, timing decomposition
## Vendored by R/09_vendor_fsoil.R on 2026-12-17 02:22 UTC (Rule 13). The body below is byte-identical to the source; tests/test_vendor_integrity.R checks it.
## ---- END VENDOR HEADER: everything below this line is verbatim from the source ----
# 19_pulse_share_by_season.R ---------------------------------------------------
# Descriptive: is the pulse share of Reco disproportionate WITHIN each season,
# or does the annual pulse share just reflect pulses falling in the (high-Reco)
# monsoon summer?
#
# For each year (2013-2020) and season, using the rainfall-event classification
# (pulse day = max_pulse_duration > 0; Scientific Rule 1):
#   frac_days  = pulse days / days with valid Reco
#   frac_reco  = sum(Reco on pulse days) / sum(Reco on all valid days)
#   ratio      = frac_reco / frac_days  (> 1 = pulse days over-contribute)
#
# Seasons (CLAUDE.md): Winter = DOY 305-366 and 1-59; Spring = DOY 60-181;
# Summer = DOY 182-304. Winter is assigned by calendar year (Jan-Feb and Nov-Dec
# of the same calendar year are pooled), so no day is shared between years.
# 2012 is excluded (only 2012-12-31 is in the record).
#
# This script does not stratify by soil moisture (Anastasia's matched SWC
# comparison covers that).
#
# Input:   out/derived/years_sum1_DM.csv
# Outputs: out/derived/pulse_share_by_season.csv
#          out/derived/pulse_share_by_season_pooled.csv
#          out/derived/pulse_share_by_season_summary.md
# -----------------------------------------------------------------------------

setup_path <- if (file.exists("R/00_setup.R")) "R/00_setup.R" else "00_setup.R"
source(setup_path)

ys1 <- read_csv("out/derived/years_sum1_DM.csv", show_col_types = FALSE) %>%
  mutate(date = as.Date(date), year = year(date), DOY = yday(date)) %>%
  filter(year >= 2013, year <= 2020, is.finite(meanRECO), !is.na(max_pulse_duration)) %>%
  mutate(
    season = case_when(DOY >= 60  & DOY <= 181 ~ "Spring",
                       DOY >= 182 & DOY <= 304 ~ "Summer",
                       TRUE                    ~ "Winter"),
    season = factor(season, levels = c("Winter", "Spring", "Summer")),
    pulse  = max_pulse_duration > 0
  )

share <- function(d) {
  d %>% summarise(
    n_days       = n(),
    n_pulse_days = sum(pulse),
    reco_total   = sum(meanRECO),
    reco_pulse   = sum(meanRECO[pulse]),
    mean_reco_pulse    = if (any(pulse))  mean(meanRECO[pulse])  else NA_real_,
    mean_reco_nonpulse = if (any(!pulse)) mean(meanRECO[!pulse]) else NA_real_,
    .groups = "drop"
  ) %>%
    mutate(frac_days = n_pulse_days / n_days,
           frac_reco = reco_pulse / reco_total,
           ratio     = frac_reco / frac_days,
           # share ratio cannot exceed 1/frac_days, so also report the rate ratio
           rate_ratio = mean_reco_pulse / mean_reco_nonpulse,
           excess_reco = reco_pulse - frac_days * reco_total)  # pulse Reco above proportional share
}

by_year_season <- bind_rows(
  ys1 %>% group_by(year, season) %>% share(),
  ys1 %>% group_by(year) %>% share() %>% mutate(season = "Annual")
) %>%
  mutate(season = factor(season, levels = c("Winter", "Spring", "Summer", "Annual"))) %>%
  arrange(year, season)

# Pooled over years, with a year-block bootstrap (resample years) for the ratio
set.seed(2026)
pooled_one <- function(d) share(d)
boot_ratio <- function(d_season, B = 2000) {
  yrs <- unique(d_season$year)
  replicate(B, {
    s <- sample(yrs, length(yrs), replace = TRUE)
    bd <- bind_rows(lapply(s, function(y) d_season[d_season$year == y, ]))
    r <- share(bd); r$ratio
  })
}
pooled <- bind_rows(lapply(c("Winter", "Spring", "Summer", "Annual"), function(s) {
  d <- if (s == "Annual") ys1 else filter(ys1, season == s)
  r <- share(d)
  b <- boot_ratio(d)
  yr <- filter(by_year_season, season == s)
  r %>% mutate(season = s,
               ratio_lo95 = unname(quantile(b, 0.025, na.rm = TRUE)),
               ratio_hi95 = unname(quantile(b, 0.975, na.rm = TRUE)),
               years_with_pulses = sum(yr$n_pulse_days > 0),
               years_ratio_gt1   = sum(yr$ratio > 1, na.rm = TRUE),
               median_year_ratio = median(yr$ratio, na.rm = TRUE))
})) %>% relocate(season)

# Where does the annual excess come from? Share of the summed seasonal excess
excess_by_season <- by_year_season %>% filter(season != "Annual") %>%
  group_by(season) %>% summarise(excess_reco = sum(excess_reco), .groups = "drop") %>%
  mutate(share_of_excess = excess_reco / sum(excess_reco))

# Annual pulse share expected if pulse days were proportional WITHIN each season
# (i.e. the part of the annual disproportion explained by season timing alone)
timing_only <- by_year_season %>% filter(season != "Annual") %>%
  group_by(year) %>%
  summarise(frac_reco_obs   = sum(reco_pulse) / sum(reco_total),
            frac_reco_timing = sum(frac_days * reco_total) / sum(reco_total),
            frac_days        = sum(n_pulse_days) / sum(n_days), .groups = "drop")

write_csv(by_year_season, "out/derived/pulse_share_by_season.csv")
write_csv(pooled,         "out/derived/pulse_share_by_season_pooled.csv")
write_csv(timing_only,    "out/derived/pulse_share_timing_decomposition.csv")

# --- Markdown summary ---------------------------------------------------------
f2 <- function(x) sprintf("%.2f", x); pc <- function(x) sprintf("%.0f%%", 100 * x)
tab_year <- by_year_season %>%
  transmute(row = sprintf("| %d | %s | %d | %s | %s | %s |", year, season, n_days,
                          pc(frac_days), pc(frac_reco), ifelse(is.finite(ratio), f2(ratio), "–")))
tab_pool <- pooled %>%
  transmute(row = sprintf("| %s | %d | %s | %s | %s (%s–%s) | %s | %s | %d of %d |", season, n_days,
                          pc(frac_days), pc(frac_reco), f2(ratio), f2(ratio_lo95), f2(ratio_hi95),
                          f2(1 / frac_days), f2(rate_ratio), years_ratio_gt1, years_with_pulses))
ann <- filter(pooled, season == "Annual")
tim <- timing_only %>% summarise(across(c(frac_reco_obs, frac_reco_timing, frac_days), mean))
md <- c(
  "# Pulse share of Reco within season, US-Wkg 2013–2020",
  "",
  "Generated by `R/19_pulse_share_by_season.R` from `out/derived/years_sum1_DM.csv`.",
  "Pulse day = inside a rainfall-event window (`max_pulse_duration > 0`). Only days",
  "with valid daily Reco count. Ratio = (pulse share of Reco) / (pulse share of days).",
  "95% interval for the pooled ratio is a year-block bootstrap (2000 resamples of years).",
  "",
  "## Pooled over 2013–2020",
  "",
  "| Season | Days | Pulse days | Pulse share of Reco | Share ratio (95% CI) | Max possible ratio | Rate ratio (pulse/non-pulse mean Reco) | Years with ratio > 1 |",
  "|---|---|---|---|---|---|---|---|",
  tab_pool$row,
  "",
  "The share ratio is capped at 1/(pulse share of days), which is 1.38 in summer. The rate",
  "ratio is not capped, but it does not separate a pulse effect from wetter soil.",
  "",
  "## Seasonal origin of the annual excess",
  "",
  "Excess = Reco on pulse days minus what those days would carry at the season's mean rate.",
  "",
  sprintf("- %s: %s of the summed excess", excess_by_season$season, pc(excess_by_season$share_of_excess)),
  "",
  sprintf(paste0("Mean over years: pulse days are %s of days and carry %s of annual Reco. ",
                 "If pulse days were proportional within each season, timing alone would ",
                 "give %s."), pc(tim$frac_days), pc(tim$frac_reco_obs), pc(tim$frac_reco_timing)),
  "",
  "## By year and season",
  "",
  "| Year | Season | Days | Pulse days | Pulse share of Reco | Ratio |",
  "|---|---|---|---|---|---|",
  tab_year$row
)
writeLines(md, "out/derived/pulse_share_by_season_summary.md")
message("Wrote out/derived/pulse_share_by_season.csv, _pooled.csv, _timing_decomposition.csv, _summary.md")
print(pooled)
print(excess_by_season)
print(timing_only)
