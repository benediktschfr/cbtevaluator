instrument_wi_d <- function() {
  new_instrument(
    id = "wi_d",
    label = "WI-d",
    prefix = "wid",
    dims = 14,
    values = 0:1,
    score = score_sum(),
    plot = list(y_range = c(0, 14))
  )
}
