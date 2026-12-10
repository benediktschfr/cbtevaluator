instrument_bai <- function() {
  new_instrument(
    id = "bai",
    label = "BAI",
    prefix = "bai",
    dims = 21,
    values = 0:3,
    score = score_sum()
  )
}
