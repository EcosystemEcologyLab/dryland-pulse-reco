## R/p6_engine.R — P6 helpers: soil anchors, land-model respiration scalars, and the fits.
## NOT vendored code. Equation source for every form: docs/respiration_equations_by_model.md
## (sha256 ce5f6c27..., copied unchanged in commit 76a93d7); section names are given per form.
##
## Structure fitted (P6 prompt, section 3):
##   Reco = a x GPP + Rb x S(T, W)        a in [0, 1], Rb >= 0, box-constrained least squares
##   ISBA-A-gs RECO: Reco = RE25 x S       (whole-ecosystem form; one parameter, RE25 >= 0)
##   DALEC:          Reco = a x GPP + Rb x exp(theta x T)   (theta fitted; DALEC fits it itself)
##   JSBACH CBALANCE: S = w^ x Q10^(T/10); Q10 is not given in the md file ("its value is not
##     documented"), so it cannot run without fitting Q10 (P6 prompt: "only base rates are fitted
##     unless a form cannot run otherwise"); logged.
## S is computed at half-hourly resolution from the FLUXNET F_MDS drivers and averaged to daily
## (P6 prompt, section 2): per day, the mean over the half-hours at which every driver the form
## uses is present; SWC half-hours are QC = 0 only (Rule 15; measured soil moisture).
## Shapes, reference temperatures and constants are as printed in the md file, with the
## corrections it gives (ORCHIDEE and ISBA-CC min/max, GISS Ent Q10 exponent, LPJmL4 endpoint).

suppressPackageStartupMessages({ library(dplyr) })

P6_OUT_DIR  <- file.path(PROJECT_ROOT, "out", "P6_lsm")
P6_DATA_DIR <- file.path(PROCESSED_DIR, "p6")
P6_SITES    <- c("US-Wkg", "US-Whs", "US-SRG", "US-SRM")
P6_PROBE_DEPTH_CM <- 5            # SWC_F_MDS_1 at every core site (out/P2_qaqc/soil_moisture_choice.csv)
P6_CURVE_SITES <- c("US-Wkg" = "Kendall", "US-Whs" = "Lucky Hills")   # Scott et al. (2000) sites
CM_PER_MPA  <- 1 / 9.80665e-5     # cm of water per MPa (1 cm H2O = 98.0665 Pa)
H_FC_CM <- 33e-3 * CM_PER_MPA     # 33 kPa
H_WP_CM <- 1.5 * CM_PER_MPA       # 1.5 MPa
P6_BOUNDS <- list(a = c(0, 1), Rb = c(0, Inf), RE25 = c(0, Inf),
                  theta = c(0, 0.2),            # DALEC theta: the vendored b4 bounds of the same exp(b T) term
                  Q10 = c(1, exp(10 * 0.2)))   # CBALANCE Q10: the same range expressed as Q10 (exp(10 x b4))

# ---- Soil anchors ----------------------------------------------------------------------------
vg_theta <- function(h_cm, alpha, n, theta_r, theta_s) {
  m <- 1 - 1 / n
  theta_r + (theta_s - theta_r) / (1 + (alpha * h_cm)^n)^m
}
#' Matric potential (MPa, <= 0) from volumetric water content via a van Genuchten curve.
vg_psi_mpa <- function(theta, alpha, n, theta_r, theta_s) {
  m <- 1 - 1 / n
  se <- (theta - theta_r) / (theta_s - theta_r)
  h <- ifelse(se >= 1, 0, ifelse(se <= 0, Inf, (se^(-1 / m) - 1)^(1 / n) / alpha))
  -h / CM_PER_MPA
}
#' CLM4.5 saturated matric potential (MPa), eq. 15.7 (md file, ELM section), sand and clay in %.
clm45_psi_sat <- function(sand, clay) -9.8e-5 * exp((1.54 - 0.0095 * sand + 0.0063 * (100 - sand - clay)) * log(10))

#' Anchor sets for one site. swc_qc0: QC = 0 half-hourly SWC (m3 m-3) over the analysis period.
p6_anchor_sets <- function(site, swc_qc0) {
  tab <- utils::read.csv(file.path("config", "soil_anchors.csv"), stringsAsFactors = FALSE)
  out <- list()
  if (site %in% names(P6_CURVE_SITES)) {
    t1 <- tab[tab$site_id == site & tab$table == "Table 1" & tab$depth_top_cm <= P6_PROBE_DEPTH_CM & tab$depth_bottom_cm > P6_PROBE_DEPTH_CM, ]
    stopifnot(nrow(t1) == 1)
    for (set in c("A1", "A2")) {
      tb <- if (set == "A1") "Table 3" else "Table 6"
      r <- tab[tab$site_id == site & tab$table == tb & tab$depth_top_cm <= P6_PROBE_DEPTH_CM & tab$depth_bottom_cm > P6_PROBE_DEPTH_CM, ]
      stopifnot(nrow(r) == 1)
      out[[set]] <- data.frame(site_id = site, anchor_set = set, source_table = tb, horizon = r$horizon,
        horizon_depth_cm = paste0(r$depth_top_cm, "-", r$depth_bottom_cm),
        WP = vg_theta(H_WP_CM, r$vg_alpha_per_cm, r$vg_n, r$theta_r, r$theta_s),
        FC = vg_theta(H_FC_CM, r$vg_alpha_per_cm, r$vg_n, r$theta_r, r$theta_s),
        sat = r$theta_s, vg_alpha = r$vg_alpha_per_cm, vg_n = r$vg_n, theta_r = r$theta_r, theta_s = r$theta_s,
        texture_horizon = paste0(t1$location, " ", t1$horizon, " ", t1$depth_top_cm, "-", t1$depth_bottom_cm, " cm (Table 1)"),
        sand_pct = t1$sand_pct, clay_pct = t1$clay_pct, psi_sat_mpa = clm45_psi_sat(t1$sand_pct, t1$clay_pct),
        curve = TRUE,
        definition = "FC = theta at 33 kPa and WP = theta at 1.5 MPa from the van Genuchten curve; saturation (porosity) = theta_s",
        reason = if (set == "A1") "Primary: horizon-resolved at the probe depth and adjusted for coarse fragments (Scott et al. 2000 Table 3)" else
          "Scott et al. (2000) Table 6 layer containing the probe depth (calibrated to TDR profiles)",
        departure_from_home_models = FALSE, source = r$source)
    }
  }
  q <- stats::quantile(swc_qc0, c(0.01, 0.95, 0.99), na.rm = TRUE, names = FALSE)
  out[["A3"]] <- data.frame(site_id = site, anchor_set = "A3", source_table = "observed percentiles", horizon = "SWC_F_MDS_1",
    horizon_depth_cm = as.character(P6_PROBE_DEPTH_CM), WP = q[1], FC = q[2], sat = q[3],
    vg_alpha = NA, vg_n = NA, theta_r = NA, theta_s = NA, texture_horizon = NA, sand_pct = NA, clay_pct = NA, psi_sat_mpa = NA,
    curve = FALSE,
    definition = "WP = p01, FC = p95, saturation = p99 of the measured (QC = 0) half-hourly SWC at the shallowest probe over the analysis period",
    reason = "Observed-percentile anchors (P6 prompt, set A3)", departure_from_home_models = TRUE,
    source = paste0("FLUXNET SWC_F_MDS_1 QC = 0 half-hours, n = ", sum(is.finite(swc_qc0))))
  bind_rows(out)
}

# ---- Scalar functions ------------------------------------------------------------------------
clip01 <- function(x) pmin(1, pmax(0, x))
lt_lpj <- function(T) exp(308.56 * (1 / 56.02 - 1 / (T + 46.02)))                 # LPJ core eq. 23, ref 10 C
quad_orc <- function(H) -1.1 * H^2 + 2.4 * H - 0.29                              # ORCHIDEE A51 / ISBA-CC 4.514
linn_doran <- function(wfps) ifelse(wfps < 60, exp(-(wfps - 60)^2 / 800), 0.000371 * wfps^2 - 0.0748 * wfps + 4.13)
jules_fs <- function(s, s_w) {                                                    # Clark eq. 67
  s_o <- 0.5 * (1 + s_w); s_min <- 1.7 * s_w
  ifelse(s > s_o, 1 - 0.8 * (s - s_o), ifelse(s > s_min, 0.2 + 0.8 * (s - s_min) / (s_o - s_min), 0.2))
}
clm_fw <- function(psi, psi_min, psi_max) ifelse(psi < psi_min, 0, ifelse(psi > psi_max, 1, log(psi_min / psi) / log(psi_min / psi_max)))
classic_fh <- function(psi, psi_sat) {                                            # Melton & Arora A33-A36, soil C (H)
  a <- abs(psi); as <- abs(psi_sat)
  ifelse(a > 100, 0.2,
  ifelse(a > 0.06, 1 - 0.8 * (log(a) - log(0.06)) / (log(100) - log(0.06)),
  ifelse(a >= 0.04, 1,
  ifelse(a >= as, 1 - 0.5 * (log(0.04) - log(a)) / (log(0.04) - log(as)), 0.5))))
}
guess_ft <- function(T) { Tc <- pmax(T, 0); pmax(0, 0.0326 + 0.00351 * Tc^1.652 - (Tc / 41.748)^7.19) }

#' Form table. fT(T); fW(theta, A) with A a one-row anchor data frame; comb(fT, fW) combines
#' them per half-hour (default product). struct: "aGPP" (a x GPP + Rb x S), "whole" (RE25 x S),
#' "dalec" (theta fitted), "q10fit" (CBALANCE Q10 fitted). psi: needs a retention curve.
P6_FORMS <- list(
  ISBA_AGS = list(model = "ISBA-A-gs RECO", section = "ISBA-CTRIP, Rh (a), SURFEX eqs. 4.483-4.484", struct = "whole", tvar = "TS", psi = FALSE,
    fT = function(T) 2^((T - 25) / 10), fW = function(th, A) pmin(1, th / A$FC),
    eq = "RECO = RE25 x min(1, w_g/w_fc) x 2^((T_soil - 25)/10)", wvar = "w_g/w_fc (volumetric SWC over FC)",
    notes = "Whole-ecosystem form, one parameter (RE25). T_soil is printed as about 20 cm and w_g as the top 1 cm; the shallowest probes are used (5 cm SWC, TS_F_MDS_1)."),
  GISS_ENT = list(model = "GISS Ent", section = "GISS Ent, Rh, eqs. B1 and B3", struct = "aGPP", tvar = "TS", psi = FALSE,
    fT = function(T) ifelse(T <= 0, 0.04607913, ifelse(T >= 30, 1, (1 - 0.04607913) / 30 * T + 0.04607913)),
    fW = function(th, A) clip01(((th - A$WP) / (A$sat - A$WP)) / 0.7),
    eq = "f_T piecewise linear (0.0461 at <= 0 C, linear to 1 at 30 C); f_W = min(1, REW/0.7), 0 at REW <= 0", wvar = "REW = (theta - WP)/(sat - WP)",
    notes = "Default piecewise-linear temperature function (eq. B1), not the Q10 option. Dry anchor = WP (P6 prompt; the md file notes the paper also describes the hygroscopic point)."),
  LPJ = list(model = "LPJ core", section = "LPJ core (LPJ-DGVM), Rh, eqs. 43-44", struct = "aGPP", tvar = "TS", psi = FALSE,
    fT = lt_lpj, fW = function(th, A) 0.25 + 0.75 * clip01((th - A$WP) / (A$FC - A$WP)),
    eq = "g(T) = exp[308.56 (1/56.02 - 1/(T + 46.02))]; f(W1) = 0.25 + 0.75 W1", wvar = "W1 = (theta - WP)/(FC - WP), clipped to 0-1",
    notes = "Above-ground litter uses air T and below-ground litter and SOM soil T in LPJ; one lumped Rh pool with soil T (P6 prompt). W1 clipped to 0-1 (fraction of available water-holding capacity). LPJ runs Rh monthly; computed half-hourly here (P6 prompt)."),
  LPJmL4 = list(model = "LPJmL4", section = "LPJmL4, Rh, eqs. 94 and 96", struct = "aGPP", tvar = "TS", psi = FALSE,
    fT = lt_lpj, fW = function(th, A) 0.0402 - 5.005 * th^3 + 4.269 * th^2 + 0.719 * th,
    eq = "g(T) as LPJ core; f(theta) = 0.0402 - 5.005 theta^3 + 4.269 theta^2 + 0.719 theta", wvar = "theta = volumetric SWC (m3 m-3), as printed",
    notes = "theta read literally as the soil volume fraction (the md file: not clear whether relative to saturation or field capacity); logged. Endpoint: the polynomial as printed is used (0.023 at theta = 1; the text says 0.0402); it does not matter in the observed range."),
  JULES_Q10 = list(model = "JULES-ES (Q10 option)", section = "JULES-ES, Rh, Clark eqs. 65 and 67", struct = "aGPP", tvar = "TS", psi = FALSE,
    fT = function(T) 2^((T - 25) / 10), fW = function(th, A) jules_fs(pmin(1, th / A$sat), A$WP / A$sat),
    eq = "F_T = 2^((T - 298.15)/10); F_s Cox form with s_min = 1.7 s_w, s_o = 0.5(1 + s_w), floor 0.2", wvar = "s = theta/sat (clipped at 1), s_w = WP/sat",
    notes = "Vegetation-cover factor F_v and the respired fraction (1 - beta_R) are constants at a site and are absorbed into Rb."),
  JULES_RothC = list(model = "JULES-ES (RothC option)", section = "JULES-ES, Rh, Clark eqs. 66 and 67", struct = "aGPP", tvar = "TS", psi = FALSE,
    fT = function(T) { Tk <- T + 273.15; ifelse(Tk > 254.85, 47.9 / (1 + exp(106 / (Tk - 254.85))), NA_real_) },
    fW = function(th, A) jules_fs(pmin(1, th / A$sat), A$WP / A$sat),
    eq = "F_T = 47.9/(1 + exp(106/(T - 254.85))), T in K; F_s as the Q10 option", wvar = "s = theta/sat (clipped at 1), s_w = WP/sat",
    notes = "T in K (md file inference). Singular at 254.85 K; no half-hour fell below it (checked)."),
  ORCHIDEE_paper = list(model = "ORCHIDEE (paper form, corrected)", section = "ORCHIDEE, Rh, Krinner eqs. A50-A51", struct = "aGPP", tvar = "TS", psi = FALSE,
    fT = function(T) pmin(1, 2^((T - 30) / 10)), fW = function(th, A) pmax(0, pmin(1, quad_orc(clip01((th - A$WP) / (A$FC - A$WP))))),
    eq = "c_T = min(1, 2^((T - 30)/10)); c_H = max(0, min(1, -1.1H^2 + 2.4H - 0.29))", wvar = "H = (theta - WP)/(FC - WP), clipped to 0-1 (SURFEX eq. 4.513 normalisation)",
    notes = "Printed min/max swapped; the corrected reading max(0, min(1, .)) is used (md file). c_T capped at 1 (text: 0 <= c_T <= 1). The 0.1 floor of eq. A18 is not applied (not stated to apply to decomposer humidity). Depth weighting (zeta = 0.2 m) not applied: single probe."),
  ORCHIDEE_code = list(model = "ORCHIDEE (code floor 0.25)", section = "ORCHIDEE, Rh, code floor (SURFEX v8.1 p220)", struct = "aGPP", tvar = "TS", psi = FALSE,
    fT = function(T) pmin(1, 2^((T - 30) / 10)), fW = function(th, A) pmax(0.25, pmin(1, quad_orc(clip01((th - A$WP) / (A$FC - A$WP))))),
    eq = "c_T as the paper form; c_H = max(0.25, min(1, -1.1H^2 + 2.4H - 0.29))", wvar = "H = (theta - WP)/(FC - WP), clipped to 0-1",
    notes = "Minimum of the moisture function 0.25, as in the ORCHIDEE code per the SURFEX documentation."),
  ISBA_CC = list(model = "ISBA-CC", section = "ISBA-CTRIP, Rh (b), SURFEX eqs. 4.513-4.516", struct = "aGPP", tvar = "TS", psi = FALSE,
    fT = function(T) 2^((T - 30) / 10),
    fW = function(th, A) ifelse(th <= A$FC, pmax(0.05, pmin(1, quad_orc(clip01((th - A$WP) / (A$FC - A$WP))))),
                                pmax(0.5, 1 - 0.5 * clip01((th - A$FC) / (A$sat - A$FC)))),
    eq = "T_d = 2^((T - 30)/10); M_d = max(0.05, min(1, -1.1 theta_n^2 + 2.4 theta_n - 0.29)) for w <= w_fc; max(0.5, 1 - 0.5 theta_sat) above",
    wvar = "theta_n = (w - WP)/(FC - WP) clipped 0-1; theta_sat = (w - FC)/(sat - FC); switch at w = FC (Fig. 4.26)",
    notes = "Printed min/max reversed; corrected reading from the md file. Litter uses surface T and 1 cm moisture, SOM deep T and root-zone moisture; one lumped Rh pool with soil T and the 5 cm probe (P6 prompt). No cap on T_d (none printed for ISBA-CC)."),
  JSBACH_CBALANCE = list(model = "JSBACH 3.2 CBALANCE", section = "JSBACH, Rh, CBALANCE eqs. 6.39-6.40", struct = "q10fit", tvar = "TS", psi = FALSE,
    fT = function(T, Q10) Q10^(T / 10), fW = function(th, A) pmax(0.1, (pmin(1, th / A$sat) - 0.35) / 0.65),
    eq = "r = w^ x Q10^((T_soil - 0)/10); w^ = max(0.1, (w_rel - 0.35)/0.65), kappa = 1", wvar = "w_rel = theta/sat (clipped at 1)",
    notes = "Q10 not documented in the md file, so it is fitted (bounds 1 to exp(2), the vendored b4 range); logged. w_rel = W/W_max read as theta/saturation (most literal reading of 'relative water content'); logged. T_soil is printed as soil layer 3; the shallowest TS is used. Wood litter (no moisture) not included: one lumped pool."),
  IBIS = list(model = "IBIS", section = "IBIS, Rh (2.6b4 code, stats.f)", struct = "aGPP", tvar = "TS", psi = FALSE,
    fT = function(T) pmin(10, exp(344 * (1 / (288.16 - 227.13) - 1 / (pmax(T + 273.16, 237.13) - 227.13)))),
    fW = function(th, A) linn_doran(100 * pmin(1, th / A$sat)),
    comb = function(ft, fw) pmax(0.001, pmin(10, ft * fw)),
    eq = "f(T) = exp[344 (1/(288.16 - 227.13) - 1/(T - 227.13))], T in K, cap 10; Linn & Doran WFPS curve; combined max(0.001, min(10, f(T) f(W)))",
    wvar = "WFPS = 100 theta/sat (clipped at 100)", notes = "Lloyd-Taylor E0 344 K with the Linn and Doran WFPS curve (P6 prompt). Ice fraction 0."),
  LPJ_GUESS = list(model = "LPJ-GUESS", section = "LPJ-GUESS, Rh, eqs. C5-C7", struct = "aGPP", tvar = "TS", psi = FALSE,
    fT = guess_ft, fW = function(th, A) linn_doran(100 * pmin(1, th / A$sat)),
    eq = "f(T) = 0.0326 + 0.00351 T^1.652 - (T/41.748)^7.19; Linn & Doran WFPS curve", wvar = "sigma = 100 theta/theta_max, theta_max = sat (clipped at 100)",
    notes = "T < 0 C: T^1.652 is undefined for negative T and the md file does not say how negative T is handled; T is set to 0 (f = 0.0326). Above about 46 C the printed function is negative; it is floored at 0. Both logged. Texture factor f(S) is a site constant, absorbed into Rb."),
  CLM5 = list(model = "CLM5.0", section = "CLM5.0, Rh, eqs. 21.5-21.6", struct = "aGPP", tvar = "TS", psi = TRUE,
    fT = function(T) 1.5^((T - 25) / 10),
    fW = function(th, A) clm_fw(vg_psi_mpa(th, A$vg_alpha, A$vg_n, A$theta_r, A$theta_s), -2.5, -0.002),
    eq = "r_tsoil = 1.5^((T - 25)/10); r_water = log(Psi_min/Psi)/log(Psi_min/Psi_max), Psi_min -2.5 MPa, Psi_max -0.002 MPa",
    wvar = "Psi from the anchor van Genuchten curve (MPa)", notes = "Single level (no layer weights). Not run without a retention curve (A3; US-SRG, US-SRM)."),
  CLM45 = list(model = "CLM4.5 / ELM", section = "ELM (CLM4.5), Rh, eqs. 15.5-15.7", struct = "aGPP", tvar = "TS", psi = TRUE,
    fT = function(T) 1.5^((T - 25) / 10),
    fW = function(th, A) clm_fw(vg_psi_mpa(th, A$vg_alpha, A$vg_n, A$theta_r, A$theta_s), -10, A$psi_sat_mpa),
    eq = "r_tsoil = 1.5^((T - 25)/10); r_water as CLM5 with Psi_min -10 MPa, Psi_max = Psi_sat (eq. 15.7)",
    wvar = "Psi from the anchor van Genuchten curve; Psi_sat from eq. 15.7 with Table 1 sand and clay of the probe horizon",
    notes = "Psi_sat from the CLM4.5 pedotransfer (eq. 15.7) because the van Genuchten Psi at saturation is 0; logged."),
  CLASSIC = list(model = "CLASSIC (CTEM v2.0)", section = "CLASSIC, Rh, eqs. A31-A36", struct = "aGPP", tvar = "TS", psi = TRUE,
    fT = function(T) (1.44 + 0.56 * tanh(0.075 * (46 - T)))^((T - 15) / 10),
    fW = function(th, A) classic_fh(vg_psi_mpa(th, A$vg_alpha, A$vg_n, A$theta_r, A$theta_s), A$psi_sat_mpa),
    eq = "f15 = Q10^((T - 15)/10), Q10 = 1.44 + 0.56 tanh[0.075(46 - T)]; f(Psi)_H piecewise in log|Psi| (1 for 0.04-0.06 MPa, 0.2 above 100 MPa, 0.5 at saturation)",
    wvar = "|Psi| from the anchor van Genuchten curve; |Psi_sat| from CLM4.5 eq. 15.7",
    notes = "One lumped pool with the soil C (H) moisture function (it has the wet-end term; litter D has none) and soil T; logged. f15 by analogy with f25 (md file inference). |Psi_sat| is not given for CLASSIC; CLM4.5 eq. 15.7 is used; logged."),
  DALEC = list(model = "CARDAMOM / DALEC", section = "CARDAMOM / DALEC, Ra and Rh", struct = "dalec", tvar = "TA", psi = FALSE,
    fT = function(T, theta) exp(theta * T), fW = NULL,
    eq = "Reco = a x GPP + Rb x exp(theta x T) (Ra:GPP fraction; first-order Rh with exponential T, no moisture term)", wvar = "none",
    notes = "theta fitted (DALEC calibrates it); bounds 0-0.2 (vendored b4). The temperature variable is not documented; TA_F (air) is used, as DALEC is driven by meteorology; logged.")
)
P6_NOT_RUN <- data.frame(
  form = c("CORPSE", "ED2.2", "VISIT", "Yasso", "DLEM", "CoLM"),
  model = c("GFDL LM4.1 (CORPSE)", "ED2.2", "VISIT", "JSBACH 3.2 Yasso", "DLEM", "CoLM"),
  reason = c("Vmax(T) not given (Sulman et al. 2014); only the moisture function (theta/theta_sat)^3 (1 - theta/theta_sat)^2.5 is documented",
             "Double-logistic temperature and moisture functions: parameter values are in a supplement not in the md file",
             "Dry and aeration minima (WA0, AE0, KMAE) not given",
             "beta1, beta2, gamma and alpha_i values not documented (Tuomi et al.)",
             "Dry-branch condition misprinted and vwc_optmax undefined",
             "Site tests only (0.6 exp[0.119(T_g - 273.16)] or a constant); no moisture function"))

#' Half-hourly scalar for one form (fixed-shape forms), given T and theta vectors and anchors.
p6_hh_scalar <- function(f, T, th, A) {
  ft <- f$fT(T); fw <- if (is.null(f$fW)) 1 else f$fW(th, A)
  if (!is.null(f$comb)) f$comb(ft, fw) else ft * fw
}

# ---- Fitting ---------------------------------------------------------------------------------
#' Box-constrained least squares for <= 3 columns, by enumerating active sets (exact for convex LS).
p6_bls <- function(y, X, lower, upper) {
  p <- ncol(X); st <- as.matrix(expand.grid(rep(list(c("free", "lo", "hi")), p), stringsAsFactors = FALSE))
  best <- NULL
  for (i in seq_len(nrow(st))) {
    s <- st[i, ]
    if (any(s == "hi" & !is.finite(upper)) || any(s == "lo" & !is.finite(lower))) next
    b <- ifelse(s == "lo", lower, ifelse(s == "hi", upper, 0))
    fr <- which(s == "free")
    if (length(fr)) {
      r <- y - X[, -fr, drop = FALSE] %*% b[-fr]
      Xf <- X[, fr, drop = FALSE]; XtX <- crossprod(Xf)
      if (!all(is.finite(XtX)) || rcond(XtX) < 1e-13) next
      b[fr] <- solve(XtX, crossprod(Xf, r))
    }
    if (any(b < lower - 1e-12 | b > upper + 1e-12)) next
    rss <- sum((y - X %*% b)^2)
    if (is.null(best) || rss < best$rss - 1e-12 * max(1, best$rss)) best <- list(coef = b, rss = rss, state = s)
  }
  if (is.null(best)) stop("p6_bls: no feasible solution")
  best
}

#' Daily scalar for a fitted-shape form (DALEC theta or CBALANCE Q10) at parameter value phi.
p6_nl_scalar <- function(f, phi, hh, set) {
  v <- if (f$struct == "dalec") f$fT(hh$TA, phi) else hh[[paste0("fw_CBAL_", set)]] * f$fT(hh$TS, phi)
  ok <- is.finite(v)
  as.vector(rowsum(v[ok], hh$day[ok])) / as.vector(rowsum(rep(1, sum(ok)), hh$day[ok]))
}

#' Fit one form on a set of days. d: day table with y (Reco), gpp, S (fixed forms) and day index;
#' hh: half-hour table (nonlinear forms). Returns coefficients, SEs, at-bound flags and a
#' predictor function for any day indices.
p6_fit <- function(f, d, idx, hh = NULL, set = NULL) {
  y <- d$y[idx]; g <- d$gpp[idx]
  if (f$struct %in% c("whole", "aGPP")) {
    S <- d$S[idx]
    X <- if (f$struct == "whole") cbind(RE25 = S) else cbind(a = g, Rb = S)
    lo <- vapply(colnames(X), function(p) P6_BOUNDS[[p]][1], 0); up <- vapply(colnames(X), function(p) P6_BOUNDS[[p]][2], 0)
    b <- p6_bls(y, X, lo, up); co <- stats::setNames(as.vector(b$coef), colnames(X))
    fr <- b$state == "free"; se <- rep(NA_real_, length(co))
    k_free <- sum(fr)
    if (k_free && length(y) > k_free) { Xf <- X[, fr, drop = FALSE]; se[fr] <- sqrt(diag(b$rss / (length(y) - k_free) * solve(crossprod(Xf)))) }
    pred <- function(j) if (f$struct == "whole") co[["RE25"]] * d$S[j] else co[["a"]] * d$gpp[j] + co[["Rb"]] * d$S[j]
    return(list(coef = co, se = stats::setNames(se, names(co)), at_bound = names(co)[!fr], rss = b$rss, n = length(y), pred = pred))
  }
  # Nonlinear shape parameter phi (DALEC theta; CBALANCE Q10): profile least squares
  pn <- if (f$struct == "dalec") "theta" else "Q10"; bd <- P6_BOUNDS[[pn]]
  Sall <- function(phi) p6_nl_scalar(f, phi, hh, set)
  prof <- function(phi) { S <- Sall(phi)[idx]; p6_bls(y, cbind(a = g, Rb = S), c(0, 0), c(1, Inf))$rss }
  grid <- seq(bd[1], bd[2], length.out = 81); r <- vapply(grid, prof, 0); i <- which.min(r)
  lo_i <- grid[max(1, i - 1)]; hi_i <- grid[min(length(grid), i + 1)]
  op <- stats::optimize(prof, c(lo_i, hi_i), tol = 1e-9)
  phi <- if (op$objective <= r[i]) op$minimum else grid[i]
  Sv <- Sall(phi); b <- p6_bls(y, cbind(a = g, Rb = Sv[idx]), c(0, 0), c(1, Inf))
  co <- c(a = unname(b$coef[1]), Rb = unname(b$coef[2]), stats::setNames(phi, pn))
  ab <- c(c("a", "Rb")[b$state != "free"], if (abs(phi - bd[1]) < 1e-6 || abs(phi - bd[2]) < 1e-6) pn)
  # SEs from the Jacobian at the solution (free parameters only)
  h <- 1e-6 * max(1, abs(phi)); dS <- (Sall(phi + h)[idx] - Sall(phi - h)[idx]) / (2 * h)
  J <- cbind(a = g, Rb = Sv[idx], phi = co[["Rb"]] * dS); colnames(J)[3] <- pn
  fr <- !names(co) %in% ab; se <- rep(NA_real_, 3)
  if (sum(fr) && length(y) > sum(fr)) {
    M <- crossprod(J[, fr, drop = FALSE])
    if (rcond(M) > 1e-13) se[fr] <- sqrt(diag(b$rss / (length(y) - sum(fr)) * solve(M)))
  }
  pred <- function(j) co[["a"]] * d$gpp[j] + co[["Rb"]] * Sv[j]
  list(coef = co, se = stats::setNames(se, names(co)), at_bound = ab, rss = b$rss, n = length(y), pred = pred)
}

#' Number of fitted parameters of a form (one fit).
p6_k <- function(f) switch(f$struct, whole = 1L, aGPP = 2L, dalec = 3L, q10fit = 3L)
