# next_steps.md

Updated 2026-12-16 (end of P1 and the plan addendum). Read this and the newest SESSION_LOG entry at the start of every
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

## P2 (QA/QC), not started

- Data are in `data/extracted/` (13 sites, HH + DD, FLUXNET-1F v1.3_r1).
- Rule 15: measured soil moisture on `SWC_F_MDS_n_QC == 0` half-hours only.

## P3 (Kendall bridge test), not started

- Vendor model code from Fsoil tag `analysis-freeze-2026-12-16` (Rule 13) with a reproduction test.
