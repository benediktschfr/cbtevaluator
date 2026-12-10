instrument_bdi_v <- function() {
  new_instrument(
    id = "bdi_v",
    label = "BDI-V",
    category = "Depression",
    prefix = "bdiv",
    dims = 20,
    values = 0:5,
    score = score_sum()
  )
}
