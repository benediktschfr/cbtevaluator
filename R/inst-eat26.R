# Answers coded as points 0-3 in the survey, item 26 already coded in reverse.
instrument_eat_26 <- function() {
  new_instrument(
    id = "eat_26",
    label = "Eating Attitudes Test (EAT-26)",
    category = "Essen",
    prefix = c("eat26", "eat_26"),
    dims = 26,
    values = 0:3,
    score = score_sum()
  )
}
