# next_steps.md

Updated 2026-12-17 UTC (end of P4). Read this and the newest SESSION_LOG entry at the start of every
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

## P3 (Kendall bridge test): done 2026-12-17 UTC; awaiting PI review

- **Report:** `out/P3_bridge/README.md`.
- **Gate:** the PI accepted the Fsoil `out/derived` files and the on-disk `years_sum1_DM.csv` by
  its sha256; the unknown-log entry is ANSWERED.
- **Vendored code:** `R/vendor/` (6 files, byte-identical to tag `analysis-freeze-2026-12-16`),
  adapter `R/fsoil_adapter.R`, tests `tests/test_vendor_integrity.R` and
  `tests/test_bridge_step1.R`.
- **Step 1:** PASS, largest difference 0.
- **Driver checks, US-Wkg 2013–2020:** every compared day within tolerance; rain identical; `P_F`
  pulse labels identical to the frozen ones.
- **RECO and GPP:** FLUXNET NT VUT RECO is +2.3% overall against the site values (summer +8.6%,
  winter −10%). GPP is −9.9% (winter −38%).
- **Bridge, all against step 1:**
  - **2a (FLUXNET RECO):** every model worse, RMSE +0.02 to +0.03. The threshold fold cutoffs
    become unstable (0.10, 0.12, 0.23 in three folds).
  - **2b (plus FLUXNET GPP):** every model better than step 1. P-NP CV RMSE 0.2959 (step 1
    0.3080); threshold 0.3082 (0.3180); Mean 0.3128 (0.3138).
  - **3 (plus FLUXNET temperature and rain):** equal to 2b to within 1e-7 in RMSE.
  - **Parameters:** none at a bound.
- **For the PI:**
  - review the bridge results;
  - the choices in section 8 of the report (H frozen `meanH`; the 2012-12-31 row dropped; the
    switch AIC convention; SWC15 built for the check; the H tolerance).

## P4 (model fits): done 2026-12-17 UTC; awaiting PI review

- **Reports:** `out/P4_fits/README.md` (each variant vs the primary, the checks, the choices) and
  `out/P4_fits/<analysis>/README.md` for `primary`, `a_cut`, `b_dt`, `c_measured` and `d_era`.
- **Rerun:**
  - `Rscript R/12_p4_fits.R <analysis>` then `Rscript R/13_p4_reports.R <analysis>`;
  - `Rscript R/13_p4_reports.R compare`;
  - `Rscript R/14_p4_check_wkg.R`.
- **PI decisions:**
  - **The required check:** it fails as specified, because the inputs differ from P3 step 3; the
    diagnostic run on the step 3 inputs is exact. Accept the diagnostic, or define the check
    differently.
  - **Parameters at a bound:** US-LS1 threshold Above, a = 0 (every analysis). Variant (b) adds US-SRM P-NP NonPulse a and US-Whs P-NP NonPulse and threshold Below a.
  - **Site-years with no fitted days:** US-Whs 2007, 2008, 2017 (no `RECO_NT_CUT`); US-Ses 2022;
    US-SRM 2017–2018.
  - **Rule 4:** whether ERA5-filled rain can be kept. Variant (c) is in `c_measured/`: Vcm and Vcp
    lose 1,308 and 853 pulse days.
  - **The six P4 choices** (README).
- **Not started:** P5.
