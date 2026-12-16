# next_steps.md

Updated 2026-12-16 (end of P1). Read this and the newest SESSION_LOG entry at the start of every
session.

## Before P2 (PI)

1. **Add the plan.** Put `dryland-pulse-reco-plan.md` in `docs/plan.md`, then copy its nine
   "PI decisions, 16 December 2026" into CLAUDE.md as Scientific Rules 1–9 (reserved; the plan was
   missing at P1).
2. **Answer the unknown log** (`logs/unknown_log.csv`):
   - US-Whs has no NEE_VUT: decide whether to use VUT or CUT.
   - US-Vcm has no DT partitioning.
   - The Litvak sites have no soil data.
   - US-CMW has deep SWC only.
   - US-LS2 was processed with ONEFlux 1.3.6-rc.
   - US-Wkg data run to 2025; confirm the 2024 end.
3. **Shuttle version pin.** `FLUXNET_SHUTTLE_VERSION` is `0.3.7.post0+dirty` (the annual repo's value),
   but the tag-0.3.7 build reports `0.3.7`, so every run warns. Keep the pin or change it to `0.3.7`.

## P2 (QA/QC), not started

- Data are in `data/extracted/` (13 sites, HH + DD, FLUXNET-1F v1.3_r1).
- Rule 15: measured soil moisture on `SWC_F_MDS_n_QC == 0` half-hours only.

## P3 (Kendall bridge test), not started

- Vendor model code from Fsoil tag `analysis-freeze-2026-12-16` (Rule 13) with a reproduction test.
