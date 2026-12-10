instrument_mk_hai <- function() {
  new_instrument(
    id = "mk_hai",
    label = "MK-HAI",
    category = "Angst",
    prefix = "mkhai",
    dims = 14,
    values = 0:4,
    score = score_sum()
  )
}
