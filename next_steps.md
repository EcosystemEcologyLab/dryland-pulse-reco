# next_steps.md

Updated 2026-12-16 (end of P2). Read this and the newest SESSION_LOG entry at the start of every
session.

## Before P2 (PI)

1. **Plan.** Done in the P1 addendum: `docs/plan.md`, with Rules 1–9 in CLAUDE.md.
2. **Answer the open unknown-log items** (`logs/unknown_log.csv`). US-Whs, US-Vcm and the US-Wkg
   2025 end are answered by Rules 7, 9, 8 and 12. Still open:
   - The Litvak sites have no soil data.
   - US-CMW has deep SWC only.
   - US-LS2 was processed with ONEFlux 1.3.6-rc.
   - Rule 6 vs Rule 11: are the Fsoil SWC corrections at US-Wkg approved corrections or regime
     splits?
3. **Shuttle version pin.** `FLUXNET_SHUTTLE_VERSION` is `0.3.7.post0+dirty` (the annual repo's value),
   but the tag-0.3.7 build reports `0.3.7`, so every run warns. Keep the pin or change it to `0.3.7`.

## P2 (QA/QC), done 2026-12-16

- Report: `out/P2_qaqc/README.md`. Daily driver files: `data/processed/drivers_<SITE>.csv`
  (gitignored; rebuild with `Rscript R/03_hh_qa.R` … `R/07_drivers.R`).
- PI questions from P2 (`logs/unknown_log.csv`):
  - floor steps at US-Wkg (tower 2016→2017, MET 2006→2007) and US-Whs (tower 2019→2020);
  - the US-SRG temperature driver for 2016–2025 (no measured 4 or 8 cm days);
  - DD vs HH differences for GPP at most sites, and for RECO at US-CMW, US-Mpj, US-Wjs and
    US-LS1.

## P3 (Kendall bridge test), not started

- `H_frozen` (US-Wkg, Fsoil 2013–2020 scaling) is in `drivers_US-Wkg.csv` and matches Fsoil `meanH`.

- Vendor model code from Fsoil tag `analysis-freeze-2026-12-16` (Rule 13) with a reproduction test.
