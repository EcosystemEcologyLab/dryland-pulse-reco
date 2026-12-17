## VENDORED CODE. Do not edit; adapter code is in R/fsoil_adapter.R.
## Source repository: EcosystemEcologyLab/Fsoil_aridlands
## Tag:    analysis-freeze-2026-12-16
## Commit: e7e928457890c190fe351f8a2b468c7d27c99031
## Source path: R/00_setup.R
## Source git blob: efce358a738628eec3937940f640133529d6fe42
## Lines: whole file
## Provides: bounded nlsLM fit, 20-start multistart fit, Reco bounds and start ranges, form-(c) moisture term (Xr = max(H, 0.01)/H_ref), Reco formula and prediction, threshold grid and minimum n, metrics (RMSE, MAPE, NSE R2, MBE, least-squares AIC), at-bound flags, parameter rows with SEs
## Vendored by R/09_vendor_fsoil.R on 2026-12-17 02:22 UTC (Rule 13). The body below is byte-identical to the source; tests/test_vendor_integrity.R checks it.
## ---- END VENDOR HEADER: everything below this line is verbatim from the source ----
# 00_setup.R --------------------------------------------------------------

# Packages
pkgs <- c(
  "dplyr","tidyr","readr","lubridate","ggplot2","ggpubr","purrr","stringr",
  "minpack.lm","broom","scales","rlang"
)
invisible(lapply(pkgs, require, character.only = TRUE))

# Folders
dir.create("review/figures", recursive = TRUE, showWarnings = FALSE)
dir.create("out/derived", recursive = TRUE, showWarnings = FALSE)

# Plot theme
theme_set(
  theme_bw(base_size = 12) +
    theme(panel.grid = element_blank(),
          axis.ticks.length = unit(2, "pt"))
)

# Saver
save_plot <- function(p, filename, w=7, h=5, dpi=150) {
  ggsave(file.path("review/figures", filename), p, width = w, height = h, dpi = dpi, bg = "white")
}

# Safe bounded nlsLM
`%||%` <- function(a,b) if (is.null(a)) b else a
fit_nlsLM <- function(formula, data, start, lower=NULL, upper=NULL, ...) {
  nlsLM(formula, data = data, start = start,
        lower = lower %||% rep(-Inf, length(start)),
        upper = upper %||% rep( Inf, length(start)),
        control = nls.lm.control(maxiter = 1000), ...)
}

# Metrics
rmse <- function(obs, mod) sqrt(mean((obs - mod)^2, na.rm=TRUE))
mape <- function(obs, mod) mean(abs((mod - obs)/obs), na.rm=TRUE)*100
rsq  <- function(obs, mod) cor(obs, mod, use="complete.obs")^2   # squared correlation; not used for reported metrics
# Reported R^2 for every model (Reco and Rsoil): Nash-Sutcliffe form,
# 1 - SSE/SST over complete pairs. Can be negative when a model does worse
# than the observed mean; unlike cor^2 it penalises bias and wrong slope.
r2_nse <- function(obs, mod) {
  ok <- is.finite(obs) & is.finite(mod)
  if (sum(ok) < 2) return(NA_real_)
  1 - sum((obs[ok] - mod[ok])^2) / sum((obs[ok] - mean(obs[ok]))^2)
}
# Gaussian least-squares AIC (up to a constant): n*log(RSS/n) + 2k.
# n must be the number of residuals that produced RSS.
aic_ls <- function(rss, n, k) n * log(rss / n) + 2 * k
# TRUE for each estimate within 1e-6 (relative) of a finite bound. Infinite
# bounds (e.g. the uncapped GPP floor n) can never be hit.
at_bound_flags <- function(est, lower, upper) {
  hit <- function(b) is.finite(b) & abs(est - b) <= 1e-6 * pmax(1, abs(b))
  hit(lower) | hit(upper)
}

# Multi-start bounded nlsLM: nstart random starts from draw_start() (clipped to
# the bounds); returns the fit with the lowest RSS. Used for the Reco fits in 07
# and 07b (PI decision 2026-12-15), with the same start ranges as script 30.
fit_nlsLM_multistart <- function(formula, data, draw_start, lower, upper,
                                 nstart = 20, seed = 1) {
  set.seed(seed)
  best <- NULL; best_rss <- Inf
  for (i in seq_len(nstart)) {
    st <- draw_start()
    st <- pmin(pmax(st, lower[names(st)]), upper[names(st)])
    f  <- try(fit_nlsLM(formula, data, start = st,
                        lower = lower[names(st)], upper = upper[names(st)]), silent = TRUE)
    if (inherits(f, "try-error")) next
    rss <- sum(residuals(f)^2)
    if (is.finite(rss) && rss < best_rss) { best <- f; best_rss <- rss }
  }
  if (is.null(best)) stop("fit_nlsLM_multistart: all ", nstart, " starts failed")
  best
}

# Reco model (CLAUDE.md, PI decisions 2026-12-15): moisture form (c), monotonic, on
# the two-probe soil-moisture index H (D1; built in 01_read_eddy.R):
#   R = Fref * ((GPP/GPPmax + n)/(1 + n)) * Xr^a * exp(b4*T),  Xr = max(H, 0.01)/H_ref
# H_ref = median H over 2013-2020 (out/derived/reco_moisture_index_scaling.csv).
# a in [0, 3] (a = 0: no moisture effect; Fref is the rate at H = H_ref);
# n >= 1e-4 with no upper bound. Bounds and start ranges as in script 30.
# The data passed to reco_formula / reco_predict carry the ratio Xr; any other
# moisture series can be used by setting Xr (e.g. SWC/0.10 for the old SWC5 form).
RECO_LOWER <- c(Fref = 0,  a = 0, b4 = 0,   n = 1e-4)
RECO_UPPER <- c(Fref = 10, a = 3, b4 = 0.2, n = Inf)
reco_draw_start <- function() c(Fref = runif(1, 0.2, 2), a = runif(1, 0, 2),
                                b4 = runif(1, 0.005, 0.08), n = runif(1, 0.01, 0.8))
RECO_H_FLOOR <- 0.01
reco_moisture_ratio <- function(H, H_ref) pmax(H, RECO_H_FLOOR) / H_ref
reco_formula <- meanRECO ~ Fref * ((GPP / GPPmax + n) / (1 + n)) * Xr^a * exp(b4 * T)
reco_predict <- function(co, d) {
  pmax(with(d, co[["Fref"]] * ((GPP / GPPmax + co[["n"]]) / (1 + co[["n"]])) *
              Xr^co[["a"]] * exp(co[["b4"]] * T)), 0)
}
# Reco threshold (Rule 2, PI decisions 2026-12-15): cutoff on H chosen from this
# grid by the lowest training RMSE of the below/above switch, as for Rsoil in 14;
# each side needs at least RECO_THR_MIN_N days.
RECO_THR_GRID  <- seq(0.05, 0.95, by = 0.01)
RECO_THR_MIN_N <- 20

# One-row summary of an nlsLM fit: estimates, standard errors, n_obs, RSS, AIC
# and the names of any parameters sitting on a bound (within 1e-6 relative).
# SEs of parameters at a bound are not meaningful and should not be quoted.
fit_params_row <- function(fit, model, lower, upper) {
  co  <- summary(fit)$coefficients
  est <- co[, "Estimate"]; se <- co[, "Std. Error"]
  at  <- names(est)[at_bound_flags(est, lower[names(est)], upper[names(est)])]
  r <- residuals(fit)
  row <- tibble(model = model, n_obs = length(r))
  for (nm in names(est)) {
    row[[nm]] <- unname(est[nm]); row[[paste0(nm, "_se")]] <- unname(se[nm])
  }
  row$RSS <- sum(r^2)
  row$AIC <- aic_ls(sum(r^2), length(r), length(est))
  row$at_bound <- if (length(at)) paste(at, collapse = ";") else ""
  row$bounds <- paste(sprintf("%s[%g,%g]", names(est), lower[names(est)], upper[names(est)]), collapse = " ")
  row
}
# Mean bias error: mean(predicted - observed); positive = model overestimates
mbe  <- function(obs, mod) mean(mod - obs, na.rm=TRUE)



# --- search helpers ------------------------------------------------------

# Grep a directory of scripts for lines that (likely) create/assign a target object
search_assignments <- function(targets, dir = "R") {
  stopifnot(dir.exists(dir))
  files <- list.files(dir, pattern = "\\.[Rr]$", full.names = TRUE)
  if (!length(files)) stop("No R scripts found in: ", dir)
  
  assign_patterns <- function(t) {
    # assignment patterns (left-hand side)
    c(
      sprintf("(^|\\s)%s\\s*<-", t),                  # name <-
      sprintf("(^|\\s)%s\\s*=\\s*[^=]", t),           # name = (not ==)
      sprintf("assign\\s*\\(\\s*['\"]%s['\"]", t),    # assign("name", ...)
      sprintf("mutate\\s*\\([^)]*\\b%s\\s*=", t)      # mutate(..., name = ...)
    )
  }
  
  use_patterns <- function(t) {
    # generic uses (read joins, selects, filters) — for context
    c(
      sprintf("\\b%s\\b", t),
      sprintf("select\\s*\\([^)]*\\b%s\\b", t),
      sprintf("left_join\\s*\\([^)]*\\b%s\\b", t),
      sprintf("right_join\\s*\\([^)]*\\b%s\\b", t),
      sprintf("inner_join\\s*\\([^)]*\\b%s\\b", t),
      sprintf("filter\\s*\\([^)]*\\b%s\\b", t)
    )
  }
  
  results <- list()
  
  for (t in targets) {
    pats <- c(assign_patterns(t), use_patterns(t))
    hits <- list()
    
    for (f in files) {
      lines <- readLines(f, warn = FALSE)
      matched <- integer()
      which_lines <- integer()
      
      for (p in unique(pats)) {
        w <- grep(p, lines, perl = TRUE)
        if (length(w)) {
          which_lines <- unique(c(which_lines, w))
        }
      }
      
      if (length(which_lines)) {
        hits[[basename(f)]] <- data.frame(
          file = basename(f),
          line = which_lines,
          text = lines[which_lines],
          stringsAsFactors = FALSE
        )
      }
    }
    
    results[[t]] <- if (length(hits)) {
      do.call(rbind, hits[order(names(hits))])
    } else {
      data.frame(file = character(), line = integer(), text = character())
    }
  }
  
  results
}

# Pretty-print the results for quick scanning
print_assignment_hits <- function(hitlist) {
  for (nm in names(hitlist)) {
    cat("\n==== ", nm, " ====\n", sep = "")
    df <- hitlist[[nm]]
    if (!nrow(df)) {
      cat("  (no matches)\n")
    } else {
      df <- df[order(df$file, df$line), ]
      apply(df, 1, function(r) {
        cat(sprintf("  %s:%d  %s\n", r["file"], as.integer(r["line"]), r["text"]))
      })
    }
  }
  invisible(hitlist)
}

