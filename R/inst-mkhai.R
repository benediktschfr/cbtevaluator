instrument_mk_hai <- function() {
  new_instrument(
    id = "mk_hai",
    label = "MK-HAI",
    prefix = "mkhai",
    dims = 14,
    values = 0:4,
    score = score_sum(),
    plot = list(y_range = c(0, 56))
  )
}
