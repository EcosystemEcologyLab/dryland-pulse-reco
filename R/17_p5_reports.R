## R/17_p5_reports.R — P5 items 2, 3 and the relationships, tables, figures and README for one part.
##
## Usage (project root):  Rscript R/17_p5_reports.R <part>      part: partA | partB
## Inputs: data/processed/p5/p5_<part>_daily_<SITE>.csv (R/15; sites that passed the check),
##   out/P5_oos/<part>/fold_check.csv, params_full_period.csv, fit_problems.csv (R/15),
##   out/P5_oos/pulsiness_site_year.csv, pulsiness_site.csv, aridity_index.csv (R/16).
##
## Item 2, per site-year (test years only: >= 90 fitted days), on the fitted days of that year:
##   annual Reco = sum over the fitted days of the daily mean (umol m-2 s-1) x 86400 s x 1e-6 x 12.011
##   g C (R/units.R constants), observed and predicted over the same days (g C m-2 over fitted days);
##   pulse-day share = 100 x Reco on pulse days (max_pulse_duration > 0) / Reco on all fitted days;
##   residual = predicted - observed (g C m-2; percentage points);
##   value added = |Mean residual| - |model residual| (P-NP; threshold in Part A), both quantities;
##   held-out (leave-one-year-out) and in-sample (full-period fits), and gap = held-out - in-sample.
## Item 3: site-years resampled with replacement within each site, 2000 draws, seed P5_BOOT_SEED set
##   before each site's draws (one index matrix per site, used for every quantity); 95% percentile
##   CI (quantile type 7) of the site median. Held-out quantities only. No refitting.
## Relationships (held-out quantities):
##   across sites: site medians against AI (v3.1) and each site-level pulsiness metric. Part A
##     (n = 4): values only (site_summary.csv), no statistic. Part B: Spearman rho with n, all 13
##     sites and without US-LS1 and US-LS2.
##   within sites: site-year value added and Mean residual against each year-level metric:
##     per-site Spearman rho with n; pooled lm(y ~ x + site) (coefficient of x, SE, n). Subsets: all
##     test years; ERA5-flagged years excluded (share_era5_filled > 0.10); Part B also without
##     US-LS1 and US-LS2 for the pooled lm.
##
## Outputs (out/P5_oos/<part>/), each with .meta.json: site_year_metrics.csv, site_summary.csv,
##   relationships.csv, figures/fig_*.png, README.md, session_info_17.txt.

args <- commandArgs(trailingOnly = TRUE)
source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
source("R/units.R")
source("R/fsoil_adapter.R")
source("R/p4_engine.R")
source("R/p5_engine.R")
suppressPackageStartupMessages({ library(ggplot2); library(tidyr) })
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
PART <- if (length(args)) args[1] else stop("Give the part: partA | partB")
if (!PART %in% names(P5_PARTS)) stop("Unknown part ", PART)
run_time <- Sys.time()
SCRIPT <- "R/17_p5_reports.R"
OUT <- file.path(P5_OUT_DIR, PART); FIG <- file.path(OUT, "figures")
dir.create(FIG, recursive = TRUE, showWarnings = FALSE)
P5_BOOT_SEED <- 20261217L; P5_BOOT_N <- 2000L
G_PER_DAY <- SECONDS_PER_DAY * 1e-6 * G_PER_MOL_C       # g C m-2 per (umol m-2 s-1 x 1 day)

cfg <- P5_PARTS[[PART]]
models <- cfg$models; comps <- setdiff(models, "Mean")
fold_check <- utils::read.csv(file.path(OUT, "fold_check.csv"), stringsAsFactors = FALSE)
params <- utils::read.csv(file.path(OUT, "params_full_period.csv"), stringsAsFactors = FALSE)
problems <- utils::read.csv(file.path(OUT, "fit_problems.csv"), stringsAsFactors = FALSE)
puls_y <- utils::read.csv(file.path(P5_OUT_DIR, "pulsiness_site_year.csv"), stringsAsFactors = FALSE)
puls_s <- utils::read.csv(file.path(P5_OUT_DIR, "pulsiness_site.csv"), stringsAsFactors = FALSE)
ai_path <- file.path(P5_OUT_DIR, "aridity_index.csv")
ai <- if (file.exists(ai_path)) utils::read.csv(ai_path, stringsAsFactors = FALSE) |>
  select(site_id, version, aridity_index) |> pivot_wider(names_from = version, values_from = aridity_index, names_prefix = "aridity_index_") else NULL
METRICS_YEAR <- c("annual_P_F_mm", "skewness_daily", "gini_daily", "share_gt10mm", "share_gt20mm", "n_events_gt5mm",
                  "mean_dry_spell_days", "share_JAS", "share_days_pulse", "share_era5_filled")
METRICS_SITE <- c(if (!is.null(ai)) "aridity_index_v3.1", METRICS_YEAR)

# ---- Item 2: per site-year -------------------------------------------------------------------
files <- file.path(P5_PRED_DIR, sprintf("p5_%s_daily_%s.csv", PART, cfg$sites))
sites_ok <- cfg$sites[file.exists(files)]
sites_missing <- setdiff(cfg$sites, sites_ok)
daily <- bind_rows(lapply(sites_ok, function(s)
  readr::read_csv(file.path(P5_PRED_DIR, sprintf("p5_%s_daily_%s.csv", PART, s)), show_col_types = FALSE) |> mutate(site_id = s, .before = 1)))
tot <- function(x) sum(x) * G_PER_DAY
shr <- function(x, p) 100 * sum(x[p]) / sum(x)
sy <- bind_rows(lapply(models, function(m) {
  daily |> filter(test_fold) |> group_by(site_id, year) |>
    summarise(n_fitted_days = n(), n_pulse_days = sum(pulse),
              obs_reco_gC = tot(obs), pred_reco_gC_heldout = tot(.data[[paste0("out_", m)]]), pred_reco_gC_insample = tot(.data[[paste0("in_", m)]]),
              obs_pulse_share_pct = shr(obs, pulse), pred_pulse_share_pct_heldout = shr(.data[[paste0("out_", m)]], pulse),
              pred_pulse_share_pct_insample = shr(.data[[paste0("in_", m)]], pulse), .groups = "drop") |>
    mutate(model = P5_MODEL_LABEL[[m]], model_key = m)
})) |>
  mutate(resid_reco_gC_heldout = pred_reco_gC_heldout - obs_reco_gC, resid_reco_gC_insample = pred_reco_gC_insample - obs_reco_gC,
         gap_resid_reco_gC = resid_reco_gC_heldout - resid_reco_gC_insample,
         resid_share_pp_heldout = pred_pulse_share_pct_heldout - obs_pulse_share_pct,
         resid_share_pp_insample = pred_pulse_share_pct_insample - obs_pulse_share_pct,
         gap_resid_share_pp = resid_share_pp_heldout - resid_share_pp_insample)
mean_res <- sy |> filter(model_key == "Mean") |>
  transmute(site_id, year, m_ro = resid_reco_gC_heldout, m_ri = resid_reco_gC_insample, m_so = resid_share_pp_heldout, m_si = resid_share_pp_insample)
sy <- sy |> left_join(mean_res, by = c("site_id", "year")) |>
  mutate(va_reco_gC_heldout = ifelse(model_key == "Mean", NA, abs(m_ro) - abs(resid_reco_gC_heldout)),
         va_reco_gC_insample = ifelse(model_key == "Mean", NA, abs(m_ri) - abs(resid_reco_gC_insample)),
         gap_va_reco_gC = va_reco_gC_heldout - va_reco_gC_insample,
         va_share_pp_heldout = ifelse(model_key == "Mean", NA, abs(m_so) - abs(resid_share_pp_heldout)),
         va_share_pp_insample = ifelse(model_key == "Mean", NA, abs(m_si) - abs(resid_share_pp_insample)),
         gap_va_share_pp = va_share_pp_heldout - va_share_pp_insample) |>
  select(-m_ro, -m_ri, -m_so, -m_si) |>
  left_join(select(puls_y, site_id, year, all_of(METRICS_YEAR), era5_flag), by = c("site_id", "year")) |>
  mutate(site_group = vapply(site_id, function(s) P4_SITES[[s]]$group, ""), part = PART, .after = site_id) |>
  arrange(match(site_id, cfg$sites), year, match(model_key, models))
if (!is.null(ai)) sy <- left_join(sy, ai, by = "site_id")
stopifnot(!anyNA(sy$era5_flag))

# ---- Item 3: bootstrap -----------------------------------------------------------------------
boot_q <- c("resid_reco_gC_heldout", "resid_share_pp_heldout", "va_reco_gC_heldout", "va_share_pp_heldout")
summ <- bind_rows(lapply(sites_ok, function(s) {
  ys <- sort(unique(sy$year[sy$site_id == s])); k <- length(ys)
  set.seed(P5_BOOT_SEED)
  idx <- matrix(sample.int(k, k * P5_BOOT_N, replace = TRUE), nrow = P5_BOOT_N)
  bind_rows(lapply(models, function(m) {
    d <- sy[sy$site_id == s & sy$model_key == m, ]; d <- d[match(ys, d$year), ]
    r <- data.frame(site_id = s, model = P5_MODEL_LABEL[[m]], model_key = m, n_test_years = k)
    for (q in boot_q) {
      v <- d[[q]]
      if (all(is.na(v))) next
      bm <- apply(idx, 1, function(i) stats::median(v[i]))
      r[[paste0("median_", q)]] <- stats::median(v)
      r[[paste0("ci_lo_", q)]] <- unname(stats::quantile(bm, 0.025)); r[[paste0("ci_hi_", q)]] <- unname(stats::quantile(bm, 0.975))
    }
    for (q in c("resid_reco_gC_insample", "resid_share_pp_insample", "gap_resid_reco_gC", "gap_resid_share_pp",
                "va_reco_gC_insample", "va_share_pp_insample", "gap_va_reco_gC", "gap_va_share_pp"))
      if (!all(is.na(d[[q]]))) r[[paste0("median_", q)]] <- stats::median(d[[q]])
    r$median_obs_reco_gC <- stats::median(d$obs_reco_gC); r$median_obs_pulse_share_pct <- stats::median(d$obs_pulse_share_pct)
    r
  }))
})) |> mutate(bootstrap_draws = P5_BOOT_N, bootstrap_seed = P5_BOOT_SEED)
site_summary <- summ |>
  left_join(rename_with(select(puls_s, site_id, site_group, n_years, n_years_era5_flag, all_of(METRICS_YEAR)),
                        ~ ifelse(.x %in% c("site_id", "site_group"), .x, paste0("site_", .x))), by = "site_id") |>
  relocate(site_group, .after = site_id)
if (!is.null(ai)) site_summary <- left_join(site_summary, ai, by = "site_id")

# ---- Relationships ---------------------------------------------------------------------------
sp <- function(x, y) { k <- is.finite(x) & is.finite(y); n <- sum(k)
  rho <- if (n >= 3 && stats::sd(x[k]) > 0 && stats::sd(y[k]) > 0) stats::cor(x[k], y[k], method = "spearman") else NA_real_
  c(rho = rho, n = n) }
pooled <- function(d, y, x) {
  d <- d[is.finite(d[[y]]) & is.finite(d[[x]]), ]; ns <- length(unique(d$site_id))
  if (nrow(d) < 3) return(c(coef = NA, se = NA, n = nrow(d), n_sites = ns))
  f <- if (ns > 1) stats::reformulate(c(x, "factor(site_id)"), y) else stats::reformulate(x, y)
  co <- summary(stats::lm(f, data = d))$coefficients
  if (!x %in% rownames(co)) return(c(coef = NA, se = NA, n = nrow(d), n_sites = ns))
  c(coef = co[x, 1], se = co[x, 2], n = nrow(d), n_sites = ns)
}
resp_year <- bind_rows(
  lapply(comps, function(m) data.frame(model_key = m, response = c("va_reco_gC_heldout", "va_share_pp_heldout"))),
  list(data.frame(model_key = "Mean", response = c("resid_reco_gC_heldout", "resid_share_pp_heldout"))))
subsets <- list("all test years" = function(d) d, "ERA5-flagged years excluded" = function(d) d[!d$era5_flag, ])
if (PART == "partB") subsets[["without US-LS1, US-LS2"]] <- function(d) d[!d$site_id %in% c("US-LS1", "US-LS2"), ]
rel_within <- bind_rows(lapply(seq_len(nrow(resp_year)), function(i) {
  m <- resp_year$model_key[i]; yv <- resp_year$response[i]; d0 <- sy[sy$model_key == m, ]
  bind_rows(lapply(names(subsets), function(sn) {
    d <- subsets[[sn]](d0)
    bind_rows(lapply(METRICS_YEAR, function(xv) {
      per <- bind_rows(lapply(sites_ok, function(s) { z <- d[d$site_id == s, ]; r <- sp(z[[xv]], z[[yv]])
        data.frame(scope = "within sites", method = "Spearman, per site", subset = sn, site_id = s, model = P5_MODEL_LABEL[[m]],
                   response = yv, predictor = xv, rho = r[["rho"]], coef = NA, se = NA, n = r[["n"]], n_sites = 1) }))
      if (sn == "without US-LS1, US-LS2") per <- NULL          # per-site values do not change
      pl <- pooled(d, yv, xv)
      bind_rows(per, data.frame(scope = "within sites", method = "pooled lm, site fixed effect", subset = sn, site_id = "pooled",
                                model = P5_MODEL_LABEL[[m]], response = yv, predictor = xv, rho = NA, coef = pl[["coef"]], se = pl[["se"]],
                                n = pl[["n"]], n_sites = pl[["n_sites"]]))
    }))
  }))
}))
resp_site <- bind_rows(
  lapply(models, function(m) data.frame(model_key = m, response = c("median_resid_reco_gC_heldout", "median_resid_share_pp_heldout"))),
  lapply(comps, function(m) data.frame(model_key = m, response = c("median_va_reco_gC_heldout", "median_va_share_pp_heldout"))))
rel_across <- NULL
if (PART == "partB") {
  ss <- site_summary |> left_join(select(puls_s, site_id, all_of(METRICS_YEAR)), by = "site_id")
  rel_across <- bind_rows(lapply(seq_len(nrow(resp_site)), function(i) {
    m <- resp_site$model_key[i]; yv <- resp_site$response[i]
    bind_rows(lapply(list("all sites" = character(0), "without US-LS1, US-LS2" = c("US-LS1", "US-LS2")), function(ex) {
      d <- ss[ss$model_key == m & !ss$site_id %in% ex, ]
      bind_rows(lapply(METRICS_SITE, function(xv) { r <- sp(d[[xv]], d[[yv]])
        data.frame(scope = "across sites", method = "Spearman, site medians", subset = if (length(ex)) "without US-LS1, US-LS2" else "all sites",
                   site_id = "all", model = P5_MODEL_LABEL[[m]], response = yv, predictor = xv, rho = r[["rho"]], coef = NA, se = NA,
                   n = r[["n"]], n_sites = r[["n"]]) }))
    }))
  }))
}
relationships <- bind_rows(rel_across, rel_within)

# ---- Write tables ----------------------------------------------------------------------------
w <- function(df, f) { p <- file.path(OUT, f); readr::write_csv(df, p, na = ""); p }
outs <- c(w(select(sy, -model_key), "site_year_metrics.csv"), w(select(site_summary, -model_key), "site_summary.csv"),
          w(relationships, "relationships.csv"))

# ---- Figures ---------------------------------------------------------------------------------
short <- function(s) sub("^US-", "", s)
SITE_COL <- c("US-Wkg" = "#257de0", "US-Whs" = "#f47230", "US-SRG" = "#00b894", "US-SRM" = "#191919",
              "US-CMW" = "#f2a600", "US-Mpj" = "#ee7fac", "US-Seg" = "#008a17", "US-Ses" = "#6a4ce2", "US-Vcm" = "#ec4647",
              "US-Vcp" = "#8c564b", "US-Wjs" = "#7f7f7f", "US-LS1" = "#17becf", "US-LS2" = "#b5b500")
if (PART == "partA") { SHAPE_BY <- "site_id"; SHAPES <- c("US-Wkg" = 21, "US-Whs" = 24, "US-SRG" = 22, "US-SRM" = 23) } else {
  SHAPE_BY <- "site_group"; SHAPES <- c(core = 21, secondary = 22, sensitivity = 24) }
sites_lev <- sites_ok
th <- theme_minimal(base_size = 11) + theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = "#e7e7e7", linewidth = 0.3),
  strip.text = element_text(face = "bold"), legend.position = "bottom", plot.title.position = "plot",
  panel.border = element_rect(colour = "#c2c2c2", fill = NA, linewidth = 0.3))
pts <- function(open = NULL) {
  if (is.null(open)) geom_point(aes(colour = site_id, fill = site_id, shape = .data[[SHAPE_BY]]), size = 2.4, stroke = 0.6, alpha = 0.9) else
    geom_point(aes(colour = site_id, fill = ifelse(era5_flag, "ERA5-flagged (open)", site_id), shape = .data[[SHAPE_BY]]), size = 2.4, stroke = 0.7)
}
scales_site <- function(...) {
  base <- list(scale_colour_manual("Site", values = SITE_COL[sites_lev], breaks = sites_lev, labels = short(sites_lev)),
               scale_fill_manual(values = c(SITE_COL[sites_lev], "ERA5-flagged (open)" = "#ffffff"), guide = "none"))
  if (PART == "partA") c(base, list(scale_shape_manual("Site", values = SHAPES[sites_lev], breaks = sites_lev, labels = short(sites_lev)),
                                    guides(colour = guide_legend(override.aes = list(fill = unname(SITE_COL[sites_lev]))))))
  else c(base, list(scale_shape_manual("Group", values = SHAPES),
                    guides(colour = guide_legend(nrow = 2, override.aes = list(shape = 21, fill = unname(SITE_COL[sites_lev]))))))
}
save_fig <- function(p, f, wd, ht) { path <- file.path(FIG, f); ggsave(path, p, width = wd, height = ht, dpi = 150, bg = "white"); path }
figs <- character(0)
pd <- sy |> mutate(model = factor(model, levels = unname(P5_MODEL_LABEL[models])), site_id = factor(site_id, levels = sites_lev))
sub_note <- if (PART == "partA") "Part A: core sites, moisture form (P4 primary)" else "Part B: precip-only form (T = TA_F, a = 0), 13 sites.\nShape = site group (triangle = sensitivity, Rule 14)"

p <- ggplot(pd, aes(obs_reco_gC, pred_reco_gC_heldout)) + geom_abline(slope = 1, intercept = 0, colour = "#8a8a8a", linewidth = 0.4) +
  pts() + facet_wrap(~model, nrow = 1) + coord_equal() + scales_site() + th +
  labs(x = expression("Observed Reco (g C m"^-2*", fitted days of the year)"), y = expression("Held-out predicted Reco (g C m"^-2*")"),
       title = "Annual Reco over fitted days, held-out test years", subtitle = paste0(sub_note, ". Line: 1:1."))
figs <- c(figs, save_fig(p, "fig_annual_1to1.png", max(3.6 * length(models) + 0.6, 10), 5.4))
p <- ggplot(pd, aes(obs_pulse_share_pct, pred_pulse_share_pct_heldout)) + geom_abline(slope = 1, intercept = 0, colour = "#8a8a8a", linewidth = 0.4) +
  pts() + facet_wrap(~model, nrow = 1) + coord_equal() + scales_site() + th +
  labs(x = "Observed pulse-day share of Reco (%)", y = "Held-out predicted pulse-day share (%)",
       title = "Pulse-day share of annual Reco, held-out test years", subtitle = paste0(sub_note, ". Line: 1:1."))
figs <- c(figs, save_fig(p, "fig_share_1to1.png", max(3.6 * length(models) + 0.6, 10), 5.4))

va_long <- pd |> filter(model_key != "Mean") |>
  select(site_id, site_group, year, model, era5_flag, `Annual Reco (g C m-2)` = va_reco_gC_heldout, `Pulse-day share (pp)` = va_share_pp_heldout) |>
  pivot_longer(c(`Annual Reco (g C m-2)`, `Pulse-day share (pp)`), names_to = "quantity", values_to = "va") |>
  mutate(comparison = paste0("|Mean res.| - |", model, " res.|"))
p <- ggplot(va_long, aes(site_id, va)) + geom_hline(yintercept = 0, colour = "#8a8a8a", linewidth = 0.4) +
  geom_boxplot(outlier.shape = NA, width = 0.6, colour = "#5a5a5a", fill = NA, linewidth = 0.35) +
  geom_point(aes(colour = site_id, fill = site_id, shape = .data[[SHAPE_BY]]), size = 2, alpha = 0.85, position = position_jitter(width = 0.12, height = 0, seed = 1)) +
  facet_grid(quantity ~ comparison, scales = "free_y", switch = "y") + scales_site() + scale_x_discrete(labels = short) + th +
  theme(strip.placement = "outside", axis.text.x = element_text(angle = if (PART == "partB") 45 else 0, hjust = if (PART == "partB") 1 else 0.5)) +
  labs(x = NULL, y = "Value added, held-out (> 0: smaller absolute residual than the Mean model)",
       title = "Value added per site-year, held-out test years", subtitle = paste0(sub_note, ". Box: median and quartiles; points: site-years."))
figs <- c(figs, save_fig(p, "fig_value_added_box.png", if (PART == "partA") 9 else 8, 7.5))

io <- pd |> select(site_id, site_group, year, model, era5_flag, reco_in = resid_reco_gC_insample, reco_out = resid_reco_gC_heldout,
                   share_in = resid_share_pp_insample, share_out = resid_share_pp_heldout) |>
  pivot_longer(c(reco_in, reco_out, share_in, share_out), names_to = c("q", ".value"), names_sep = "_") |>
  mutate(quantity = ifelse(q == "reco", "Annual Reco residual (g C m-2)", "Pulse-day share residual (pp)"))
p <- ggplot(io, aes(`in`, out)) + geom_abline(slope = 1, intercept = 0, colour = "#8a8a8a", linewidth = 0.4) +
  geom_hline(yintercept = 0, colour = "#e0e0e0") + geom_vline(xintercept = 0, colour = "#e0e0e0") +
  pts() + facet_wrap(quantity ~ model, scales = "free", nrow = 2) + scales_site() + th +
  labs(x = "In-sample residual (full-period fit), predicted - observed", y = "Held-out residual, predicted - observed",
       title = "In-sample vs held-out residual per site-year and model", subtitle = paste0(sub_note, ". Line: 1:1."))
figs <- c(figs, save_fig(p, "fig_in_vs_out.png", max(3.4 * length(models) + 0.6, 10), 8))

METRIC_LAB <- c(aridity_index_v3.1 = "Aridity index (v3.1)", annual_P_F_mm = "Annual P_F (mm)", skewness_daily = "Skewness, daily rain",
                gini_daily = "Gini, daily rain", share_gt10mm = "Share in days > 10 mm", share_gt20mm = "Share in days > 20 mm",
                n_events_gt5mm = "Events > 5 mm (n)", mean_dry_spell_days = "Mean dry spell (d)", share_JAS = "Jul-Sep share",
                share_days_pulse = "Share of days in pulses", share_era5_filled = "ERA5-filled share")
VA_LAB <- function(q, m) paste0(ifelse(q == "reco", "VA annual Reco (g C m-2)", "VA pulse share (pp)"), "\n", m)
sv <- site_summary |> filter(model_key != "Mean") |>
  left_join(select(puls_s, site_id, all_of(METRICS_YEAR)), by = "site_id") |>
  select(site_id, site_group, model, median_va_reco_gC_heldout, median_va_share_pp_heldout, all_of(METRICS_SITE)) |>
  pivot_longer(all_of(METRICS_SITE), names_to = "metric", values_to = "x") |>
  pivot_longer(c(median_va_reco_gC_heldout, median_va_share_pp_heldout), names_to = "q", values_to = "y") |>
  mutate(q = ifelse(grepl("reco", q), "reco", "share"), row = VA_LAB(q, model), metric = factor(METRIC_LAB[metric], levels = METRIC_LAB[METRICS_SITE]),
         site_id = factor(site_id, levels = sites_lev))
p <- ggplot(sv, aes(x, y)) + geom_hline(yintercept = 0, colour = "#8a8a8a", linewidth = 0.4) + pts() +
  facet_grid(row ~ metric, scales = "free", switch = "both") + scales_site() + th +
  theme(strip.placement = "outside", strip.text.y.left = element_text(angle = 0), axis.text = element_text(size = 7)) +
  labs(x = NULL, y = NULL, title = "Site median value added (held-out) against aridity and site-level pulsiness",
       subtitle = paste0(sub_note, ". Site means of the year-level metrics over complete years of the period. No fitted line."))
p <- p + scale_x_continuous(expand = expansion(mult = 0.15)) + scale_y_continuous(expand = expansion(mult = 0.2)) + coord_cartesian(clip = "off")
if (PART == "partA") p <- p + geom_text(aes(label = short(as.character(site_id))), size = 2.6, vjust = -1.1, colour = "#3a3a3a")
figs <- c(figs, save_fig(p, "fig_site_vs_pulsiness.png", 1.75 * length(METRICS_SITE) + 2, 1.9 * 2 * length(comps) + 1.6))

yv <- pd |> filter(model_key != "Mean") |>
  select(site_id, site_group, year, model, era5_flag, va_reco_gC_heldout, va_share_pp_heldout, all_of(METRICS_YEAR)) |>
  pivot_longer(all_of(METRICS_YEAR), names_to = "metric", values_to = "x") |>
  pivot_longer(c(va_reco_gC_heldout, va_share_pp_heldout), names_to = "q", values_to = "y") |>
  mutate(q = ifelse(grepl("reco", q), "reco", "share"), row = VA_LAB(q, model), metric = factor(METRIC_LAB[metric], levels = METRIC_LAB[METRICS_YEAR]))
p <- ggplot(yv, aes(x, y)) + geom_hline(yintercept = 0, colour = "#8a8a8a", linewidth = 0.4) + pts(open = TRUE) +
  facet_grid(row ~ metric, scales = "free", switch = "both") + scales_site(open = TRUE) + th +
  theme(strip.placement = "outside", strip.text.y.left = element_text(angle = 0), axis.text = element_text(size = 7)) +
  labs(x = NULL, y = NULL, title = "Site-year value added (held-out) against year-level pulsiness",
       subtitle = paste0(sub_note, ". Open symbols: ERA5-flagged years (> 10% of annual P_F ERA5-filled)."))
figs <- c(figs, save_fig(p, "fig_year_vs_pulsiness.png", 1.75 * length(METRICS_YEAR) + 2, 1.9 * 2 * length(comps) + 1.6))

# ---- README ----------------------------------------------------------------------------------
f3 <- function(x, d = 3) ifelse(is.na(x), "–", trimws(formatC(x, digits = d, format = "f")))
fg <- function(x) ifelse(is.na(x), "–", formatC(x, digits = 2, format = "e"))
ci <- function(m, lo, hi, d = 1) ifelse(is.na(m), "–", sprintf("%s [%s, %s]", f3(m, d), f3(lo, d), f3(hi, d)))
md_table <- function(df) { h <- paste0("| ", paste(names(df), collapse = " | "), " |"); s <- paste0("|", paste(rep("---", ncol(df)), collapse = "|"), "|")
  c(h, s, apply(df, 1, function(r) paste0("| ", paste(r, collapse = " | "), " |"))) }

fc <- fold_check |> group_by(site_id) |>
  summarise(models = paste(unique(model), collapse = ", "), folds = length(unique(year[level == "fold"])),
            test_folds = length(unique(year[level == "fold" & test_fold %in% TRUE])),
            max_vs_rerun = max(abs(diff_vs_vendored_rerun[level == "fold"])),
            max_vs_p4 = if (all(is.na(diff_vs_p4))) NA_real_ else max(abs(diff_vs_p4), na.rm = TRUE),
            p4 = if (all(is.na(p4_rmse))) "none (no P4 precip-only run)" else
              paste0(sum(!is.na(p4_rmse[level == "fold"])), " fold RMSEs, ", sum(!is.na(p4_rmse[level != "fold"])), " site values"),
            cutoffs = if (all(is.na(cutoff_diff_vs_p4))) "–" else if (all(cutoff_diff_vs_p4 == 0, na.rm = TRUE)) "all equal" else "differ",
            pass = if (all(pass)) "PASS" else "FAIL", .groups = "drop") |>
  arrange(match(site_id, cfg$sites))
check_tab <- fc |> transmute(Site = site_id, Models = models, Folds = folds, `Test folds` = test_folds,
  `Max abs. diff. vs vendored rerun` = fg(max_vs_rerun), `Compared with P4` = p4, `Max abs. diff. vs P4` = fg(max_vs_p4),
  `Fold cutoffs vs P4` = cutoffs, Check = pass)

res_tab <- site_summary |> arrange(match(site_id, cfg$sites), match(model_key, models)) |>
  transmute(Site = site_id, Model = model, `Test years` = n_test_years,
            `Annual Reco residual, held-out (g C m-2)` = ci(median_resid_reco_gC_heldout, ci_lo_resid_reco_gC_heldout, ci_hi_resid_reco_gC_heldout),
            `in-sample` = f3(median_resid_reco_gC_insample, 1),
            `Pulse-share residual, held-out (pp)` = ci(median_resid_share_pp_heldout, ci_lo_resid_share_pp_heldout, ci_hi_resid_share_pp_heldout),
            `in-sample ` = f3(median_resid_share_pp_insample, 1))
va_tab <- site_summary |> filter(model_key != "Mean") |> arrange(match(site_id, cfg$sites), match(model_key, models)) |>
  transmute(Site = site_id, Comparison = paste("Mean vs", model),
            `VA annual Reco, held-out (g C m-2)` = ci(median_va_reco_gC_heldout, ci_lo_va_reco_gC_heldout, ci_hi_va_reco_gC_heldout),
            `in-sample` = f3(median_va_reco_gC_insample, 1),
            `VA pulse share, held-out (pp)` = ci(median_va_share_pp_heldout, ci_lo_va_share_pp_heldout, ci_hi_va_share_pp_heldout),
            `in-sample ` = f3(median_va_share_pp_insample, 1))
obs_tab <- site_summary |> filter(model_key == "Mean") |> arrange(match(site_id, cfg$sites)) |>
  transmute(Site = site_id, Group = site_group, `Test years` = n_test_years, `Median observed annual Reco (g C m-2, fitted days)` = f3(median_obs_reco_gC, 0),
            `Median observed pulse share (%)` = f3(median_obs_pulse_share_pct, 1))
pz <- puls_s |> filter(site_id %in% cfg$sites) |> arrange(match(site_id, cfg$sites))
if (!is.null(ai)) pz <- left_join(pz, ai, by = "site_id")
puls_tab <- pz |> transmute(Site = site_id, Years = sprintf("%d-%d (%d)", first_year, last_year, n_years),
  `AI v3.1` = if (!is.null(ai)) f3(aridity_index_v3.1, 3) else "–", `AI v3.0` = if (!is.null(ai)) f3(aridity_index_v3.0, 3) else "–",
  `P_F (mm)` = f3(annual_P_F_mm, 0), Skew = f3(skewness_daily, 2), Gini = f3(gini_daily, 3), `>10 mm` = f3(share_gt10mm, 3), `>20 mm` = f3(share_gt20mm, 3),
  `Events >5 mm` = f3(n_events_gt5mm, 1), `Dry spell (d)` = f3(mean_dry_spell_days, 1), `Jul-Sep` = f3(share_JAS, 3),
  `Days in pulses` = f3(share_days_pulse, 3), `ERA5 share` = f3(share_era5_filled, 3), `ERA5-flagged years` = n_years_era5_flag)
era_years <- sy |> filter(model_key == "Mean", era5_flag) |> group_by(site_id) |> summarise(y = paste(year, collapse = ", "), .groups = "drop")

RESP_LAB <- c(va_reco_gC_heldout = "VA annual Reco", va_share_pp_heldout = "VA pulse share", resid_reco_gC_heldout = "Mean residual, annual Reco",
              resid_share_pp_heldout = "Mean residual, pulse share", median_resid_reco_gC_heldout = "median residual, annual Reco",
              median_resid_share_pp_heldout = "median residual, pulse share", median_va_reco_gC_heldout = "median VA annual Reco",
              median_va_share_pp_heldout = "median VA pulse share")
lm_tab <- function(sn) {
  z <- rel_within |> filter(method == "pooled lm, site fixed effect", subset == sn) |>
    mutate(col = ifelse(model == "Mean", RESP_LAB[response], paste0(RESP_LAB[response], " (", model, ")")),
           val = ifelse(is.na(coef), "–", sprintf("%s (%s), n %d", trimws(formatC(coef, digits = 3, format = "g")), trimws(formatC(se, digits = 2, format = "g")), as.integer(n))))
  z |> select(predictor, col, val) |> pivot_wider(names_from = col, values_from = val) |> mutate(predictor = METRIC_LAB[predictor]) |> rename(Predictor = predictor)
}
sp_site_tab <- function(sn) {
  z <- rel_within |> filter(method == "Spearman, per site", subset == sn, response %in% c("va_share_pp_heldout")) |>
    mutate(val = ifelse(is.na(rho), sprintf("– (%d)", as.integer(n)), sprintf("%.2f (%d)", rho, as.integer(n))),
           col = paste0(short(site_id), if (length(comps) > 1) paste0(", ", sub(" switch", "", model)) else ""))
  z |> select(predictor, col, val) |> pivot_wider(names_from = col, values_from = val) |> mutate(predictor = METRIC_LAB[predictor]) |> rename(Predictor = predictor)
}
across_tab <- function(sn) {
  if (is.null(rel_across)) return(NULL)
  z <- rel_across |> filter(subset == sn) |>
    mutate(col = paste0(RESP_LAB[response], " (", model, ")"), val = ifelse(is.na(rho), "–", sprintf("%.2f (%d)", rho, as.integer(n))))
  z |> select(predictor, col, val) |> pivot_wider(names_from = col, values_from = val) |> mutate(predictor = METRIC_LAB[predictor]) |> rename(Predictor = predictor)
}
bound <- params |> filter(!is.na(at_bound), at_bound != "")
fig_md <- function(f, cap) c(paste0("**", cap, "** (`figures/", basename(f), "`)"), "", paste0("![", cap, "](figures/", basename(f), ")"), "")

choices <- c(
  "- **Held-out loop.** The vendored CV loops return fold RMSEs only, so `R/p5_engine.R` reruns the same loops (07b section 5; 07 nested CV) with the functions and data of the vendored run's own environment (`fit_reco`, `select_cutoff`, `reco_predict`, `rmse`, `coef`) and keeps the predictions. Mean-model held-out predictions come from the 07b loop, as P4's Mean CV RMSE does.",
  "- **Check against P4.** P4 wrote per-fold test RMSEs to `out/` for the threshold model only (`cutoffs.csv`, with the fold cutoffs). For Mean and P-NP, P4 wrote the CV mean over test folds, the CV mean over all folds and the full-period RMSE (`metrics.csv`). Each fold is therefore checked against the vendored fold RMSE of the P5 rerun (same code, same input), and against P4 wherever P4 has the value. Tolerance 1e-6 for RMSEs; fold cutoffs must be equal.",
  "- **Test years.** Years with >= 90 fitted days (the P4 rule). Years with fewer fitted days stay in training, as in P4, and have no held-out metrics.",
  "- **Annual Reco** is the sum over the fitted days of the year only (no gap filling), so it is a partial-year total wherever a year has fewer fitted days than days; observed and predicted use the same days.",
  "- **Pulse-day share** uses the P4 pulse labels (vendored R/02 on the whole P_F record).",
  "- **Value added** is held-out unless labelled in-sample; gap = held-out - in-sample (residuals and value added).",
  paste0("- **Bootstrap.** Seed ", P5_BOOT_SEED, ", set before each site's draws; one ", P5_BOOT_N, " x n-years index matrix per site, used for every quantity of that site; 95% percentile interval (quantile type 7). CIs for held-out quantities only; in-sample medians are given without CI."),
  "- **Pulsiness, site level** = the mean of the year-level metrics over the complete calendar years of the site's period (all years of the period, not only test years). The year-level metrics are joined to test years by calendar year.",
  "- **Events > 5 mm** = days with `rain_event = 1` in the vendored R/02 output (`P_F > 5` mm; each such day opens a pulse window). **Dry spell** = a run of non-event days between two event days within the calendar year; the year's mean over such runs (NA with fewer than two event days).",
  "- **Skewness** is the moment form `mean((x-m)^3) / mean((x-m)^2)^1.5`; **Gini** is `sum((2i - n - 1) x_(i)) / (n sum(x))` on the sorted daily values, all days.",
  "- **ERA5 share** = P_F summed over half-hours with `P_F_QC = 2`, over annual P_F (P2 `qa_daily`); `P_F_QC = 1` never occurs (checked).",
  "- **Aridity index.** The DOI in the prompt (10.6084/m9.figshare.7504448) now resolves to v3.1 (figshare v7), and the authors deprecate v3.0. v3.1 is used in the relationships and v3.0 is reported beside it (`out/P5_oos/aridity_index.csv`). Both readmes give the scale: stored value x 0.0001. Logged in the unknown log for the PI. US-LS1 and US-LS2 fall in the same 30 arc-second cell.",
  "- **Spearman rho** is NA when n < 3 or when either variable is constant (for example the ERA5 share at sites with no ERA5 fill).",
  "- **Pooled lm** is `y ~ x + factor(site)` (one intercept per site); the coefficient and SE of x are reported.")
if (PART == "partA") choices <- c(choices,
  "- **Across sites (n = 4)**: no statistic is computed; the values are in `site_summary.csv` and the figure.",
  "- **Site colours.** Validated slots blue, orange and aqua plus near-black, with a distinct shape per site (secondary encoding).")
if (PART == "partB") choices <- c(choices,
  "- **Part B temperature at the core and sensitivity sites**: TA_F built as R/06 builds it at the secondary sites (daily mean of all half-hours on days with >= 24 TA_F_QC = 0 half-hours). At the secondary sites the rebuilt series was checked identical to the P4 driver.",
  "- **Part B fitted days** at the core and sensitivity sites are the days with RECO, GPP and TA_F (no moisture term, so no moisture requirement). They differ from Part A's fitted days: for example, US-SRM 2017-2018 (no moisture index, Rule 6) are fitted in Part B.",
  "- **Part B relationships** are also given without US-LS1 and US-LS2 for the pooled lm (an extra subset beside the prompt's).",
  "- **Site colours (13 sites).** Thirteen colours cannot all be told apart; shape marks the site group (circle core, square secondary, triangle sensitivity). The tables carry every value.")

readme <- c(
  paste0("# P5 ", if (PART == "partA") "Part A: core sites, moisture form" else "Part B: precip-only form, all 13 sites"), "",
  paste0("Generated by `", SCRIPT, " ", PART, "` on ", format(run_time, "%Y-%m-%d %H:%M UTC", tz = "UTC"), " (commit ", substr(git_commit()$commit, 1, 7),
         "). Prompt: `logs/prompts/2026-12-17_P5-oos-pulsiness.md`. Results only."), "",
  paste0("**Setup.** ", cfg$label, ". Primary analysis inputs (NT RECO and GPP; VUT, CUT at US-Whs; P_F pulses); periods as P4 primary. ",
         "Held-out = leave-one-year-out, P4 folds, threshold cutoff reselected in each fold. ",
         "Daily predictions: `data/processed/p5/` (gitignored, Rule D2)."), "",
  if (length(sites_missing)) c(paste0("**Sites not reported** (stopped in R/15): ", paste(sites_missing, collapse = ", "), "."), "") else NULL,
  "## 1. Held-out check (`fold_check.csv`)", "", md_table(check_tab), "",
  paste0("Check rows: ", nrow(fold_check), "; failed: ", sum(!fold_check$pass), "."), "",
  "## 2. Observed values on test years", "", md_table(obs_tab), "",
  "## 3. Residuals, predicted - observed (median over test years, 95% bootstrap CI)", "",
  "Annual Reco in g C m-2 over the fitted days of each year; pulse-day share in percentage points.", "", md_table(res_tab), "",
  "## 4. Value added, |Mean residual| - |model residual| (median over test years, 95% bootstrap CI)", "", md_table(va_tab), "",
  "Per site-year values: `site_year_metrics.csv`. Site medians and CIs: `site_summary.csv`.", "",
  "## 5. Pulsiness (site means over complete years) and aridity index", "", md_table(puls_tab), "",
  paste0("ERA5-flagged test years (> 10% of annual P_F ERA5-filled): ",
         if (nrow(era_years)) paste(sprintf("%s %s", era_years$site_id, era_years$y), collapse = "; ") else "none", "."), "",
  "## 6. Relationships (`relationships.csv`)", "",
  if (PART == "partB") c("### Across sites: Spearman rho (n), site medians, held-out", "", "All 13 sites:", "", md_table(across_tab("all sites")), "",
                         "Without US-LS1 and US-LS2:", "", md_table(across_tab("without US-LS1, US-LS2")), "") else
    c("Across sites (n = 4): values only, in `site_summary.csv` and `figures/fig_site_vs_pulsiness.png`; no statistic.", ""),
  "### Within sites: pooled lm with site fixed effect, coefficient of the metric (SE), n", "",
  "All test years:", "", md_table(lm_tab("all test years")), "",
  "ERA5-flagged years excluded:", "", md_table(lm_tab("ERA5-flagged years excluded")), "",
  if (PART == "partB") c("Without US-LS1 and US-LS2:", "", md_table(lm_tab("without US-LS1, US-LS2")), "") else NULL,
  "### Within sites: per-site Spearman rho (n), value added in pulse share, all test years", "",
  md_table(sp_site_tab("all test years")), "",
  "Every response (value added in both quantities, Mean residuals), both subsets: `relationships.csv`.", "",
  "## 7. Figures", "",
  fig_md(figs[1], "Held-out annual Reco, predicted vs observed"), fig_md(figs[2], "Held-out pulse-day share, predicted vs observed"),
  fig_md(figs[3], "Value added per site"), fig_md(figs[4], "In-sample vs held-out residuals"),
  fig_md(figs[5], "Site median value added vs aridity and pulsiness"), fig_md(figs[6], "Site-year value added vs pulsiness"),
  "## 8. Full-period fits: parameters at a bound (`params_full_period.csv`)", "",
  if (nrow(bound)) paste0("- ", bound$site_id, ", ", bound$analysis_model, " ", bound$model, ": ", bound$at_bound) else "- none", "",
  "Other problems from R/15 (`fit_problems.csv`):", "",
  { op <- problems[!grepl("parameter at a bound", problems$problem), ]; if (nrow(op)) paste0("- ", op$site_id, ": ", op$problem, ". ", op$detail) else "- none" }, "",
  "## 9. Choices taken under the unattended rule", "", choices, "")
rp <- file.path(OUT, "README.md"); writeLines(readme, rp)

si <- write_session_info(file.path(OUT, "session_info_17.txt"))
inp <- c(p2_inputs(), list(daily = sprintf("data/processed/p5/p5_%s_daily_<SITE>.csv (R/15; gitignored)", PART),
                           r15 = sprintf("out/P5_oos/%s/fold_check.csv, params_full_period.csv, fit_problems.csv", PART),
                           r16 = "out/P5_oos/pulsiness_site_year.csv, pulsiness_site.csv, aridity_index.csv"))
nt <- paste0(cfg$label, ". Sites reported: ", length(sites_ok), " of ", length(cfg$sites), ". Bootstrap ", P5_BOOT_N, " draws, seed ", P5_BOOT_SEED, ".")
for (p in c(outs, figs, rp, si)) write_meta(rel(p), paste(SCRIPT, PART), inp, nt, rel(si), run_time)
message("Script 17 (", PART, ") complete: ", nrow(sy), " site-year-model rows; ", length(figs), " figures.")
