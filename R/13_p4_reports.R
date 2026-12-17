## R/13_p4_reports.R — P4 figures and README files (results only; no interpretation).
##
## Usage (project root):
##   Rscript R/13_p4_reports.R <analysis>   figures + out/P4_fits/<analysis>/README.md
##   Rscript R/13_p4_reports.R compare      out/P4_fits/README.md (each variant vs the primary)
## Reads only the summary tables written by R/12 and R/14. Figures (PNG, ggplot2):
##   figures/fig_pulse_share_<SITE>.png  Fsoil Fig. 9 style: per model, observed (grey) and
##     predicted (black) annual pulse share of Reco against the pulse share of days, one point
##     per year, dashed 1:1 line, two-digit year labels on the predicted points;
##   figures/fig_summary.png  by site: pooled pulse share of Reco, observed and predicted per
##     model; CV RMSE per model (nested for the threshold). Model colours: the first three
##     validated slots of the dataviz reference palette (blue, orange, aqua; all-pairs CVD-safe
##     on white), with a different point shape per model; observed is near-black.

args <- commandArgs(trailingOnly = TRUE)
source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
suppressPackageStartupMessages({ library(ggplot2) })
MODE <- if (length(args)) args[1] else stop("Give an analysis name or 'compare'")
run_time <- Sys.time()
SCRIPT <- paste("R/13_p4_reports.R", MODE)
P4 <- file.path(PROJECT_ROOT, "out", "P4_fits")
ANALYSES <- c(primary = "Primary: NT, Analysis A u* (VUT; CUT at US-Whs), P_F pulses",
              a_cut = "Variant (a): Analysis B, CUT at every site",
              b_dt = "Variant (b): DT RECO and GPP (not US-Vcm, Rule 9)",
              c_measured = "Variant (c): pulses from measured-only rain (P_F over QC = 0 half-hours)",
              d_era = "Variant (d): pulses from P_ERA")
GROUPS <- c(core = "Core sites", sensitivity = "Sensitivity sites (US-LS1, US-LS2)", secondary = "Secondary sites (Rule 14: Mean and P-NP; T = TA_F; a fixed at 0)")
MODEL_COL <- c("Mean" = "#257de0", "P-NP switch" = "#f47230", "Threshold switch" = "#00b894", "Observed" = "#191919")
MODEL_SHAPE <- c("Mean" = 21, "P-NP switch" = 24, "Threshold switch" = 22, "Observed" = 23)
SITE_ORDER <- c("US-Wkg", "US-Whs", "US-SRG", "US-SRM", "US-LS1", "US-LS2", "US-CMW", "US-Mpj", "US-Seg", "US-Ses", "US-Vcm", "US-Vcp", "US-Wjs")

rd <- function(f, d = file.path(P4, MODE)) readr::read_csv(file.path(d, f), show_col_types = FALSE)
fmt <- function(x, k = 4) ifelse(is.na(x), "", formatC(x, format = "f", digits = k))
md_table <- function(df) {
  df <- as.data.frame(df); df[] <- lapply(df, function(z) { z <- as.character(z); z[is.na(z)] <- ""; gsub("\\|", "\\\\|", z) })
  c(paste0("| ", paste(names(df), collapse = " | "), " |"), paste0("|", paste(rep("---", ncol(df)), collapse = "|"), "|"),
    apply(df, 1, function(r) paste0("| ", paste(r, collapse = " | "), " |")))
}
meta_inputs <- list(tables = "out/P4_fits/<analysis>/*.csv (R/12), out/P4_fits/checks/*.csv (R/14)")
si_path <- function(d) { p <- file.path(d, "session_info_13.txt"); write_session_info(p); p }

## ---------------------------------------------------------------- one analysis
if (MODE %in% names(ANALYSES)) {
  D <- file.path(P4, MODE); FIG <- file.path(D, "figures"); dir.create(FIG, showWarnings = FALSE)
  met <- rd("metrics.csv"); par <- rd("params.csv"); cut <- rd("cutoffs.csv"); ps <- rd("pulse_share.csv")
  inp <- rd("inputs.csv"); prob <- rd("fit_problems.csv")
  sites <- intersect(SITE_ORDER, unique(met$site_id))
  outs <- character(0)

  # Greedy year-label placement (as in Fsoil R/116): try right, left, above, below; take the first
  # spot clear of every point and of labels already placed (sizes in axis % units)
  place_labels <- function(pts, all, span) {
    w <- 0.055 * span; h <- 0.035 * span; r <- 0.012 * span; gap <- 0.015 * span
    cand <- list(c(gap, 0, 0, 0.5), c(-gap, 0, 1, 0.5), c(0, gap * 1.4, 0.5, 0), c(0, -gap * 1.4, 0.5, 1))
    placed <- list(); out <- vector("list", nrow(pts))
    for (i in order(-pts$pr)) {
      x <- pts$pd[i]; y <- pts$pr[i]; pick <- cand[[1]]
      for (cn in cand) {
        b <- c(x + cn[1] - cn[3] * w, x + cn[1] - cn[3] * w + w, y + cn[2] - cn[4] * h, y + cn[2] - cn[4] * h + h)
        hit_pt <- any(all$pd > b[1] - r & all$pd < b[2] + r & all$pr > b[3] - r & all$pr < b[4] + r & !(all$pd == x & all$pr == y))
        hit_lab <- any(vapply(placed, function(q) !(b[2] < q[1] || b[1] > q[2] || b[4] < q[3] || b[3] > q[4]), TRUE))
        if (!hit_pt && !hit_lab) { pick <- cn; break }
      }
      bx <- c(x + pick[1] - pick[3] * w, x + pick[1] - pick[3] * w + w, y + pick[2] - pick[4] * h, y + pick[2] - pick[4] * h + h)
      placed[[length(placed) + 1]] <- bx
      out[[i]] <- data.frame(lx = x + pick[1], ly = y + pick[2], hj = pick[3], vj = pick[4])
    }
    cbind(pts, do.call(rbind, out))
  }

  # Per-site figures, Fsoil Fig. 9 style
  for (s in sites) {
    x <- ps |> filter(site_id == s, year != "pooled")
    mods <- c(Mean = "predicted_frac_reco_Mean", "P-NP switch" = "predicted_frac_reco_PNP", "Threshold switch" = "predicted_frac_reco_Threshold")
    mods <- mods[mods %in% names(x) & vapply(mods, function(m) m %in% names(x) && any(is.finite(x[[m]])), TRUE)]
    long <- bind_rows(lapply(names(mods), function(m) bind_rows(
      data.frame(model = m, group = "Observed", year = x$year, pd = 100 * x$frac_days, pr = 100 * x$observed_frac_reco),
      data.frame(model = m, group = "Predicted", year = x$year, pd = 100 * x$frac_days, pr = 100 * x[[mods[[m]]]]))))
    long$model <- factor(long$model, levels = names(mods)); long$group <- factor(long$group, levels = c("Predicted", "Observed"))
    lim <- range(c(long$pd, long$pr), na.rm = TRUE); lim <- c(floor(lim[1] / 10) * 10 - 5, ceiling(lim[2] / 5) * 5 + 5)
    labs_df <- bind_rows(lapply(split(long, long$model), function(z)
      place_labels(filter(z, group == "Predicted", is.finite(pr)), filter(z, is.finite(pr)), diff(lim))))
    p <- ggplot(long, aes(pd, pr)) +
      geom_abline(slope = 1, intercept = 0, linetype = "dashed", colour = "grey40", linewidth = 0.5) +
      geom_point(aes(fill = group), shape = 21, size = 2.2, colour = "white", stroke = 0.4) +
      geom_text(data = labs_df, aes(x = lx, y = ly, label = sprintf("'%02d", as.integer(year) %% 100), hjust = hj, vjust = vj),
                size = 2.3, colour = "grey15") +
      scale_fill_manual(values = c(Predicted = "black", Observed = "grey60"), name = NULL) +
      facet_wrap(~ model, nrow = 1) + coord_equal(xlim = lim, ylim = lim) +
      scale_x_continuous(labels = function(v) paste0(v, "%")) + scale_y_continuous(labels = function(v) paste0(v, "%")) +
      labs(x = "Pulse days (% of fitted days)", y = "Pulse-day share of annual Reco",
           title = paste0(s, ": observed and predicted pulse share of Reco by year"),
           subtitle = paste0(ANALYSES[[MODE]], "\n", inp$from[inp$site_id == s], " to ", inp$to[inp$site_id == s],
                             "; fitted days only; labels mark the predicted points")) +
      theme_bw(base_size = 10) + theme(panel.grid = element_blank(), legend.position = "top",
                                       plot.subtitle = element_text(size = 8, colour = "grey30"), strip.background = element_rect(fill = "grey95"))
    f <- file.path(FIG, paste0("fig_pulse_share_", s, ".png"))
    ggsave(f, p, width = 2.6 * length(mods) + 1, height = 3.9, dpi = 150, bg = "white")
    outs <- c(outs, f)
  }

  # Cross-site summary figure
  pp <- ps |> filter(year == "pooled")
  sh <- bind_rows(
    data.frame(site_id = pp$site_id, model = "Observed", value = 100 * pp$observed_frac_reco),
    data.frame(site_id = pp$site_id, model = "Mean", value = 100 * pp$predicted_frac_reco_Mean),
    data.frame(site_id = pp$site_id, model = "P-NP switch", value = 100 * pp$predicted_frac_reco_PNP),
    if ("predicted_frac_reco_Threshold" %in% names(pp)) data.frame(site_id = pp$site_id, model = "Threshold switch", value = 100 * pp$predicted_frac_reco_Threshold)) |>
    mutate(measure = "Pooled pulse-day share of Reco (%)")
  cv <- met |> transmute(site_id, model, value = CV_RMSE, measure = "CV RMSE (µmol m-2 s-1; nested for the threshold)")
  sm <- bind_rows(sh, cv) |> filter(is.finite(value)) |>
    left_join(distinct(select(met, site_id, site_group)), by = "site_id") |>
    mutate(site_id = factor(site_id, levels = rev(SITE_ORDER)), model = factor(model, levels = names(MODEL_COL)),
           site_group = factor(site_group, levels = names(GROUPS), labels = c("Core", "Sensitivity", "Secondary")))
  OFF <- c("Observed" = 0.27, "Mean" = 0.09, "P-NP switch" = -0.09, "Threshold switch" = -0.27)
  present <- rev(intersect(SITE_ORDER, unique(as.character(sm$site_id))))       # one global row per site
  sm <- sm |> mutate(row = match(as.character(site_id), present), y = row + OFF[as.character(model)])
  brk <- sm |> distinct(site_group, row, site_id)
  p <- ggplot(sm, aes(value, y)) +
    geom_point(aes(fill = model, shape = model), size = 2.6, colour = "white", stroke = 0.5) +
    scale_y_continuous(breaks = function(l) seq(ceiling(l[1]), floor(l[2])), expand = expansion(add = 0.15),
                       labels = function(b) vapply(b, function(v) { z <- unique(as.character(brk$site_id[brk$row == v])); if (length(z) == 1) z else "" }, "")) +
    scale_fill_manual(values = MODEL_COL, name = NULL, drop = FALSE) + scale_shape_manual(values = MODEL_SHAPE, name = NULL, drop = FALSE) +
    facet_grid(site_group ~ measure, scales = "free", space = "free_y", switch = "x") +
    labs(x = NULL, y = NULL, title = "Pulse share and cross-validated error by site", subtitle = ANALYSES[[MODE]]) +
    theme_bw(base_size = 10) + theme(panel.grid.minor = element_blank(), panel.grid.major.y = element_line(colour = "grey92"),
                                     panel.grid.major.x = element_line(colour = "grey92"), legend.position = "top",
                                     strip.placement = "outside", strip.background = element_rect(fill = "grey95"),
                                     plot.subtitle = element_text(size = 8, colour = "grey30"))
  f <- file.path(FIG, "fig_summary.png"); ggsave(f, p, width = 9, height = 6.2, dpi = 150, bg = "white"); outs <- c(outs, f)

  # README
  L <- c(paste0("# P4 fits: ", ANALYSES[[MODE]]), "",
         "Prompt: `logs/prompts/2026-12-16_P4-fits.md`. Results only. Tables are in this folder; no daily values.", "",
         paste0("Fits: `R/12_p4_fits.R ", MODE, "`. Report and figures: `R/13_p4_reports.R ", MODE, "`. All models were fitted by the vendored Fsoil code (`R/vendor/`, unchanged) through `R/fsoil_adapter.R` and `R/p4_engine.R`."), "",
         "## Settings by site (`inputs.csv`)", "",
         "- **Fitted days:** RECO, GPP, the temperature driver and (core and sensitivity sites) the moisture index are all present, after exclusions.",
         "- **X_ref:** the P2 index reference (`sm_index_ref`). GPPmax is the maximum of the GPP series over the period.",
         "- **Pulses:** computed from the rain series on the whole driver record, then restricted to the period.", "",
         md_table(inp |> mutate(site_id = factor(site_id, levels = SITE_ORDER)) |> arrange(site_id) |>
                    transmute(Site = site_id, Group = group, Period = paste(from, "to", to), RECO = reco, GPP = gpp, T = temperature,
                              Moisture = moisture, X_ref = fmt(x_ref, 4), `Pulse rain` = rain_for_pulses, `Fitted days` = n_fit_days, GPPmax = fmt(GPPmax, 3))), "")
  if (nrow(prob)) L <- c(L, "## Fit problems (`fit_problems.csv`; also in `logs/unknown_log.csv`)", "",
                         "Bounds and sites were not changed (prompt item 6).", "",
                         md_table(transmute(prob, Site = site_id, Problem = problem, Detail = detail)), "")
  for (g in names(GROUPS)) {
    mg <- met |> filter(site_group == g); if (!nrow(mg)) next
    mg <- mg |> mutate(site_id = factor(site_id, levels = SITE_ORDER)) |> arrange(site_id, match(model, names(MODEL_COL)))
    L <- c(L, paste0("## ", GROUPS[[g]], ": metrics (`metrics.csv`)"), "",
           "- **R²** is the Nash–Sutcliffe form; **MBE** is predicted minus observed (µmol m⁻² s⁻¹).",
           if (g == "secondary") "- **AIC:** least squares with k = 3 (Mean) and 6 (P-NP), since a is fixed at 0." else
             "- **AIC:** least squares with k = 4 (Mean), 8 (P-NP) and 9 (threshold; on the switch RSS).",
           "- **CV RMSE:** the mean of the leave-one-year-out fold RMSEs over test years with ≥ 90 fitted days; nested for the threshold.",
           "- **Skipped years** stay in every training set.", "",
           md_table(transmute(mg, Site = site_id, Model = model, N, RMSE = fmt(RMSE), `R²` = fmt(R2), MBE = fmt(MBE), AIC = fmt(AIC, 1), k = k_params,
                              `CV RMSE` = fmt(CV_RMSE), `Folds used` = n_folds_used, `Years skipped (fitted days)` = years_skipped)), "")
  }
  if (nrow(cut)) {
    full <- cut |> filter(fold == "full data") |> mutate(site_id = factor(site_id, levels = SITE_ORDER)) |> arrange(site_id)
    folds <- cut |> filter(fold == "nested CV") |> group_by(site_id) |>
      summarise(fc = paste(sprintf("%d: %.2f%s", year, cutoff, ifelse(used_in_cv, "", " (not a test fold)")), collapse = "; "), .groups = "drop")
    L <- c(L, "## Threshold cutoffs (`cutoffs.csv`)", "",
           "The cutoff is in index units. It is converted to % VWC only where one sensor gives the index on ≥ 90% of fitted days, using that sensor's P2 scaling: VWC = p01 + cutoff × (p99 − p01).", "",
           md_table(left_join(full, folds, by = "site_id") |> transmute(Site = site_id, `Full-data cutoff (index)` = fmt(cutoff, 2),
                    `% VWC` = fmt(cutoff_vwc_pct, 2), `Days below / above` = paste(n_below, "/", n_above),
                    `Share of fitted days from one sensor` = fmt(frac_fit_days_one_sensor, 3), `Fold cutoffs (held-out year: cutoff)` = fc)), "")
  }
  pg <- function(x) ifelse(is.na(x), "", sprintf("%.1f", 100 * x))
  pp2 <- ps |> filter(year == "pooled") |> mutate(site_id = factor(site_id, levels = SITE_ORDER)) |> arrange(site_id)
  L <- c(L, "## Pulse share, pooled over each site's years (`pulse_share.csv`)", "",
         "- **Day set:** fitted days.",
         "- **Pulse day:** `max_pulse_duration > 0`.",
         "- **Observed share ratio:** the share of Reco divided by the share of days. Its 95% CI is the vendored year-block bootstrap (R/19, 2000 resamples, seed 2026).",
         "- **Predicted shares** use each model's predicted Reco on the same days.",
         "- **By year and by season:** in `pulse_share.csv` and `pulse_share_seasons_pooled.csv`.", "",
         md_table(transmute(pp2, Site = site_id, Days = n_days, `Pulse days (%)` = pg(frac_days), `Observed share of Reco (%)` = pg(observed_frac_reco),
                            `Observed share ratio (95% CI)` = sprintf("%.3f (%.3f–%.3f)", observed_ratio, observed_ratio_lo95, observed_ratio_hi95),
                            `Mean (%)` = pg(predicted_frac_reco_Mean), `P-NP (%)` = pg(predicted_frac_reco_PNP),
                            `Threshold (%)` = if ("predicted_frac_reco_Threshold" %in% names(pp2)) pg(predicted_frac_reco_Threshold) else "")), "")
  pv <- par |> mutate(site_id = factor(site_id, levels = SITE_ORDER)) |> arrange(site_id)
  ps_se <- function(v, s) ifelse(is.na(v), "", sprintf("%.4f (%.4f)", v, s))
  L <- c(L, "## Parameters (`params.csv`)", "",
         "- **Bounds:** the vendored ones (Fref [0, 10], a [0, 3], b4 [0, 0.2], n [1e-4, ∞)).",
         "- **SEs:** standard errors are not meaningful for a parameter at a bound.",
         "- **Secondary sites:** a is fixed at 0 (shown as \"0 (fixed)\").", "",
         md_table(transmute(pv, Site = site_id, Model = analysis_model, Fit = model, Days = n_obs, `Fref (SE)` = ps_se(Fref, Fref_se),
                            `a (SE)` = ifelse(is.na(a), "0 (fixed)", ps_se(a, a_se)), `b4 (SE)` = ps_se(b4, b4_se), `n (SE)` = ps_se(n, n_se),
                            `At a bound` = ifelse(is.na(at_bound) | at_bound == "", "none", at_bound))), "")
  if (file.exists(file.path(D, "pulse_days_vs_primary.csv"))) {
    pdv <- rd("pulse_days_vs_primary.csv")
    tot <- pdv |> filter(year == "all") |> mutate(site_id = factor(site_id, levels = SITE_ORDER)) |> arrange(site_id)
    L <- c(L, "## Pulse days compared with the primary (Rule 4; `pulse_days_vs_primary.csv`)", "",
           "This table covers all days of each site's period; the by-year rows are in the file.", "",
           md_table(transmute(tot, Site = site_id, Days = n_days, `Pulse days, primary (P_F)` = pulse_days_primary,
                              `Pulse days, this variant` = pulse_days_variant, `Days that differ` = days_differ,
                              `Primary only` = primary_only, `Variant only` = variant_only)), "",
           "By year, for site-years with at least one day that differs:", "",
           md_table(pdv |> filter(year != "all", days_differ > 0) |> transmute(Site = site_id, Year = year, Days = n_days,
                    `Pulse days, primary` = pulse_days_primary, `Pulse days, variant` = pulse_days_variant, `Days that differ` = days_differ)), "")
  }
  L <- c(L, "## Figures", "", "- `figures/fig_summary.png`: pooled pulse share of Reco (observed and predicted per model) and CV RMSE per model, by site.",
         paste0("- `figures/fig_pulse_share_<SITE>.png`: observed and predicted annual pulse share by year, Fsoil Fig. 9 style (", length(sites), " sites)."), "",
         "![summary](figures/fig_summary.png)", "")
  for (s in sites) L <- c(L, paste0("![", s, "](figures/fig_pulse_share_", s, ".png)"), "")
  rp <- file.path(D, "README.md"); writeLines(L, rp); outs <- c(outs, rp)
  si <- si_path(D)
  for (p in c(outs, si)) write_meta(rel(p), SCRIPT, meta_inputs, paste("Figures and report for", MODE, "from the R/12 tables; results only."), rel(si), run_time)
  message("Script 13 (", MODE, ") complete: ", length(sites), " site figures, summary figure, README.")
}

## ---------------------------------------------------------------- compare
if (MODE == "compare") {
  have <- names(ANALYSES)[file.exists(file.path(P4, names(ANALYSES), "metrics.csv"))]
  get <- function(a, f) { x <- readr::read_csv(file.path(P4, a, f), show_col_types = FALSE); x$analysis <- a; x }
  M <- bind_rows(lapply(have, get, "metrics.csv")); C <- bind_rows(lapply(have, get, "cutoffs.csv"))
  S <- bind_rows(lapply(have, get, "pulse_share.csv")) |> filter(year == "pooled")
  L <- c("# P4 fits: comparison of analyses", "",
         "Prompt: `logs/prompts/2026-12-16_P4-fits.md`. Results only.",
         "Each variant changes one thing from the primary. Differences are variant minus primary, for sites in both.",
         "Per-analysis reports: `<analysis>/README.md`.", "",
         md_table(data.frame(Analysis = paste0("`", have, "`"), Definition = ANALYSES[have], Sites = vapply(have, function(a) length(unique(M$site_id[M$analysis == a])), 0))), "")
  ck <- file.path(P4, "checks", "wkg_2013_2020_vs_p3_step3.csv")
  if (file.exists(ck)) {
    k <- readr::read_csv(ck, show_col_types = FALSE)
    idf <- readr::read_csv(file.path(P4, "checks", "input_differences.csv"), show_col_types = FALSE)
    r19 <- readr::read_csv(file.path(P4, "checks", "r19_replication.csv"), show_col_types = FALSE)
    sk <- k |> group_by(run) |> summarise(`Quantities within 1e-8` = paste(sum(pass), "of", n()),
      `Largest RMSE difference` = signif(max_abs_diff[quantity == "RMSE"], 3),
      `Largest parameter difference (Fref, a, b4, n)` = signif(max(max_abs_diff[table == "params" & quantity %in% c("Fref", "a", "b4", "n")]), 3),
      `Check passes` = all(pass), .groups = "drop") |> rename(Run = run)
    L <- c(L, "## Check: primary US-Wkg 2013–2020 with H_frozen vs P3 step 3 (`checks/`, `R/14_p4_check_wkg.R`)", "",
           md_table(sk), "", "Inputs of run (1) that differ from P3 step 3 (`checks/input_differences.csv`):", "",
           md_table(transmute(idf, Difference = difference, Value = signif(value, 4), Detail = detail)), "",
           "Largest difference by quantity (`checks/wkg_2013_2020_vs_p3_step3.csv`):", "",
           md_table(k |> transmute(Run = run, Table = table, Quantity = quantity, `Max abs diff` = signif(max_abs_diff, 3), Pass = pass)), "",
           "Replication of R/19's by-year and pooled blocks against the vendored R/19 (`checks/r19_replication.csv`):", "",
           md_table(transmute(r19, Output = output, `Max abs diff` = signif(max_abs_diff, 3), Pass = pass)), "")
  }
  P <- filter(M, analysis == "primary")
  for (a in setdiff(have, "primary")) {
    j <- inner_join(select(filter(M, analysis == a), site_id, site_group, model, CV_RMSE, cutoff),
                    select(P, site_id, model, CV_RMSE_p = CV_RMSE, cutoff_p = cutoff), by = c("site_id", "model")) |>
      mutate(site_id = factor(site_id, levels = SITE_ORDER)) |> arrange(site_id)
    cvw <- j |> mutate(d = sprintf("%+.4f", CV_RMSE - CV_RMSE_p)) |> select(site_id, site_group, model, d) |>
      tidyr::pivot_wider(names_from = model, values_from = d)
    cutd <- j |> filter(model == "Threshold switch") |> transmute(site_id, `Cutoff, primary` = fmt(cutoff_p, 2), `Cutoff, variant` = fmt(cutoff, 2),
                                                                  `Cutoff change` = sprintf("%+.2f", cutoff - cutoff_p))
    sj <- inner_join(select(filter(S, analysis == a), site_id, o = observed_frac_reco, m = predicted_frac_reco_Mean, p = predicted_frac_reco_PNP,
                            t = any_of("predicted_frac_reco_Threshold"), fd = frac_days),
                     select(filter(S, analysis == "primary"), site_id, o0 = observed_frac_reco, m0 = predicted_frac_reco_Mean, p0 = predicted_frac_reco_PNP,
                            t0 = any_of("predicted_frac_reco_Threshold"), fd0 = frac_days), by = "site_id")
    pp <- function(x) ifelse(is.na(x), "", sprintf("%+.1f", 100 * x))
    tab <- cvw |> left_join(cutd, by = "site_id") |>
      left_join(transmute(sj, site_id, `Δ pulse days (pp)` = pp(fd - fd0), `Δ observed share (pp)` = pp(o - o0), `Δ Mean share (pp)` = pp(m - m0),
                          `Δ P-NP share (pp)` = pp(p - p0), `Δ Threshold share (pp)` = if ("t" %in% names(sj)) pp(t - t0) else ""), by = "site_id") |>
      rename(Site = site_id, Group = site_group, `ΔCV RMSE Mean` = Mean, `ΔCV RMSE P-NP` = `P-NP switch`) |>
      rename_with(~ "ΔCV RMSE Threshold", any_of("Threshold switch"))
    L <- c(L, paste0("## ", ANALYSES[[a]], " (`", a, "`) minus primary"), "",
           "- **Units:** CV RMSE in µmol m⁻² s⁻¹; cutoff in index units.",
           "- **Pulse shares:** pooled over each site's fitted days, in percentage points (pp).", "",
           md_table(tab), "")
    pf <- file.path(P4, a, "pulse_days_vs_primary.csv")
    if (file.exists(pf)) {
      pdv <- readr::read_csv(pf, show_col_types = FALSE) |> filter(year == "all") |> mutate(site_id = factor(site_id, levels = SITE_ORDER)) |> arrange(site_id)
      L <- c(L, "Pulse days that differ from the primary (all days of the period; by year in the file):", "",
             md_table(transmute(pdv, Site = site_id, `Days that differ` = days_differ, `Primary only` = primary_only, `Variant only` = variant_only)), "")
    }
  }
  rp <- file.path(P4, "README.md"); writeLines(L, rp)
  si <- si_path(P4)
  for (p in c(rp, si)) write_meta(rel(p), SCRIPT, meta_inputs, paste("Comparison of analyses:", paste(have, collapse = ", "), "; results only."), rel(si), run_time)
  message("Script 13 (compare) complete: ", length(have), " analyses.")
}
