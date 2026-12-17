## R/08_fsoil_provenance.R — P3 step 1 gate: were Fsoil's out/derived/ files produced at
## the commit of tag analysis-freeze-2026-12-16?
##
## Reads Fsoil_aridlands through read-only git commands only (rev-parse, ls-tree, show,
## diff; no checkout, no status), per CLAUDE.md R1. The one file read from the Fsoil
## working tree is out/derived/years_sum1_DM.csv, which is gitignored there (so absent from
## the tag's tree); only its size and sha256 are recorded, never its values.
##
## Run from the project root:  Rscript R/08_fsoil_provenance.R
## Outputs: out/P3_bridge/fsoil_provenance_check.csv   (one row per out/derived file)
##          out/P3_bridge/fsoil_reco_code_diff.csv     (Reco-chain scripts: changed since the
##                                                      producing commit?)
##          out/P3_bridge/session_info_08.txt, each with a .meta.json
##          logs/unknown_log.csv (one row when the gate fails)

source("config/pipeline_config.R")
source("R/helpers_meta.R")
source("R/helpers_p2.R")
invisible(suppressWarnings(check_pipeline_config(require_credentials = FALSE)))
run_time <- Sys.time()
SCRIPT <- "R/08_fsoil_provenance.R"
P3_OUT_DIR <- file.path(PROJECT_ROOT, "out", "P3_bridge")
dir.create(P3_OUT_DIR, recursive = TRUE, showWarnings = FALSE)

FSOIL <- path.expand("~/Research/R/Fsoil_aridlands")
TAG <- "analysis-freeze-2026-12-16"
fgit <- function(...) system2("git", c("-C", shQuote(FSOIL), ...), stdout = TRUE, stderr = FALSE)

tag_commit <- fgit("rev-parse", paste0(TAG, "^{commit}"))
tree <- fgit("ls-tree", "-r", "--name-only", TAG, "--", "out/derived")
data_files <- tree[!grepl("\\.meta\\.json$", tree)]

# Fsoil's own reproduction check at the tag (rerun at 847ead4; byte-for-byte comparison)
rc <- utils::read.csv(text = fgit("show", paste0(TAG, ":review/reproduction_check_2026-12-16.csv")), stringsAsFactors = FALSE)
rc_meta <- jsonlite::fromJSON(paste(fgit("show", paste0(TAG, ":review/reproduction_check_2026-12-16.csv.meta.json")), collapse = "\n"))

short <- function(h) if (is.null(h) || is.na(h)) NA_character_ else substr(h, 1, 7)
all_files <- union(data_files, "out/derived/years_sum1_DM.csv")
rows <- lapply(all_files, function(f) {
  in_tree <- f %in% tree
  m <- if (paste0(f, ".meta.json") %in% tree)
    jsonlite::fromJSON(paste(fgit("show", paste0(TAG, ":", f, ".meta.json")), collapse = "\n")) else NULL
  prod_commit <- if (is.null(m)) NA_character_ else if (!is.null(m$commit)) m$commit else m$code_commit
  full <- if (is.na(prod_commit)) NA_character_ else fgit("rev-parse", paste0(prod_commit, "^{commit}"))
  disk <- file.path(FSOIL, f)
  data.frame(file = f, tracked_at_tag = in_tree, has_meta_json = !is.null(m),
             meta_script = if (is.null(m)) NA else m$script,
             meta_run_time = if (is.null(m)) NA else m$run_time,
             meta_commit = short(prod_commit),
             produced_at_tag_commit = if (is.na(full)) NA else identical(full, tag_commit),
             in_reproduction_check = f %in% rc$file,
             reproduction_identical = if (f %in% rc$file) rc$identical[rc$file == f][1] else NA,
             disk_bytes = if (!in_tree && file.exists(disk)) file.size(disk) else NA,
             disk_sha256 = if (!in_tree && file.exists(disk)) unname(tools::sha256sum(disk)) else NA,
             stringsAsFactors = FALSE)
})
prov <- bind_rows(rows)

# Reco-chain scripts: changed between each producing commit and the tag?
reco_chain <- c("R/00_setup.R", "R/01_read_eddy.R", "R/02_define_pulses.R", "R/07_threshold15_RECO.R",
                "R/07b_pnp_RECO.R", "R/19_pulse_share_by_season.R", "R/run_all.R")
from <- unique(c(stats::na.omit(prov$meta_commit), substr(rc_meta$commit, 1, 7)))
code <- bind_rows(lapply(from, function(c0) bind_rows(lapply(reco_chain, function(s) {
  d <- fgit("diff", "--numstat", c0, TAG, "--", s)
  body <- fgit("diff", "-U0", c0, TAG, "--", s)
  changed <- grep("^[+-][^+-]", body, value = TRUE)
  data.frame(from_commit = c0, to = paste0(TAG, " (", substr(tag_commit, 1, 7), ")"), script = s,
             changed = length(d) > 0, lines_changed = length(changed),
             comment_only = if (length(changed)) all(grepl("^[+-]\\s*#", changed)) else NA)
}))))

f1 <- file.path(P3_OUT_DIR, "fsoil_provenance_check.csv"); readr::write_csv(prov, f1, na = "")
f2 <- file.path(P3_OUT_DIR, "fsoil_reco_code_diff.csv"); readr::write_csv(code, f2, na = "")
si <- write_session_info(file.path(P3_OUT_DIR, "session_info_08.txt"))

tracked <- prov[prov$tracked_at_tag & prov$has_meta_json, ]
gate_pass <- nrow(tracked) > 0 && all(tracked$produced_at_tag_commit %in% TRUE) &&
  all(prov$has_meta_json | !prov$tracked_at_tag)
if (!gate_pass) {
  log_unknowns(data.frame(date = format(Sys.Date()), site = "US-Wkg", item = "Fsoil out/derived provenance (P3 step 1 gate)",
    question = paste0("Tag ", TAG, " is commit ", substr(tag_commit, 1, 7), ", but the out/derived .meta.json files at the tag name commit(s) ",
      paste(sort(unique(stats::na.omit(tracked$meta_commit))), collapse = ", "), ", not the tag commit; out/derived/years_sum1_DM.csv is gitignored in Fsoil (not in the tag's tree, no .meta.json). ",
      "Fsoil's reproduction check at the tag (rerun at ", substr(rc_meta$commit, 1, 7), ") found ", sum(rc$identical), " of ", nrow(rc),
      " outputs byte-identical, including years_sum1_DM.csv, the 07/07b outputs and the R/19 pulse-share tables. From 96834a4 to the tag the Reco-chain scripts (00, 01, 02, 07, 07b, 19) are unchanged and run_all.R differs in comments only; ",
      "the R/19 files name 70688e6 (2026-12-14), after which 00, 01, 07 and 07b changed, but their reproduction at 847ead4 was identical (fsoil_reco_code_diff.csv). ",
      "P3 stopped at the gate. Accept these files as the frozen outputs of the tag (and the on-disk years_sum1_DM.csv, sha256 recorded) and rerun P3 steps 1-4?"),
    script = SCRIPT), SCRIPT)
} else log_unknowns(data.frame(date = character(0), site = character(0), item = character(0), question = character(0), script = character(0)), SCRIPT)

nt <- paste0("Provenance metadata only; no data values. Fsoil read via git rev-parse/ls-tree/show/diff at tag ", TAG, " (", tag_commit,
             "); years_sum1_DM.csv (gitignored in Fsoil) only hashed from the Fsoil working tree. Gate ", if (gate_pass) "PASSED" else "FAILED", ".")
inp <- list(fsoil_repo = "~/Research/R/Fsoil_aridlands (read-only, R1)", fsoil_tag = TAG, fsoil_tag_commit = tag_commit,
            fsoil_reproduction_check = paste0("review/reproduction_check_2026-12-16.csv at ", TAG))
for (p in c(f1, f2, si)) write_meta(rel(p), SCRIPT, inp, nt, "out/P3_bridge/session_info_08.txt", run_time)
message("Script 08 complete: gate ", if (gate_pass) "PASSED" else "FAILED", "; ", nrow(prov), " files checked.")
