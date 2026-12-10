instrument_gad_7 <- function() {
  new_instrument(
    id = "gad_7",
    label = "GAD-7",
    category = "Angst",
    prefix = c("gad7", "gad_7"),
    dims = 7,
    values = 0:3,
    score = score_sum()
  )
}
