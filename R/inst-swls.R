# Sum of five items, 5-35.
instrument_swls <- function() {
  new_instrument(
    id = "swls",
    label = "Satisfaction with Life Scale (SWLS)",
    category = "Pers\u00f6nlichkeit und transdiagnostisch",
    prefix = "swls",
    dims = 5,
    values = 1:7,
    score = score_sum()
  )
}
