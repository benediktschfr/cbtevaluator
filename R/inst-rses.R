# Items 2, 5, 6, 8 and 9 are reverse-scored (standard item order). Answers coded 0-3.
# Check the order of the German form you use, and that it is not coded 1-4.
instrument_rses <- function() {
  new_instrument(
    id = "rses",
    label = "Rosenberg-Selbstwertskala (RSES)",
    category = "Pers\u00f6nlichkeit und transdiagnostisch",
    prefix = "rses",
    dims = 10,
    values = 0:3,
    score = score_sum(reverse = paste0("rses_", c(2, 5, 6, 8, 9)), range = c(0, 3))
  )
}
