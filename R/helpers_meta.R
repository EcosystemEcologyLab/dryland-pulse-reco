## R/helpers_meta.R — provenance helpers (sourced by numbered scripts).
## Writes a .meta.json beside each output (SCIENCE_PRINCIPLES_PIPELINES.md,
## "Output metadata"): run_datetime_utc, pipeline_version, input_sources,
## r_session_info, notes.

git_commit <- function() {
  h <- tryCatch(system("git rev-parse HEAD", intern = TRUE), error = function(e) NA_character_)
  dirty <- tryCatch(length(system("git status --porcelain --untracked-files=no", intern = TRUE)) > 0,
                    error = function(e) NA)
  list(commit = h, tracked_files_modified_at_run = dirty)
}

write_meta <- function(output_path, script, input_sources, notes = "",
                       session_info_path, run_time = Sys.time(), extra = list()) {
  g <- git_commit()
  meta <- c(list(
    output = output_path,
    run_datetime_utc = format(run_time, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    pipeline_version = g$commit,
    tracked_files_modified_at_run = g$tracked_files_modified_at_run,
    script = script,
    input_sources = input_sources,
    r_session_info = session_info_path,
    notes = notes
  ), extra)
  jsonlite::write_json(meta, paste0(tools::file_path_sans_ext(output_path), ".meta.json"),
                       auto_unbox = TRUE, pretty = TRUE, null = "null")
}

write_session_info <- function(path) {
  writeLines(c(utils::capture.output(utils::sessionInfo()), "",
               paste("RETICULATE_PYTHON:", Sys.getenv("RETICULATE_PYTHON"))), path)
  invisible(path)
}
