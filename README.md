# dryland-pulse-reco

Rain-pulse and non-pulse ecosystem respiration (Reco) across south-western US dryland
FLUXNET sites, extending the Kendall (US-Wkg) analysis of `Fsoil_aridlands` (frozen at tag
`analysis-freeze-2026-12-16`).

**PI:** David J.P. Moore, University of Arizona · **Organisation:** EcosystemEcologyLab

Rules for this project, including the Scientific Rules, are in [CLAUDE.md](CLAUDE.md). Lab
standards: [SCIENCE_PRINCIPLES.md](SCIENCE_PRINCIPLES.md) and
[SCIENCE_PRINCIPLES_PIPELINES.md](SCIENCE_PRINCIPLES_PIPELINES.md) (lab-principles commit
`e5d5095`). Session record: [SESSION_LOG.md](SESSION_LOG.md).

## Status

- **P1 (2026-12-16):** repository set up; FLUXNET HH/HR and DD data retrieved for 13 sites.
  Report: [out/P1_retrieval/README.md](out/P1_retrieval/README.md).
- P2 (QA/QC) and P3 (Kendall bridge test): not started.

## Setup

```bash
git clone git@github.com:EcosystemEcologyLab/dryland-pulse-reco.git
cd dryland-pulse-reco
Rscript -e 'renv::restore()'
Rscript R/00_install_shuttle.R     # fluxnet-shuttle 0.3.7 into .venv-fluxnet-shuttle/
Rscript R/01_retrieve.R            # needs AMERIFLUX_USER_NAME and AMERIFLUX_USER_EMAIL
Rscript R/02_inventory.R           # P1 report tables
```

Credentials come from the environment (`AMERIFLUX_USER_NAME`, `AMERIFLUX_USER_EMAIL`,
`AMERIFLUX_INTENDED_USE`), for example in `~/.Renviron`. Never commit them.

The Kendall met-station file is not in the repository: see
[data/external/README.md](data/external/README.md).

## Data

No data are committed. FLUXNET products are downloaded to `data/raw/` and extracted to
`data/extracted/`; both are gitignored. Data are used under the FLUXNET data policy
(https://fluxnet.org/data/data-policy/); cite each site by the DOI in
`config/site_manifest.csv`.
