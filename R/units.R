## R/units.R — the one place where flux units are converted (P2 prompt, step 5).
##
## to_umol_m2_s(x, unit) converts CO2 fluxes to umol CO2 m-2 s-1.
##   unit = "umol m-2 s-1"  (FLUXNET HH/HR NEE, RECO, GPP; BIFVARINFO writes it as
##                           "<mu>molCO2 m-2 s-1", sometimes with a garbled mu)
##          -> returned unchanged;
##   unit = "gC m-2 d-1"    (FLUXNET DD/WW/MM NEE, RECO, GPP: a daily total of carbon)
##          -> x * 1e6 / (12.011 * 86400): grams C to umol C (1 mol C = 12.011 g),
##             spread over the 86400 s of a day;
##   any other unit -> error (no silent guess).
## Daily drivers in this project are means of HH values, so the HH branch (identity)
## is the one used in production; the DD branch is used only to cross-check against
## the FLUXNET DD files.

G_PER_MOL_C <- 12.011
SECONDS_PER_DAY <- 86400

normalise_flux_unit <- function(unit) {
  u <- tolower(gsub("[^A-Za-z0-9-]", "", unit))           # drop spaces, mu symbol, junk bytes
  if (grepl("^(u|)molco2m-2s-1$|^umolm-2s-1$|^molco2m-2s-1$|^molm-2s-1$", u)) return("umol m-2 s-1")
  if (grepl("^gcm-2d-1$|^gcm-2day-1$", u)) return("gC m-2 d-1")
  stop("Unknown flux unit: '", unit, "'")
}

to_umol_m2_s <- function(x, unit) {
  u <- normalise_flux_unit(unit)
  switch(u,
         "umol m-2 s-1" = x,
         "gC m-2 d-1"   = x * 1e6 / (G_PER_MOL_C * SECONDS_PER_DAY))
}
