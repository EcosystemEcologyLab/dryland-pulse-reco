# data/external/: external data not committed to git

> Copied on 2026-12-16 from `Fsoil_aridlands` (`data/external/README.md`, commit `e7e9284`, tag
> `analysis-freeze-2026-12-16`). The scripts it names (`R/01_read_eddy.R`, `R/run_all.R`) are
> Fsoil scripts; in this repo the file sits at the same path, `data/external/met_station/metsoilmoistureWkg.xlsx`.

Everything in this folder is gitignored except this README. **Never commit the data files**,
or any file that holds their values (for example `out/derived/years_sum1_DM.csv` and
`out/derived/USWkg12_20_summary.csv`, which carry the met-station series).

## Met-station 5 cm soil moisture (Kendall)

- **What it is:** soil moisture from the USDA-ARS Southwest Watershed Research Center (SWRC)
  meteorological station at Kendall, Walnut Gulch Experimental Watershed (the US-Wkg site).
  It is one Excel sheet with no header row and five columns: year, day of year, decimal year,
  volumetric soil moisture at 5 cm, and volumetric soil moisture at 15 cm (both as fractions).
  The day-of-year stamps are the ends of the sub-daily measurement intervals.
- **Source:** provided by Russ Scott, USDA-ARS SWRC, Tucson, for this analysis.
- **Use:** `R/01_read_eddy.R` reads the 5 cm column. It is one of the two probes in the Reco
  soil-moisture index H (CLAUDE.md Rule 19), so `run_all.R` stops without it.
- **Where it goes:** `data/external/met_station/metsoilmoistureWkg.xlsx`. Keep the folder
  and file name exactly; `R/01_read_eddy.R` and `R/run_all.R` look for this path.
- **How to get it:** collaborators get the file from Dave Moore (University of Arizona).
  Do not redistribute it without permission from Russ Scott.
