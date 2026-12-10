instrument_mom_ai <- function() {
  new_instrument(
    id = "mom_ai",
    label = "Mind over Mood-Anxiety Inventory",
    category = "Angst",
    prefix = "momai",
    dims = 24,
    values = 0:3,
    score = score_sum()
  )
}
