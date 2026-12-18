## R/20_p6_reports.R — P6 sections 4-5: metrics, figures and README.
##
## Usage (project root):  Rscript R/20_p6_reports.R
## Inputs: data/processed/p6/p6_inputs_<SITE>.rds (R/18), p6_pred_<SITE>.csv (R/19);
##   out/P6_lsm/anchors.csv, forms.csv, scalar_inputs_check.csv (R/18), params.csv, fold_rmse.csv,
##   fit_problems.csv (R/19); P5: data/processed/p5/p5_partA_daily_<SITE>.csv (held-out and
##   in-sample predictions of Mean, P-NP and threshold; not refitted), out/P5_oos/partA/
##   params_full_period.csv and site_summary.csv (reproduction check).
##
## Metrics, per site, anchor set, driver, form and mode, on the P6 fitted days (P5 Part A fitted
## days with a measured tower SWC day; the P5 models are evaluated on the same days):
##   CV RMSE = mean of the held-out fold RMSEs over the P5 test years (>= 90 P5 fitted days);
##   per test year (fitted days of that year): annual Reco = sum of daily means x 86400 x 1e-6 x
##   12.011 g C m-2; pulse-day share = 100 x Reco on pulse days / Reco on all fitted days;
##   pulse-share residual = predicted - observed (pp); value added (VA) = |P5 Mean residual| -
##   |form residual| (pp), held-out; medians over test years with the P5 bootstrap (seed
##   20261217, 2000 draws, one index matrix per site, quantile type 7 95% CI);
##   annual Reco across test years: Pearson r, RMSE (g C m-2) and SD ratio (SD predicted / SD
##   observed), held-out;
##   full-period AIC = n log(RSS/n) + 2k (vendored aic_ls), in-sample, k = parameters per fit x
##   number of fits (x 2 in P-NP mode); P5 models k = 4 (Mean), 8 (P-NP), 9 (threshold).
##
## Outputs (out/P6_lsm/), each with .meta.json: metrics.csv, site_year_metrics.csv,
##   p5_reproduction_check.csv, figures/fig_*.png, README.md, session_info_20.txt.

source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
source("R/units.R")
source("R/p6_engine.R")
suppressPackageStartupMessages({ library(ggplot2); library(tidyr) })
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
run_time <- Sys.time()
SCRIPT <- "R/20_p6_reports.R"
FIG <- file.path(P6_OUT_DIR, "figures"); dir.create(FIG, recursive = TRUE, showWarnings = FALSE)
P5_PRED_DIR <- file.path(PROCESSED_DIR, "p5")
BOOT_SEED <- 20261217L; BOOT_N <- 2000L            # P5 (R/17_p5_reports.R)
G_PER_DAY <- SECONDS_PER_DAY * 1e-6 * G_PER_MOL_C
P5_K <- c(Mean = 4L, PNP = 8L, Threshold = 9L)
P5_LAB <- c(Mean = "P5 Mean", PNP = "P5 P-NP", Threshold = "P5 Threshold")
PRIMARY_SET <- c("US-Wkg" = "A1", "US-Whs" = "A1", "US-SRG" = "A3", "US-SRM" = "A3")
FORM_ORDER <- c(names(P6_FORMS), P5_LAB)
FORM_LAB <- c(vapply(P6_FORMS, `[[`, "", "model"), stats::setNames(P5_LAB, P5_LAB))

anchors <- utils::read.csv(file.path(P6_OUT_DIR, "anchors.csv"), stringsAsFactors = FALSE)
forms <- utils::read.csv(file.path(P6_OUT_DIR, "forms.csv"), stringsAsFactors = FALSE)
checks18 <- utils::read.csv(file.path(P6_OUT_DIR, "scalar_inputs_check.csv"), stringsAsFactors = FALSE)
params <- utils::read.csv(file.path(P6_OUT_DIR, "params.csv"), stringsAsFactors = FALSE)
foldr <- utils::read.csv(file.path(P6_OUT_DIR, "fold_rmse.csv"), stringsAsFactors = FALSE)
problems <- utils::read.csv(file.path(P6_OUT_DIR, "fit_problems.csv"), stringsAsFactors = FALSE)
p5par <- utils::read.csv(file.path(PROJECT_ROOT, "out", "P5_oos", "partA", "params_full_period.csv"), stringsAsFactors = FALSE)
p5sum <- utils::read.csv(file.path(PROJECT_ROOT, "out", "P5_oos", "partA", "site_summary.csv"), stringsAsFactors = FALSE)

# ---- Assemble daily predictions (P6 forms and P5 models on the same days) --------------------
inputs <- lapply(stats::setNames(P6_SITES, P6_SITES), function(s) readRDS(file.path(P6_DATA_DIR, sprintf("p6_inputs_%s.rds", s))))
daily <- bind_rows(lapply(P6_SITES, function(s) {
  days <- inputs[[s]]$days
  p6 <- readr::read_csv(file.path(P6_DATA_DIR, sprintf("p6_pred_%s.csv", s)), show_col_types = FALSE)
  base <- transmute(days, date = as.Date(date), year, obs = y, pulse, test_fold)
  p5 <- bind_rows(lapply(names(P5_LAB), function(m) transmute(days, date = as.Date(date), anchor_set = "P5", driver = "P5", form = P5_LAB[[m]],
                                                              mode = "P5", in_pred = .data[[paste0("in_", m)]], out_pred = .data[[paste0("out_", m)]])))
  bind_rows(mutate(p6, date = as.Date(date)), p5) |> left_join(base, by = "date") |> mutate(site_id = s, .before = 1)
}))
stopifnot(!anyNA(daily$out_pred), !anyNA(daily$obs))
KEY <- c("site_id", "anchor_set", "driver", "form", "mode")

# ---- Per test year ---------------------------------------------------------------------------
tot <- function(x) sum(x) * G_PER_DAY
shr <- function(x, p) 100 * sum(x[p]) / sum(x)
sy <- daily |> filter(test_fold) |> group_by(across(all_of(KEY)), year) |>
  summarise(n_days = n(), n_pulse_days = sum(pulse), obs_reco_gC = tot(obs), pred_reco_gC = tot(out_pred), pred_reco_gC_insample = tot(in_pred),
            obs_share_pct = shr(obs, pulse), pred_share_pct = shr(out_pred, pulse), pred_share_pct_insample = shr(in_pred, pulse),
            rmse = sqrt(mean((obs - out_pred)^2)), .groups = "drop") |>
  mutate(resid_reco_gC = pred_reco_gC - obs_reco_gC, resid_share_pp = pred_share_pct - obs_share_pct,
         resid_share_pp_insample = pred_share_pct_insample - obs_share_pct)
mres <- sy |> filter(form == "P5 Mean") |> transmute(site_id, year, m_share = resid_share_pp, m_reco = resid_reco_gC)
sy <- sy |> left_join(mres, by = c("site_id", "year")) |>
  mutate(va_share_pp = abs(m_share) - abs(resid_share_pp), va_reco_gC = abs(m_reco) - abs(resid_reco_gC)) |> select(-m_share, -m_reco)

# ---- Bootstrap (P5 index matrices) and metrics -------------------------------------------------
idx_by_site <- lapply(stats::setNames(P6_SITES, P6_SITES), function(s) {
  k <- length(unique(sy$year[sy$site_id == s])); set.seed(BOOT_SEED)
  matrix(sample.int(k, k * BOOT_N, replace = TRUE), nrow = BOOT_N)
})
boot_med <- function(v, idx) { bm <- apply(idx, 1, function(i) stats::median(v[i])); c(stats::median(v), unname(stats::quantile(bm, c(0.025, 0.975)))) }
k_of <- function(form, mode) ifelse(form %in% P5_LAB, P5_K[match(form, P5_LAB)],
                                    vapply(form, function(f) if (f %in% names(P6_FORMS)) p6_k(P6_FORMS[[f]]) else NA_integer_, 0L) * ifelse(mode == "P-NP", 2L, 1L))
full <- daily |> group_by(across(all_of(KEY))) |>
  summarise(n_days = n(), rss = sum((obs - in_pred)^2), full_rmse = sqrt(mean((obs - in_pred)^2)), .groups = "drop") |>
  mutate(k = k_of(form, mode), AIC = n_days * log(rss / n_days) + 2 * k)
cv <- daily |> group_by(across(all_of(KEY)), year) |> summarise(test_fold = all(test_fold), n = n(), r = sqrt(mean((obs - out_pred)^2)), .groups = "drop") |>
  group_by(across(all_of(KEY))) |>
  summarise(n_folds = n(), n_test_folds = sum(test_fold), n_test_days = sum(n[test_fold]), CV_RMSE = mean(r[test_fold]), CV_RMSE_all_folds = mean(r), .groups = "drop")
# fold RMSEs recomputed here must equal R/19's
fr_chk <- daily |> filter(!form %in% P5_LAB) |> group_by(across(all_of(KEY)), year) |> summarise(r = sqrt(mean((obs - out_pred)^2)), .groups = "drop") |>
  inner_join(foldr, by = c(KEY, "year"))
stopifnot(nrow(fr_chk) == nrow(foldr), max(abs(fr_chk$r - fr_chk$rmse)) < 1e-12)
bs <- sy |> group_by(across(all_of(KEY))) |> group_modify(function(d, g) {
  idx <- idx_by_site[[g$site_id]]; d <- d[order(d$year), ]
  stopifnot(nrow(d) == ncol(idx) || nrow(d) == length(unique(sy$year[sy$site_id == g$site_id])))
  a <- boot_med(d$resid_share_pp, idx); b <- boot_med(d$va_share_pp, idx); cc <- boot_med(d$resid_reco_gC, idx)
  tibble(n_test_years = nrow(d), median_resid_share_pp = a[1], ci_lo_resid_share_pp = a[2], ci_hi_resid_share_pp = a[3],
         median_va_share_pp = b[1], ci_lo_va_share_pp = b[2], ci_hi_va_share_pp = b[3],
         median_resid_reco_gC = cc[1], ci_lo_resid_reco_gC = cc[2], ci_hi_resid_reco_gC = cc[3],
         median_resid_share_pp_insample = stats::median(d$resid_share_pp_insample),
         annual_r = stats::cor(d$pred_reco_gC, d$obs_reco_gC), annual_rmse_gC = sqrt(mean((d$pred_reco_gC - d$obs_reco_gC)^2)),
         annual_sd_ratio = stats::sd(d$pred_reco_gC) / stats::sd(d$obs_reco_gC),
         median_obs_share_pct = stats::median(d$obs_share_pct), median_obs_reco_gC = stats::median(d$obs_reco_gC))
}) |> ungroup()
pab <- params |> group_by(across(all_of(KEY))) |> summarise(params_at_bound_full_period = paste(unique(at_bound[at_bound != ""]), collapse = "; "), .groups = "drop")
fab <- foldr |> group_by(across(all_of(KEY))) |> summarise(folds_with_param_at_bound = sum(at_bound != ""), .groups = "drop")
metrics <- cv |> left_join(full, by = KEY) |> left_join(bs, by = KEY) |> left_join(pab, by = KEY) |> left_join(fab, by = KEY) |>
  mutate(model = FORM_LAB[form], primary_anchor_set = anchor_set == unname(PRIMARY_SET[site_id]) | anchor_set %in% c("none", "P5")) |>
  relocate(model, .after = form) |>
  arrange(match(site_id, P6_SITES), match(driver, c("P5", "hh", "daily")), match(anchor_set, c("P5", "A1", "A2", "A3", "none")), match(form, FORM_ORDER), match(mode, c("P5", "single", "P-NP")))

# P5 reproduction: P5 models on P6 days against P5 site_summary (equal where the days are equal)
rep_chk <- metrics |> filter(driver == "P5") |> transmute(site_id, form, n_days, median_resid_share_pp, ci_lo_resid_share_pp, ci_hi_resid_share_pp,
                                                           median_va_share_pp) |>
  left_join(p5sum |> transmute(site_id, form = unname(P5_LAB[c("Mean" = "Mean", "P-NP switch" = "PNP", "Threshold switch" = "Threshold")[model]]),
                               p5_median_resid_share_pp = median_resid_share_pp_heldout, p5_ci_lo = ci_lo_resid_share_pp_heldout,
                               p5_ci_hi = ci_hi_resid_share_pp_heldout, p5_median_va_share_pp = median_va_share_pp_heldout), by = c("site_id", "form")) |>
  left_join(transmute(checks18, site_id, p5_days_without_tower_swc), by = "site_id") |>
  mutate(max_abs_diff = pmax(abs(median_resid_share_pp - p5_median_resid_share_pp), abs(ci_lo_resid_share_pp - p5_ci_lo), abs(ci_hi_resid_share_pp - p5_ci_hi),
                             abs(median_va_share_pp - p5_median_va_share_pp), na.rm = TRUE),
         same_days_as_p5 = p5_days_without_tower_swc == 0,
         check = ifelse(same_days_as_p5, ifelse(max_abs_diff < 1e-9, "PASS (reproduces P5)", "FAIL"), "n/a (P6 days differ from P5; values recomputed on P6 days)"))
if (any(rep_chk$check == "FAIL")) stop("P5 reproduction check failed: ", paste(rep_chk$site_id[rep_chk$check == "FAIL"], collapse = ", "))

w <- function(df, f) { p <- file.path(P6_OUT_DIR, f); readr::write_csv(df, p, na = ""); p }
outs <- c(w(metrics, "metrics.csv"), w(mutate(sy, model = FORM_LAB[form], .after = form), "site_year_metrics.csv"), w(rep_chk, "p5_reproduction_check.csv"))

# ---- Figures ---------------------------------------------------------------------------------
short <- function(s) sub("^US-", "", s)
SITE_COL <- c("US-Wkg" = "#257de0", "US-Whs" = "#f47230", "US-SRG" = "#00b894", "US-SRM" = "#191919")
th <- theme_minimal(base_size = 10) + theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = "#e7e7e7", linewidth = 0.3),
  strip.text = element_text(face = "bold"), legend.position = "bottom", plot.title.position = "plot",
  panel.border = element_rect(colour = "#c2c2c2", fill = NA, linewidth = 0.3))
figs <- character(0)
save_fig <- function(p, name, w, h) { f <- file.path(FIG, name); ggsave(f, p, width = w, height = h, dpi = 150, bg = "white"); figs <<- c(figs, f) }

# fig_scalars: moisture scalar f(W) vs SWC under the primary anchor set; rug of fitted-day SWC; P5 Mean moisture term
grid_th <- seq(0, 0.35, by = 0.001)
sc <- bind_rows(lapply(P6_SITES, function(s) {
  A <- anchors[anchors$site_id == s & anchors$anchor_set == PRIMARY_SET[[s]], ]
  rng <- range(inputs[[s]]$days$swc_daily)
  g <- grid_th[grid_th <= max(0.35, A$sat)]
  bind_rows(lapply(names(P6_FORMS), function(fn) { f <- P6_FORMS[[fn]]
    if (is.null(f$fW) || (f$psi && !A$curve)) return(NULL)
    data.frame(site_id = s, form = fn, swc = g, fw = f$fW(g, A), in_range = g >= rng[1] & g <= rng[2]) }))
})) |> mutate(panel = factor(FORM_LAB[form], levels = c(unique(FORM_LAB[form]), "P5 Mean: moisture term")))
mean_term <- bind_rows(lapply(P6_SITES, function(s) {
  drv <- readr::read_csv(file.path(PROCESSED_DIR, paste0("drivers_", s, ".csv")), show_col_types = FALSE, col_select = c("date", "sm_index", "sm_index_ref"))
  a <- p5par$a[p5par$site_id == s & p5par$analysis_model == "Mean"]
  d <- inputs[[s]]$days; H <- drv$sm_index[match(d$date, drv$date)]
  v <- (pmax(H, 0.01) / drv$sm_index_ref[1])^a
  data.frame(site_id = s, swc = d$swc_daily, fw = v / stats::quantile(v, 0.99, names = FALSE))
})) |> mutate(panel = factor("P5 Mean: moisture term", levels = levels(sc$panel)))
rug <- bind_rows(lapply(P6_SITES, function(s) data.frame(site_id = s, swc = inputs[[s]]$days$swc_daily)))
rug <- rug[rug$swc <= 0.35, ]
p <- ggplot(sc, aes(swc, fw, colour = site_id)) +
  geom_point(data = mean_term, size = 0.15, alpha = 0.25) +
  geom_line(linewidth = 0.5) +
  geom_rug(data = tidyr::crossing(rug, panel = factor(levels(sc$panel), levels = levels(sc$panel))) |> slice_sample(prop = 0.08),
           aes(x = swc), inherit.aes = FALSE, sides = "b", length = grid::unit(0.03, "npc"), alpha = 0.3, colour = "#555555") +
  facet_wrap(~panel, ncol = 4, scales = "free_y") +
  scale_colour_manual("Site (anchor set)", values = SITE_COL, labels = sprintf("%s (%s)", short(P6_SITES), PRIMARY_SET[P6_SITES]), breaks = P6_SITES) +
  labs(x = "Volumetric SWC at 5 cm (m3 m-3)", y = "Moisture scalar f(W)",
       title = "Moisture scalars of the land-model forms against SWC (A1 at Wkg and Whs; A3 at SRG and SRM)",
       subtitle = "Rug: daily SWC on the fitted days (8% sample, all sites). Last panel: P5 Mean moisture term (max(H, 0.01)/H_ref)^a on the fitted days, scaled to its 99th percentile.") + th
save_fig(p, "fig_scalars.png", 13, 12)

prim <- metrics |> filter(driver %in% c("hh", "P5"), primary_anchor_set) |>
  mutate(form_lab = factor(FORM_LAB[form], levels = rev(FORM_LAB[FORM_ORDER])), site_id = factor(site_id, levels = P6_SITES),
         mode = factor(mode, levels = c("single", "P-NP", "P5")))
p5ref <- prim |> filter(driver == "P5")
p <- ggplot(filter(prim, driver == "hh"), aes(CV_RMSE, form_lab, shape = mode)) +
  geom_vline(data = p5ref, aes(xintercept = CV_RMSE, linetype = form), colour = "#7f7f7f", linewidth = 0.4) +
  geom_point(size = 2, colour = "#257de0", fill = "#257de0") + geom_point(data = p5ref, size = 2.2, colour = "#191919", shape = 18) +
  facet_wrap(~site_id, nrow = 1, scales = "free_x") +
  scale_shape_manual("Mode", values = c(single = 16, "P-NP" = 1, P5 = 18)) +
  scale_linetype_manual("P5 model", values = c("P5 Mean" = "solid", "P5 P-NP" = "dashed", "P5 Threshold" = "dotted")) +
  labs(x = "CV RMSE, mean over P5 test years (umol m-2 s-1)", y = NULL, title = "Held-out daily RMSE: land-model forms vs P5 Mean, P-NP and threshold",
       subtitle = "Half-hourly scalars; anchor set A1 at Wkg and Whs, A3 at SRG and SRM. Lines and diamonds: P5 models on the same days.") + th
save_fig(p, "fig_cv_rmse.png", 13, 7)

p <- ggplot(prim, aes(median_resid_share_pp, form_lab, colour = mode, shape = mode)) +
  geom_vline(xintercept = 0, colour = "#999999", linewidth = 0.3) +
  geom_errorbarh(aes(xmin = ci_lo_resid_share_pp, xmax = ci_hi_resid_share_pp), height = 0, position = position_dodge(width = 0.6)) +
  geom_point(size = 1.8, position = position_dodge(width = 0.6)) +
  facet_wrap(~site_id, nrow = 1, scales = "free_x") +
  scale_colour_manual("Mode", values = c(single = "#257de0", "P-NP" = "#f47230", P5 = "#191919")) +
  scale_shape_manual("Mode", values = c(single = 16, "P-NP" = 17, P5 = 18)) +
  labs(x = "Pulse-day share residual, held-out (predicted - observed, pp): median over test years, 95% bootstrap CI", y = NULL,
       title = "Pulse-day share residual by form and site",
       subtitle = "Half-hourly scalars; A1 at Wkg and Whs, A3 at SRG and SRM. P5 bootstrap (seed 20261217, 2000 draws).") + th
save_fig(p, "fig_pulse_share_resid.png", 13, 7)

p <- ggplot(prim, aes(annual_r, annual_sd_ratio, colour = mode, shape = mode)) +
  geom_hline(yintercept = 1, colour = "#999999", linewidth = 0.3) + geom_point(size = 2, alpha = 0.85) +
  geom_text(data = filter(prim, driver == "P5"), aes(label = sub("P5 ", "", form)), size = 2.6, vjust = -0.9, show.legend = FALSE) +
  facet_wrap(~site_id, nrow = 1) +
  scale_colour_manual("Mode", values = c(single = "#257de0", "P-NP" = "#f47230", P5 = "#191919")) +
  scale_shape_manual("Mode", values = c(single = 16, "P-NP" = 17, P5 = 18)) +
  labs(x = "r, predicted vs observed annual Reco (held-out, test years)", y = "SD ratio, predicted / observed annual Reco",
       title = "Interannual variability of annual Reco by form (one point per form and mode)",
       subtitle = "Annual Reco = sum over the fitted days of each test year. Half-hourly scalars; A1 at Wkg and Whs, A3 at SRG and SRM.") + th
save_fig(p, "fig_annual_iav.png", 13, 4.8)

anc_d <- metrics |> filter(driver == "hh", anchor_set %in% c("A1", "A2", "A3")) |>
  mutate(form_lab = factor(FORM_LAB[form], levels = rev(FORM_LAB[names(P6_FORMS)])), site_id = factor(site_id, levels = P6_SITES))
p <- ggplot(anc_d, aes(median_resid_share_pp, form_lab, colour = anchor_set)) +
  geom_vline(xintercept = 0, colour = "#999999", linewidth = 0.3) +
  geom_errorbarh(aes(xmin = ci_lo_resid_share_pp, xmax = ci_hi_resid_share_pp), height = 0, position = position_dodge(width = 0.7)) +
  geom_point(size = 1.6, position = position_dodge(width = 0.7)) +
  facet_grid(mode ~ site_id, scales = "free_x") +
  scale_colour_manual("Anchor set", values = c(A1 = "#257de0", A2 = "#00b894", A3 = "#f47230")) +
  labs(x = "Pulse-day share residual, held-out (pp): median, 95% bootstrap CI", y = NULL,
       title = "Anchor-set sensitivity of the pulse-day share residual (A1, A2 at Wkg and Whs only; SRG and SRM A3 only)") + th
save_fig(p, "fig_anchor_sensitivity.png", 13, 10)

# ---- README ----------------------------------------------------------------------------------
f3 <- function(x, d = 3) ifelse(is.na(x), "–", trimws(formatC(x, digits = d, format = "f")))
ci <- function(m, lo, hi, d = 1) ifelse(is.na(m), "–", sprintf("%s [%s, %s]", f3(m, d), f3(lo, d), f3(hi, d)))
md_table <- function(df) { h <- paste0("| ", paste(names(df), collapse = " | "), " |"); s <- paste0("|", paste(rep("---", ncol(df)), collapse = "|"), "|")
  c(h, s, apply(df, 1, function(r) paste0("| ", paste(r, collapse = " | "), " |"))) }
anc_tab <- anchors |> transmute(Site = site_id, Set = anchor_set, Source = paste(source_table, horizon, paste0("(", horizon_depth_cm, " cm)")),
  WP = f3(WP), FC = f3(FC), Saturation = f3(sat), `Psi_sat (MPa)` = ifelse(is.na(psi_sat_mpa), "–", formatC(psi_sat_mpa, digits = 2, format = "e")),
  `Fitted days` = n_fitted_days, `Days < WP (%)` = f3(100 * share_days_below_WP, 1), `Days > FC (%)` = f3(100 * share_days_above_FC, 1),
  `Days > sat. (%)` = f3(100 * share_days_above_sat, 1))
chk_tab <- checks18 |> transmute(Site = site_id, `P5 fitted days` = p5_fitted_days, `P6 fitted days` = p6_fitted_days,
  `P5 days without tower SWC` = ifelse(p5_days_without_tower_swc > 0, sprintf("%d (%s)", p5_days_without_tower_swc, p5_days_without_tower_swc_by_year), "0"),
  `Max diff. day-mean QC=0 SWC vs P2 daily` = formatC(max_abs_diff_daymean_qc0_swc_vs_p2_daily, digits = 1, format = "e"),
  `Negative QC=0 SWC set to 0 (HH)` = hh_qc0_swc_negative_set_to_0, `Min HH per day` = min_hh_per_day_swc_and_ts,
  `TS range (C)` = sprintf("%.1f to %.1f", min_TS_hh, max_TS_hh), `HH TS < 0` = hh_TS_below_0, `HH TS > 46` = hh_TS_above_46,
  `Mean abs. diff. day-mean TS vs P5 T (C)` = f3(mean_abs_diff_daymean_TS_hh_vs_p5_daily_T, 4))
form_tab <- forms |> transmute(Form = form, Model = model, Run = ifelse(run, "yes", "no"), `Fitted` = fitted_parameters, `Moisture variable` = moisture_variable,
  Temperature = temperature_variable, `Where run` = runs, Notes = ifelse(run, notes, reason_not_run))
res_tab <- function(s) metrics |> filter(site_id == s, driver %in% c("hh", "P5"), primary_anchor_set) |>
  transmute(Form = FORM_LAB[form], Mode = mode, Set = anchor_set, k, `CV RMSE` = f3(CV_RMSE, 4), AIC = f3(AIC, 0),
            `Pulse-share resid. (pp)` = ci(median_resid_share_pp, ci_lo_resid_share_pp, ci_hi_resid_share_pp),
            `VA vs P5 Mean (pp)` = ifelse(form == "P5 Mean", "–", ci(median_va_share_pp, ci_lo_va_share_pp, ci_hi_va_share_pp)),
            `Annual r` = f3(annual_r, 2), `Annual RMSE (g C m-2)` = f3(annual_rmse_gC, 1), `Annual SD ratio` = f3(annual_sd_ratio, 2),
            `Folds at bound` = ifelse(is.na(folds_with_param_at_bound), "–", as.character(folds_with_param_at_bound)),
            `At bound (full)` = ifelse(is.na(params_at_bound_full_period) | params_at_bound_full_period == "", "–", params_at_bound_full_period))
anc_res <- metrics |> filter(driver == "hh", anchor_set %in% c("A1", "A2", "A3"), site_id %in% c("US-Wkg", "US-Whs")) |>
  select(site_id, form, mode, anchor_set, CV_RMSE, median_resid_share_pp) |>
  pivot_wider(names_from = anchor_set, values_from = c(CV_RMSE, median_resid_share_pp)) |>
  transmute(Site = site_id, Form = FORM_LAB[form], Mode = mode,
            `CV RMSE A1` = f3(CV_RMSE_A1, 4), `A2` = f3(CV_RMSE_A2, 4), `A3` = f3(CV_RMSE_A3, 4),
            `Share resid. A1 (pp)` = f3(median_resid_share_pp_A1, 1), `A2 ` = f3(median_resid_share_pp_A2, 1), `A3 ` = f3(median_resid_share_pp_A3, 1))
dd <- metrics |> filter(site_id == "US-Wkg", driver %in% c("hh", "daily"), anchor_set %in% c("A1", "none")) |>
  select(form, mode, driver, CV_RMSE, median_resid_share_pp, annual_sd_ratio) |>
  pivot_wider(names_from = driver, values_from = c(CV_RMSE, median_resid_share_pp, annual_sd_ratio)) |>
  transmute(Form = FORM_LAB[form], Mode = mode, `CV RMSE half-hourly` = f3(CV_RMSE_hh, 4), `CV RMSE daily` = f3(CV_RMSE_daily, 4),
            `Share resid. HH (pp)` = f3(median_resid_share_pp_hh, 1), `Share resid. daily (pp)` = f3(median_resid_share_pp_daily, 1),
            `SD ratio HH` = f3(annual_sd_ratio_hh, 2), `SD ratio daily` = f3(annual_sd_ratio_daily, 2))
rep_tab <- rep_chk |> transmute(Site = site_id, Model = form, `P6 days` = n_days, `Share resid. (P6 days)` = ci(median_resid_share_pp, ci_lo_resid_share_pp, ci_hi_resid_share_pp),
  `Share resid. (P5 site_summary)` = ci(p5_median_resid_share_pp, p5_ci_lo, p5_ci_hi), Check = check)
prob_tab <- problems |> filter(problem != "parameter at a bound in held-out folds") |>
  transmute(Site = site_id, Set = anchor_set, Driver = driver, Form = form, Mode = mode, Problem = problem, Detail = detail)
fold_prob <- problems |> filter(problem == "parameter at a bound in held-out folds") |> nrow()
obs_tab <- metrics |> filter(driver == "P5", form == "P5 Mean") |>
  transmute(Site = site_id, `Test years` = n_test_years, `Test days` = n_test_days, `Median observed pulse share (%)` = f3(median_obs_share_pct, 1),
            `Median observed annual Reco (g C m-2, fitted days)` = f3(median_obs_reco_gC, 0))

readme <- c(
  "# P6: land-model respiration formulations vs Mean, P-NP and threshold", "",
  sprintf("Generated by `R/18_p6_scalars.R`, `R/19_p6_fits.R` and `R/20_p6_reports.R` (this file: %s UTC, commit `%s`).",
          format(run_time, "%Y-%m-%d %H:%M", tz = "UTC"), substr(git_commit()$commit, 1, 7)),
  "Prompts: `logs/prompts/2026-12-17_P6-lsm-forms.md` and `logs/prompts/2026-12-17_P6-continued.md` (ReESH not used).",
  "Equation source: `docs/respiration_equations_by_model.md` (sha256 `ce5f6c27…`). Results only.", "",
  "## Setup", "",
  "- **Sites and days:** US-Wkg 2008–2024, US-Whs 2007–2019, US-SRG 2008–2016, US-SRM 2004–2025 without 2017–2018; the P5 Part A fitted days that also have a measured tower SWC day (`SWC_F_MDS_1`, >= 24 QC = 0 half-hours). Folds: leave one year out over every year, refit on the others; metrics over the P5 test years (>= 90 P5 fitted days).",
  "- **Structure:** Reco = a x GPP + Rb x S(T, W), a in [0, 1], Rb >= 0 (box-constrained least squares, exact active-set solution). ISBA-A-gs: Reco = RE25 x S. DALEC: a, Rb and theta fitted (theta in [0, 0.2], the vendored b4 bounds). JSBACH CBALANCE: Q10 fitted (not documented; bounds 1 to exp(2)).",
  "- **Modes:** single (one fit) and P-NP (separate fits on pulse and non-pulse days, P_F pulse labels as P4/P5; prediction switches by day).",
  "- **Drivers:** half-hourly SWC_F_MDS_1 (QC = 0 only; US-Wkg Fsoil Rule 11 correction), TS_F_MDS_1 (soil) and TA_F (air); scalar per half-hour, averaged to daily over the half-hours with every driver of the form present. Daily-driver version: US-Wkg, A1 only.",
  "- **P5 models:** Mean, P-NP and threshold held-out and in-sample predictions from P5 (not refitted), evaluated on the same days. VA = |P5 Mean residual| - |form residual| (pulse-day share, pp).",
  "- **Bootstrap:** P5 settings (seed 20261217, 2000 draws, one index matrix per site over its test years).",
  "- **Part B (Rsoil at US-Wkg):** skipped. The frozen chamber series cannot be read through `R/fsoil_adapter.R`, which maps only the vendored Reco inputs. Logged.", "",
  "## Anchors (`anchors.csv`)", "", md_table(anc_tab), "",
  "A1 and A2 at US-Wkg (Kendall) and US-Whs (Lucky Hills): horizon or layer containing the 5 cm probe; FC and WP from the van Genuchten curve at 33 kPa and 1.5 MPa; saturation = theta_s. A3: p01, p95 and p99 of the QC = 0 half-hourly SWC over the analysis period (a departure from the home models). US-SRM and US-SRG: A3 only (ReESH not used). Sets with > 25% of fitted days below WP are in `logs/unknown_log.csv`; anchors were not changed.", "",
  "## Input checks (`scalar_inputs_check.csv`)", "", md_table(chk_tab), "",
  "## Forms (`forms.csv`)", "", md_table(form_tab), "",
  "## Observed values (P6 days, test years)", "", md_table(obs_tab), "",
  "## P5 reproduction (`p5_reproduction_check.csv`)", "",
  "P5 Mean, P-NP and threshold recomputed on the P6 days. Where the days equal P5's, the pulse-share medians and CIs must equal P5 `site_summary.csv`.", "",
  md_table(rep_tab), "")
for (s in P6_SITES) readme <- c(readme, sprintf("## Results: %s (anchor set %s; half-hourly scalars)", s, PRIMARY_SET[[s]]), "", md_table(res_tab(s)), "")
readme <- c(readme,
  "Columns: CV RMSE in umol m-2 s-1 (mean over test folds); AIC full period, in sample; pulse-share residual and VA: median over test years [95% bootstrap CI]; annual r, RMSE and SD ratio of held-out annual Reco across test years. 'Folds at bound': number of leave-one-year-out fits with a parameter at a bound.", "",
  "## Anchor-set sensitivity (US-Wkg, US-Whs)", "", md_table(anc_res), "",
  "## Daily-driver sensitivity (US-Wkg, A1)", "", md_table(dd), "",
  "## Parameters at a bound and fit problems (`params.csv`, `fit_problems.csv`)", "",
  if (nrow(prob_tab)) md_table(prob_tab) else "No full-period fit has a parameter at a bound.", "",
  sprintf("Held-out folds with a parameter at a bound: %d form-mode-set combinations (see `fit_problems.csv` and the 'Folds at bound' column). No shape was refitted.", fold_prob), "",
  "## Figures", "",
  "- `figures/fig_scalars.png`: each form's moisture scalar against SWC (A1 at Wkg and Whs, A3 at SRG and SRM), rug of fitted-day SWC, and the P5 Mean moisture term.",
  "- `figures/fig_cv_rmse.png`: CV RMSE by form and mode, with P5 Mean, P-NP and threshold.",
  "- `figures/fig_pulse_share_resid.png`: pulse-day share residual (median, 95% CI) by form, mode and site.",
  "- `figures/fig_annual_iav.png`: annual Reco SD ratio against r, by form.",
  "- `figures/fig_anchor_sensitivity.png`: pulse-share residual under A1, A2 and A3.", "",
  "## Unattended choices and ambiguities (also in `logs/unknown_log.csv` and SESSION_LOG)", "",
  "- ReESH US-SRM curve not used (P6-continued prompt): US-SRM A3 only; no CLM5, CLM4.5 or CLASSIC at US-SRM or US-SRG; no matric-potential forms under A3 (no retention curve).",
  "- Fitted days: P5 Part A days with a measured tower SWC day (US-Whs loses the 99 P5 days of 2016 that had only the LHMet probe). P5 models evaluated on the same days.",
  "- Half-hours: SWC QC = 0 only (Rule 15); T from the F_MDS series at the same half-hours (gap-filled T included). DALEC (air T only) uses every half-hour with TA_F.",
  "- Negative QC = 0 SWC half-hours set to 0 before the scalars (US-Wkg: 43).",
  "- One lumped Rh pool with the shallowest soil T and the 5 cm SWC wherever a model splits litter and soil pools or prints a different depth.",
  "- Corrected readings from the md file: ORCHIDEE and ISBA-CC min/max; GISS Ent Q10 exponent (the piecewise-linear default is used, so the Q10 option is not run); LPJmL4 polynomial as printed (endpoint 0.023).",
  "- LPJmL4 theta read as volumetric fraction; JSBACH w_rel = theta/saturation and Q10 fitted; LPJ-GUESS f(T) with T < 0 set to 0 and floored at 0 above about 46 C; DALEC with TA_F; CLASSIC with the soil C (H) moisture function and CLM4.5 Psi_sat; CLM4.5 Psi_max = eq. 15.7 Psi_sat.",
  "- ORCHIDEE: c_T capped at 1; H = (theta - WP)/(FC - WP) (SURFEX normalisation); 0.1 floor of eq. A18 not applied. ISBA-CC: no cap on T_d; switch at w = FC.",
  "- Saturation-relative variables (JULES s, IBIS and LPJ-GUESS WFPS, JSBACH w_rel) clipped at 1 on days above saturation (A3 only; see anchors).",
  "- Predictions are not clipped at 0 (a x GPP can be negative on days with negative GPP).",
  "- Constants absorbed into Rb (site constants): JULES F_v and (1 - beta_R); LPJ-GUESS texture factor; respired fractions and pool sizes of every model.",
  "- Listed, not run: CORPSE, ED2.2, VISIT, Yasso, DLEM, CoLM (reasons in the forms table).")
rp <- file.path(P6_OUT_DIR, "README.md"); writeLines(readme, rp)

si <- write_session_info(file.path(P6_OUT_DIR, "session_info_20.txt"))
inp_src <- list(p6_inputs = "data/processed/p6/p6_inputs_<SITE>.rds and p6_pred_<SITE>.csv (gitignored)",
  p6_tables = "out/P6_lsm/anchors.csv, forms.csv, scalar_inputs_check.csv, params.csv, fold_rmse.csv, fit_problems.csv",
  p5 = "data/processed/p5/p5_partA_daily_<SITE>.csv (gitignored); out/P5_oos/partA/params_full_period.csv, site_summary.csv",
  drivers = "data/processed/drivers_<SITE>.csv (sm_index for the P5 Mean moisture term; gitignored)")
nt <- "P6 metrics, figures and README. Summary tables only; daily predictions stay in data/processed/p6/."
for (p in c(outs, figs, rp, si)) write_meta(rel(p), SCRIPT, inp_src, nt, rel(si), run_time)
message("Script 20 complete: ", nrow(metrics), " metric rows, ", length(figs), " figures.")
