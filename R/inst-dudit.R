# Answers coded as points; items 10 and 11 only offer 0, 2 and 4.
instrument_dudit <- function() {
  new_instrument(
    id = "dudit",
    label = "Drogenkonsum (DUDIT)",
    category = "Sucht",
    prefix = "dudit",
    dims = 11,
    values = 0:4,
    score = score_sum()
  )
}
