# No reverse-scored items.
instrument_sps <- function() {
  new_instrument(
    id = "sps",
    label = "Soziale-Phobie-Skala (SPS)",
    category = "Angst",
    prefix = "sps",
    dims = 20,
    values = 0:4,
    score = score_sum()
  )
}
