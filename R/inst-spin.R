# No reverse-scored items.
instrument_spin <- function() {
  new_instrument(
    id = "spin",
    label = "Social Phobia Inventory (SPIN)",
    category = "Angst",
    prefix = "spin",
    dims = 17,
    values = 0:4,
    score = score_sum()
  )
}
