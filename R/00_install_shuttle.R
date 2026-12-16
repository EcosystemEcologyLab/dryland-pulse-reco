## R/00_install_shuttle.R — install fluxnet-shuttle into this repo's own virtualenv
## (.venv-fluxnet-shuttle/, gitignored). Run once from the project root:
##   Rscript R/00_install_shuttle.R
## The shuttle is installed from git tag FLUXNET_SHUTTLE_GIT_REF (0.3.7), the
## release pinned in fluxnet-annual-2026 R/pipeline_config.R. Other projects'
## virtualenvs (e.g. ~/.virtualenvs/fluxnet) are never used or changed.

source("config/pipeline_config.R")
suppressMessages(library(fluxnet))

exe <- file.path(FLUXNET_SHUTTLE_VENV, "bin", "fluxnet-shuttle")
if (file.exists(exe)) {
  message("fluxnet-shuttle already installed: ",
          system2(exe, "--version", stdout = TRUE, stderr = FALSE)[1])
} else {
  exe <- flux_install_shuttle(venv = FLUXNET_SHUTTLE_VENV,
                              shuttle_version = FLUXNET_SHUTTLE_GIT_REF)
  message("Installed: ", system2(exe, "--version", stdout = TRUE, stderr = FALSE)[1])
}
message("Script 00 complete.")
