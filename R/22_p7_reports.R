## R/22_p7_reports.R — P7 item 5: figures and README results (results only).
##
## Usage (project root):  Rscript R/22_p7_reports.R
## Inputs: out/P7_hypothesis/criteria.csv, contrast_D.csv, bias_by_class.csv, params_PNP.csv,
##   params_check.csv (R/21); out/P5_oos/partA/site_year_metrics.csv (check of annual residuals);
##   out/P7_hypothesis/README.md (the pre-registered stub: everything above "## Results" is kept
##   byte for byte; the results are written below it).
## Outputs (out/P7_hypothesis/, each with .meta.json): figures/fig_bias_by_class.png,
##   fig_D_by_model.png, fig_D_by_season.png, fig_pulse_deficit_annual.png, README.md,
##   report_check.csv, session_info_22.txt.

source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
suppressPackageStartupMessages({ library(dplyr); library(ggplot2); library(tidyr) })
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
run_time <- Sys.time()
SCRIPT <- "R/22_p7_reports.R"
OUT <- file.path(PROJECT_ROOT, "out", "P7_hypothesis"); FIG <- file.path(OUT, "figures")
dir.create(FIG, recursive = TRUE, showWarnings = FALSE)
SITES <- c("US-Wkg", "US-Whs", "US-SRG", "US-SRM")
P5M <- c("P5 Mean", "P5 P-NP", "P5 Threshold")
COL3 <- c("#257de0", "#f47230", "#00b894"); GREY <- "#9c9c9c"; INK <- "#191919"; INK2 <- "#666666"

rd <- function(f) utils::read.csv(file.path(OUT, f), stringsAsFactors = FALSE)
crit <- rd("criteria.csv"); cd <- rd("contrast_D.csv"); bias <- rd("bias_by_class.csv")
par <- rd("params_PNP.csv"); pchk <- rd("params_check.csv")
sy5 <- utils::read.csv(file.path(PROJECT_ROOT, "out", "P5_oos", "partA", "site_year_metrics.csv"), stringsAsFactors = FALSE)

# ---- Check: P7 annual residuals (P5 models, held-out, P5 days) equal P5 site_year_metrics ------
lab5 <- c("Mean" = "P5 Mean", "P-NP switch" = "P5 P-NP", "Threshold switch" = "P5 Threshold")
chk <- bias |> filter(day_set == "P5 days", scheme == "rain pulse", season == "Year", class == "all", form %in% P5M) |>
  inner_join(sy5 |> transmute(site_id, year, form = unname(lab5[model]), ho = resid_reco_gC_heldout, is = resid_reco_gC_insample),
             by = c("site_id", "year", "form")) |>
  mutate(p5 = ifelse(pred_type == "held-out", ho, is), abs_diff = abs(sum_resid_gC_m2 - p5))
report_check <- chk |> group_by(site_id, pred_type) |>
  summarise(check = "annual residual (g C m-2), P5 models, vs out/P5_oos/partA/site_year_metrics.csv", n_rows = n(),
            max_abs_diff = max(abs_diff), .groups = "drop") |> mutate(pass = max_abs_diff <= 1e-6)
stopifnot(nrow(chk) > 0)

theme_p7 <- theme_bw(base_size = 10) +
  theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = "#e6e6e6", linewidth = 0.3),
        strip.background = element_rect(fill = "#f3f3f3", colour = NA), legend.position = "bottom",
        text = element_text(colour = INK), axis.text = element_text(colour = INK2))
sw <- cd |> filter(scheme == "rain pulse", pred_type == "held-out", driver %in% c("hh", "P5"))
grp_of <- function(form, anchor, site) case_when(form %in% P5M ~ "P5 models",
                                                 anchor %in% c("A1", "A2") | form == "DALEC" ~ "P6 forms, published anchors (A1, A2) or no moisture term (DALEC)",
                                                 TRUE ~ "P6 forms, A3 (not as published)")
GCOL <- c("P5 models" = COL3[1], "P6 forms, published anchors (A1, A2) or no moisture term (DALEC)" = COL3[2], "P6 forms, A3 (not as published)" = GREY)
MSHAPE <- c("P5" = 16, "single" = 17, "P-NP" = 1)

# fig_bias_by_class: whole-year B, non-pulse (x) vs pulse (y), median and 95% CI over test years
bb <- sw |> filter(quantity %in% c("B_pulse", "B_nonpulse"), (day_set == "P5 days" & form %in% P5M) | (day_set == "P6 days" & !form %in% P5M)) |>
  select(site_id, form, mode, anchor_set, quantity, median, ci_lo, ci_hi) |>
  pivot_wider(names_from = quantity, values_from = c(median, ci_lo, ci_hi)) |>
  mutate(group = grp_of(form, anchor_set, site_id), site_id = factor(site_id, SITES),
         group = factor(group, names(GCOL)), mode = factor(mode, names(MSHAPE)))
p <- ggplot(bb, aes(median_B_nonpulse, median_B_pulse, colour = group, shape = mode)) +
  geom_hline(yintercept = 0, colour = "#cfcfcf", linewidth = 0.3) + geom_vline(xintercept = 0, colour = "#cfcfcf", linewidth = 0.3) +
  geom_abline(slope = 1, intercept = 0, colour = INK2, linetype = "dashed", linewidth = 0.4) +
  geom_errorbar(aes(ymin = ci_lo_B_pulse, ymax = ci_hi_B_pulse), width = 0, alpha = 0.35, linewidth = 0.3) +
  geom_errorbarh(aes(xmin = ci_lo_B_nonpulse, xmax = ci_hi_B_nonpulse), height = 0, alpha = 0.35, linewidth = 0.3) +
  geom_point(data = filter(bb, group != "P5 models"), size = 1.8, alpha = 0.85) +
  geom_point(data = filter(bb, group == "P5 models"), size = 2.6) +
  geom_text(data = filter(bb, group == "P5 models"), aes(label = sub("P5 ", "", form)), colour = INK, size = 2.6, hjust = -0.15, vjust = -0.4, show.legend = FALSE) +
  facet_wrap(~site_id, nrow = 2, scales = "free") + scale_colour_manual(values = GCOL, name = NULL) + scale_shape_manual(values = MSHAPE, name = "Mode") +
  labs(x = "B on non-pulse days (whole test year)", y = "B on pulse days (whole test year)",
       title = "Relative bias B = sum(pred)/sum(obs) - 1 by day class, held-out",
       subtitle = "Median over test years with 95% bootstrap CI; dashed line 1:1. P5 models on P5 days, P6 forms on P6 days (driver hh).") +
  guides(colour = guide_legend(ncol = 1)) + theme_p7
ggsave(file.path(FIG, "fig_bias_by_class.png"), p, width = 10, height = 9, dpi = 150)

# fig_D_by_model: season-weighted D, P5 models then P6 forms
dm <- sw |> filter(quantity == "D_season_weighted", (day_set == "P5 days" & form %in% P5M) | (day_set == "P6 days" & !form %in% P5M)) |>
  mutate(anchor = ifelse(form %in% P5M, "P5 (P5 days)", ifelse(anchor_set == "none", "none (DALEC)", anchor_set)),
         anchor = factor(anchor, c("P5 (P5 days)", "none (DALEC)", "A1", "A2", "A3")),
         site_id = factor(site_id, SITES), mode = factor(mode, names(MSHAPE)))
forms_order <- c(P5M, sort(setdiff(unique(dm$form), P5M)))
dm$form <- factor(dm$form, rev(forms_order))
ACOL <- c("P5 (P5 days)" = INK, "none (DALEC)" = COL3[3], "A1" = COL3[1], "A2" = COL3[2], "A3" = GREY)
p <- ggplot(dm, aes(median, form, colour = anchor, shape = mode, group = interaction(anchor, mode))) +
  geom_vline(xintercept = 0, colour = INK2, linewidth = 0.4) +
  geom_errorbarh(aes(xmin = ci_lo, xmax = ci_hi), height = 0, linewidth = 0.35, position = position_dodge(width = 0.75)) +
  geom_point(size = 1.8, position = position_dodge(width = 0.75)) +
  facet_wrap(~site_id, nrow = 1) + scale_colour_manual(values = ACOL, name = "Anchor set") + scale_shape_manual(values = MSHAPE, name = "Mode") +
  labs(x = "Season-weighted D = B_pulse - B_nonpulse (median over test years, 95% bootstrap CI)", y = NULL,
       title = "Season-weighted contrast D, held-out, rain-pulse classes",
       subtitle = "A3 rows are not as published (not counted for P4/P5). Driver hh.") + theme_p7
ggsave(file.path(FIG, "fig_D_by_model.png"), p, width = 13, height = 8, dpi = 150)

# fig_D_by_season: P5 models, held-out, P5 days
qlab <- c(D_Winter = "Winter", D_Spring = "Spring", D_Summer = "Summer", D_year = "Whole year", D_season_weighted = "Season-weighted")
ds <- cd |> filter(day_set == "P5 days", scheme == "rain pulse", pred_type == "held-out", form %in% P5M, quantity %in% names(qlab)) |>
  mutate(q = factor(qlab[quantity], qlab), form = factor(form, P5M), site_id = factor(site_id, SITES))
p <- ggplot(ds, aes(q, median, colour = form)) + geom_hline(yintercept = 0, colour = INK2, linewidth = 0.4) +
  geom_errorbar(aes(ymin = ci_lo, ymax = ci_hi), width = 0, linewidth = 0.5, position = position_dodge(width = 0.6)) +
  geom_point(size = 2.2, position = position_dodge(width = 0.6)) +
  facet_wrap(~site_id, nrow = 2) + scale_colour_manual(values = stats::setNames(COL3, P5M), name = NULL) +
  labs(x = NULL, y = "D = B_pulse - B_nonpulse (median, 95% bootstrap CI)", title = "D by season, P5 models, held-out, P5 days",
       subtitle = "Season cells with < 10 pulse days dropped; years defined per cell in README section 10") + theme_p7
ggsave(file.path(FIG, "fig_D_by_season.png"), p, width = 10, height = 7, dpi = 150)

# fig_pulse_deficit_annual: summed pulse-day residual per test year, P5 Mean and P-NP
pdf <- bias |> filter(day_set == "P5 days", scheme == "rain pulse", pred_type == "held-out", season == "Year", class == "pulse",
                      form %in% c("P5 Mean", "P5 P-NP")) |> mutate(site_id = factor(site_id, SITES)) |>
  arrange(site_id, form, year) |> group_by(site_id, form) |> mutate(run = cumsum(c(1, diff(year) > 1))) |> ungroup()
yr_breaks <- function(l) { by <- if (diff(l) > 12) 4 else 2; seq(ceiling(l[1] / by) * by, floor(l[2]), by = by) }
p <- ggplot(pdf, aes(year, sum_resid_gC_m2, colour = form)) + geom_hline(yintercept = 0, colour = INK2, linewidth = 0.4) +
  geom_line(aes(group = interaction(form, run)), linewidth = 0.6) + geom_point(size = 1.8) + facet_wrap(~site_id, nrow = 2, scales = "free_x") +
  scale_x_continuous(breaks = yr_breaks) +
  scale_colour_manual(values = c("P5 Mean" = COL3[1], "P5 P-NP" = COL3[2]), name = NULL) +
  labs(x = "Test year", y = "Summed pulse-day residual, predicted - observed (g C m-2)",
       title = "Annual pulse-day residual, held-out, P5 days", subtitle = "Lines join consecutive test years only") + theme_p7
ggsave(file.path(FIG, "fig_pulse_deficit_annual.png"), p, width = 10, height = 7, dpi = 150)

# ---- README ----------------------------------------------------------------------------------
f3 <- function(x) ifelse(is.na(x), "NA", formatC(x, format = "f", digits = 3))
ci3 <- function(m, lo, hi) sprintf("%s [%s, %s]", f3(m), f3(lo), f3(hi))
md_table <- function(df) {
  fmt <- function(x) if (is.numeric(x)) { if (all(is.na(x) | x == round(x))) ifelse(is.na(x), "NA", format(x, scientific = FALSE, trim = TRUE)) else f3(x) } else as.character(x)
  df <- as.data.frame(lapply(df, function(x) gsub("|", "\\|", fmt(x), fixed = TRUE)), check.names = FALSE)
  names(df) <- gsub("|", "\\|", names(df), fixed = TRUE)
  c(paste0("| ", paste(names(df), collapse = " | "), " |"), paste0("|", paste(rep("---", ncol(df)), collapse = "|"), "|"),
    apply(df, 1, function(r) paste0("| ", paste(r, collapse = " | "), " |")))
}
stub <- readLines(file.path(OUT, "README.md"))
cut_at <- which(stub == "## Results")
if (length(cut_at) != 1) stop("README stub: expected one '## Results' line")
pre <- stub[seq_len(cut_at - 1)]

ccount <- crit |> filter(counted) |> group_by(prediction) |>
  summarise(unit = ifelse(prediction[1] %in% c("P4", "P5"), "site x form x anchor set", "site"), n_tested = n(),
            met = sum(result == "met"), not_met = sum(result == "not met"), not_testable = sum(result == "not testable"),
            sites_with_any_met = n_distinct(site_id[result == "met"]), .groups = "drop")
c13 <- crit |> filter(prediction %in% c("P1", "P2", "P3")) |>
  transmute(Prediction = prediction, Site = site_id, Model = form, `D season-weighted [95% CI]` = ci3(D_median, D_ci_lo, D_ci_hi),
            `Years` = n_years,
            `Other values` = case_when(
              prediction == "P1" ~ paste0("B_nonpulse ", ci3(B_nonpulse_median, B_nonpulse_ci_lo, B_nonpulse_ci_hi)),
              prediction == "P2" ~ sprintf("P5 Mean D %s; n/(1+n) full period pulse %s, non-pulse %s; folds pulse > non-pulse %s of %s",
                                           f3(D_ref_median), f3(frac_pulse_full), f3(frac_nonpulse_full), n_folds_pulse_gt_nonpulse, n_folds),
              prediction == "P3" ~ sprintf("P5 P-NP D %s; |D_thr| - |D_PNP| %s", f3(D_ref_median), ci3(diff_median, diff_ci_lo, diff_ci_hi))),
            `Part a` = part_a, `Part b` = part_b, Result = result) |> arrange(Prediction, match(Site, SITES))
p45 <- function(pred, counted_flag) crit |> filter(prediction == pred, counted == counted_flag) |>
  transmute(Site = site_id, Form = form, `Anchor set` = anchor_set, Driver = driver,
            `D [95% CI]` = ci3(D_median, D_ci_lo, D_ci_hi), Years = n_years,
            Other = if (pred == "P5") sprintf("D single %s; reduction %s; median change annual %s, pulse-day %s g C m-2",
                                              f3(D_ref_median), ci3(diff_median, diff_ci_lo, diff_ci_hi),
                                              f3(median_change_annual_resid_gC_m2), f3(median_change_pulse_resid_gC_m2)) else "",
            `Part a` = part_a, `Part b` = if (pred == "P5") as.character(part_b) else "", Result = result) |>
  arrange(match(Site, SITES), `Anchor set`, Driver, Form)
dropcol <- function(df) df[, vapply(df, function(x) !all(x == ""), TRUE), drop = FALSE]
p4_counts <- crit |> filter(prediction %in% c("P4", "P5"), counted) |> group_by(prediction, site_id, anchor_set) |>
  summarise(forms = n(), met = sum(result == "met"), not_met = sum(result == "not met"), not_testable = sum(result == "not testable"), .groups = "drop") |>
  arrange(prediction, match(site_id, SITES), anchor_set)
season_tab <- cd |> filter(day_set == "P5 days", scheme == "rain pulse", pred_type == "held-out", form %in% P5M, quantity %in% names(qlab)) |>
  transmute(site_id, form, q = qlab[quantity], v = ci3(median, ci_lo, ci_hi)) |> pivot_wider(names_from = q, values_from = v) |>
  arrange(match(site_id, SITES), match(form, P5M))
season_meta <- cd |> filter(day_set == "P5 days", scheme == "rain pulse", pred_type == "held-out", form == "P5 Mean", quantity == "D_season_weighted") |>
  transmute(Site = site_id, `Test years` = n_test_years, `Season cells` = n_season_cells, `Dropped, < 10 pulse days` = n_dropped_lt10_pulse,
            `Dropped, other` = n_dropped_other, `Years with < 10 pulse days (whole year)` = n_years_lt10_pulse_days_whole_year,
            `w Winter` = w_Winter, `w Spring` = w_Spring, `w Summer` = w_Summer) |> arrange(match(Site, SITES))
sens <- function(flt) cd |> filter(day_set == "P5 days", form %in% P5M, quantity %in% c("D_season_weighted", "D_year", "B_pulse", "B_nonpulse")) |> flt() |>
  transmute(site_id, form, q = quantity, v = ci3(median, ci_lo, ci_hi)) |> pivot_wider(names_from = q, values_from = v) |>
  rename(`B high class` = B_pulse, `B low class` = B_nonpulse) |> arrange(match(site_id, SITES), match(form, P5M))
sens_thr <- sens(function(d) filter(d, scheme == "threshold class", pred_type == "held-out"))
sens_in <- sens(function(d) filter(d, scheme == "rain pulse", pred_type == "in-sample"))
p5_on_p6 <- cd |> filter(day_set == "P6 days", form %in% P5M, scheme == "rain pulse", quantity == "D_season_weighted") |>
  transmute(Site = site_id, Model = form, `D season-weighted [95% CI]` = ci3(median, ci_lo, ci_hi), Years = n_years_defined) |>
  arrange(match(Site, SITES), match(Model, P5M))
par_tab <- par |> filter(subset %in% c("Pulse", "NonPulse")) |>
  mutate(kind = ifelse(fold == "full period", "full", "fold")) |> group_by(site_id, subset) |>
  summarise(full = gpp_indep_frac[kind == "full"], fold_median = stats::median(gpp_indep_frac[kind == "fold"]),
            fold_min = min(gpp_indep_frac[kind == "fold"]), fold_max = max(gpp_indep_frac[kind == "fold"]), n_folds = sum(kind == "fold"), .groups = "drop") |>
  arrange(match(site_id, SITES), desc(subset)) |>
  rename(Site = site_id, Subset = subset, `n/(1+n) full period` = full, `fold median` = fold_median, `fold min` = fold_min, `fold max` = fold_max, Folds = n_folds)
ab <- par |> filter(at_bound != "")
pck <- pchk |> group_by(site_id, check) |> summarise(n = n(), max_abs_diff = max(abs_diff), pass = all(pass), .groups = "drop") |>
  arrange(match(site_id, SITES), check)

res <- c("## Results", "",
  "All values are held-out (leave-one-year-out) unless stated otherwise. D = B_pulse - B_nonpulse; B = sum(predicted) / sum(observed) - 1.",
  "Medians are over test years, with 95% bootstrap CIs (P5 index matrix, seed 20261217, 2000 draws). Definitions: section 2.", "",
  "### 3. Criteria: counts (counted rows only)", "", md_table(ccount), "",
  "### 4. P1–P3 by site (P5 models, P5 days)", "", md_table(c13), "",
  "### 5. P2 parameters: GPP-independent fraction n/(1+n), P5 P-NP", "",
  "From `params_PNP.csv`. Folds are every leave-one-year-out fold (all years).", "", md_table(par_tab), "",
  if (nrow(ab)) c(paste0("Parameters at a bound in these fits: ", paste(sprintf("%s %s %s (%s)", ab$site_id, ab$fold, ab$subset, ab$at_bound), collapse = "; "), "."), "") else
    c("No P5 P-NP parameter (full period or fold) is at a bound.", ""),
  "### 6. P4 and P5: counts by site and anchor set (counted rows)", "", md_table(p4_counts), "",
  "### 7. P4 by form (counted: US-Wkg and US-Whs A1 and A2, DALEC at all sites; driver hh; single mode)", "", md_table(dropcol(p45("P4", TRUE))), "",
  "### 8. P5 by form (counted rows; D shown is P-NP mode)", "", md_table(p45("P5", TRUE)), "",
  "### 9. Not as published (not counted): A3 forms at all four sites and the US-Wkg daily-driver variant", "",
  "#### P4", "", md_table(dropcol(p45("P4", FALSE))), "", "#### P5", "", md_table(p45("P5", FALSE)), "",
  "### 10. D by season, P5 models, P5 days", "", md_table(season_tab), "",
  "Season cells and weights (w = season share of observed pulse-day Reco over all test years; P5 days):", "", md_table(season_meta), "",
  "### 11. Sensitivity (not used for the criteria)", "",
  "#### 11a. Threshold model's own classes (H >= fold cutoff = high class), held-out, P5 days", "", md_table(sens_thr), "",
  "#### 11b. In-sample (full-period fits), rain-pulse classes, P5 days", "", md_table(sens_in), "",
  "#### 11c. P5 models scored on the P6 days (the day set of the P6 forms), held-out", "", md_table(p5_on_p6), "",
  "### 12. Figures", "",
  "- `figures/fig_bias_by_class.png`: B on non-pulse (x) vs pulse (y) days, whole test year, every model, with CIs and the 1:1 line.",
  "- `figures/fig_D_by_model.png`: season-weighted D with CIs, P5 models then P6 forms, by anchor set and mode.",
  "- `figures/fig_D_by_season.png`: D per season, whole year and season-weighted, P5 Mean, P-NP and threshold.",
  "- `figures/fig_pulse_deficit_annual.png`: summed pulse-day residual (g C m-2) by test year, P5 Mean and P-NP.", "",
  "![](figures/fig_bias_by_class.png)", "", "![](figures/fig_D_by_model.png)", "", "![](figures/fig_D_by_season.png)", "",
  "![](figures/fig_pulse_deficit_annual.png)", "",
  "### 13. Checks", "",
  "P5 P-NP rerun against P5 (tolerance 1e-6; `params_check.csv`):", "", md_table(pck), "",
  "P7 annual residuals of the P5 models against `out/P5_oos/partA/site_year_metrics.csv` (`report_check.csv`):", "", md_table(report_check), "",
  "### 14. Unattended choices made during the run (in addition to section 2)", "",
  "- The fold parameters were collected by running only the vendored 07b script (P-NP) and the P5 P-NP fold loop; the 07 threshold script was not rerun (P3 and the threshold sensitivity use the saved P5 predictions and fold cutoffs).",
  "- The in-sample threshold classes use the full-period cutoff of P4 primary (`out/P4_fits/primary/cutoffs.csv`, 'full data'), the run whose in-sample predictions P5 kept.",
  "- `bias_by_class.csv` also holds class 'all' (every fitted day) rows: the annual residual used in the P5 test.",
  "- Variants in the P6 files with driver 'daily' (US-Wkg A1 forms and DALEC) are reported under 'not as published' and in `contrast_D.csv`, and left out of the figures.",
  "- The judgement calls in section 2 are also in `logs/unknown_log.csv` (script key `R/21_p7_metrics.R`).")
writeLines(c(pre, res), file.path(OUT, "README.md"))

# ---- Meta ------------------------------------------------------------------------------------
w <- function(df, f) { p <- file.path(OUT, f); readr::write_csv(df, p, na = ""); p }
outs <- c(w(report_check, "report_check.csv"), file.path(FIG, c("fig_bias_by_class.png", "fig_D_by_model.png", "fig_D_by_season.png", "fig_pulse_deficit_annual.png")),
          file.path(OUT, "README.md"))
si <- write_session_info(file.path(OUT, "session_info_22.txt"))
inp_src <- list(p7 = "out/P7_hypothesis/criteria.csv, contrast_D.csv, bias_by_class.csv, params_PNP.csv, params_check.csv (R/21)",
                p5 = "out/P5_oos/partA/site_year_metrics.csv", stub = "out/P7_hypothesis/README.md sections 1-2 (commit 4bb0c66)")
for (p in c(outs, si)) write_meta(rel(p), SCRIPT, inp_src, "P7 figures and README (results only).", rel(si), run_time)
message("Script 22 complete; report check ", ifelse(all(report_check$pass), "pass", "FAIL"), ".")
