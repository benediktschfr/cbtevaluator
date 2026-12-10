instrument_who_5 <- function() {
  new_instrument(
    id = "who_5",
    label = "WHO-5",
    prefix = "who5",
    dims = 5,
    values = 0:5,
    score = score_sum(multiplier = 4),
    plot = list(y_range = c(0, 100))
  )
}
