instrument_wi_d <- function() {
  new_instrument(
    id = "wi_d",
    label = "WI-d",
    category = "Angst",
    prefix = "wid",
    dims = 14,
    values = 0:1,
    score = score_sum()
  )
}
