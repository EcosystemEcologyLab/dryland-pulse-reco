## R/09_vendor_fsoil.R — Rule 13: vendor the Fsoil Reco model code into R/vendor/.
##
## Reads Fsoil_aridlands only through `git show <tag>:<path>` (no checkout; CLAUDE.md R1)
## and writes each file to R/vendor/ as: a comment header (tag, commit, source path, git
## blob, line range), a sentinel line, then the source text byte for byte. No logic is
## changed. tests/test_vendor_integrity.R checks every body against the tag again.
## Adapter code (input redirection, output capture) is in R/fsoil_adapter.R, not here.
##
## Run from the project root:  Rscript R/09_vendor_fsoil.R
## Outputs: R/vendor/*.R, R/vendor/README.md (code; tracked)

source("config/pipeline_config.R")
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))

FSOIL <- path.expand("~/Research/R/Fsoil_aridlands")
TAG <- "analysis-freeze-2026-12-16"
SENTINEL <- "## ---- END VENDOR HEADER: everything below this line is verbatim from the source ----"
fgit <- function(...) system2("git", c("-C", shQuote(FSOIL), ...), stdout = TRUE, stderr = FALSE)
tag_commit <- fgit("rev-parse", paste0(TAG, "^{commit}"))
stopifnot(identical(tag_commit, "e7e928457890c190fe351f8a2b468c7d27c99031"))

# source path, vendored file, line range (NA = whole file), what it provides
VENDOR <- data.frame(stringsAsFactors = FALSE,
  src = c("R/00_setup.R", "R/02_define_pulses.R", "R/07_threshold15_RECO.R", "R/07b_pnp_RECO.R",
          "R/19_pulse_share_by_season.R", "R/116_Fig9_model_pulse_contribution.R"),
  dst = c("fsoil_00_setup.R", "fsoil_02_define_pulses.R", "fsoil_07_threshold15_RECO.R", "fsoil_07b_pnp_RECO.R",
          "fsoil_19_pulse_share_by_season.R", "fsoil_116_pulse_fracs_excerpt.R"),
  from = c(NA, NA, NA, NA, NA, 27L), to = c(NA, NA, NA, NA, NA, 72L),
  provides = c(
    "bounded nlsLM fit, 20-start multistart fit, Reco bounds and start ranges, form-(c) moisture term (Xr = max(H, 0.01)/H_ref), Reco formula and prediction, threshold grid and minimum n, metrics (RMSE, MAPE, NSE R2, MBE, least-squares AIC), at-bound flags, parameter rows with SEs",
    "rainfall-event pulse windows (max_pulse_duration from daily rain sum_R)",
    "Mean model and moisture-threshold switch on H; cutoff selection by training RMSE; nested leave-one-year-out CV; LOYO CV of the Mean model; metrics and parameters",
    "rainfall-event P-NP switch; LOYO CV of P-NP and Mean; metrics and parameters",
    "observed pulse share of Reco by year and season, pooled with a year-block bootstrap, timing decomposition",
    "observed and model-predicted annual pulse share of Reco (compute_fracs, obs_fracs); excerpt only, the figure code is not vendored"))

dir.create("R/vendor", showWarnings = FALSE)
for (i in seq_len(nrow(VENDOR))) {
  v <- VENDOR[i, ]
  blob <- fgit("rev-parse", paste0(TAG, ":", v$src))
  # read the blob as raw bytes so the body is byte-identical (no newline or encoding changes)
  tmp <- tempfile()
  status <- system2("git", c("-C", shQuote(FSOIL), "show", shQuote(paste0(TAG, ":", v$src))), stdout = tmp)
  stopifnot(status == 0)
  raw <- readBin(tmp, "raw", file.size(tmp))
  if (!is.na(v$from)) {
    nl <- which(raw == as.raw(10L))
    start <- if (v$from == 1) 1L else nl[v$from - 1] + 1L
    raw <- raw[start:nl[v$to]]
  }
  header <- c(
    paste0("## VENDORED CODE. Do not edit; adapter code is in R/fsoil_adapter.R."),
    paste0("## Source repository: EcosystemEcologyLab/Fsoil_aridlands"),
    paste0("## Tag:    ", TAG),
    paste0("## Commit: ", tag_commit),
    paste0("## Source path: ", v$src),
    paste0("## Source git blob: ", blob),
    paste0("## Lines: ", if (is.na(v$from)) "whole file" else paste0(v$from, "-", v$to, " (excerpt)")),
    paste0("## Provides: ", v$provides),
    paste0("## Vendored by R/09_vendor_fsoil.R on ", format(Sys.time(), "%Y-%m-%d %H:%M UTC", tz = "UTC"),
           " (Rule 13). The body below is byte-identical to the source; tests/test_vendor_integrity.R checks it."),
    SENTINEL)
  con <- file(file.path("R/vendor", v$dst), "wb")
  writeBin(charToRaw(paste0(paste(header, collapse = "\n"), "\n")), con)
  writeBin(raw, con)
  close(con)
  message("vendored ", v$src, " -> R/vendor/", v$dst, " (", length(raw), " bytes)")
}

readme <- c("# R/vendor: Fsoil Reco model code (Rule 13)", "",
  paste0("Copied by `R/09_vendor_fsoil.R` from Fsoil_aridlands tag `", TAG, "` (commit `", tag_commit, "`), ",
         "read only through `git show`. Each file has a comment header, then a sentinel line, then the source text byte for byte. ",
         "No logic was changed. `tests/test_vendor_integrity.R` checks every body against the tag."), "",
  "Adapter code is kept apart, in `R/fsoil_adapter.R`. It runs a vendored script in its own environment, where:",
  "- `source()` of `00_setup.R` loads the vendored copy;",
  "- `read_csv()` of an `out/derived/` path reads a mapped input file;",
  "- `write_csv()` and `writeLines()` to a path are captured in memory, not written;",
  "- `ggsave()` and `dir.create()` do nothing.",
  "",
  "| Vendored file | Source path | Lines | Provides |", "|---|---|---|---|",
  sprintf("| `%s` | `%s` | %s | %s |", VENDOR$dst, VENDOR$src,
          ifelse(is.na(VENDOR$from), "whole file", paste0(VENDOR$from, "-", VENDOR$to)), VENDOR$provides))
writeLines(readme, "R/vendor/README.md")
message("Script 09 complete: ", nrow(VENDOR), " files vendored at ", TAG, ".")
