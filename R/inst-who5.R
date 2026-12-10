instrument_who_5 <- function() {
  new_instrument(
    id = "who_5",
    label = "WHO-5",
    category = "Allgemein und Funktionsniveau",
    prefix = "who5",
    dims = 5,
    values = 0:5,
    score = score_sum(multiplier = 4)
  )
}
