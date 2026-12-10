instrument_bsl_23 <- function() {
  new_instrument(
    id = "bsl_23",
    label = "BSL-23",
    category = "Pers\u00f6nlichkeit und transdiagnostisch",
    prefix = "bsl23",
    dims = 23,
    values = 0:4,
    score = score_sum()
  )
}
