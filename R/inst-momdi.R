instrument_mom_di <- function() {
  new_instrument(
    id = "mom_di",
    label = "Mind over Mood-Depression Inventory",
    category = "Depression",
    prefix = "momdi",
    dims = 19,
    values = 0:3,
    score = score_sum()
  )
}
