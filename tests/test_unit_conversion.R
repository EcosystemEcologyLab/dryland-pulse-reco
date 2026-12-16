## tests/test_unit_conversion.R — test for R/units.R. Run from the project root:
##   Rscript tests/test_unit_conversion.R
## Stops with an error if any check fails; prints "PASS" otherwise.
source("R/units.R")
eq <- function(a, b, tol = 1e-12) isTRUE(all.equal(a, b, tolerance = tol))
checks <- list(
  hh_identity          = eq(to_umol_m2_s(c(1.5, -2, NA), "umolCO2 m-2 s-1"), c(1.5, -2, NA)),
  hh_mu_symbol         = eq(to_umol_m2_s(3, "µmolCO2 m-2 s-1"), 3),
  hh_garbled_mu        = eq(to_umol_m2_s(3, "�molCO2 m-2 s-1"), 3),
  dd_one_gram          = eq(to_umol_m2_s(1, "gC m-2 d-1"), 1e6 / (12.011 * 86400)),
  dd_value             = eq(to_umol_m2_s(1.0377, "gC m-2 d-1"), 1.0377 * 0.963630, tol = 1e-5),
  dd_roundtrip         = eq(to_umol_m2_s(2.5 * 12.011 * 86400 / 1e6, "gC m-2 d-1"), 2.5),
  unknown_unit_errors  = inherits(try(to_umol_m2_s(1, "mg m-2 h-1"), silent = TRUE), "try-error")
)
failed <- names(checks)[!unlist(checks)]
if (length(failed)) stop("Unit-conversion test FAILED: ", paste(failed, collapse = ", "))
cat("PASS: unit-conversion test (", length(checks), " checks)\n", sep = "")
