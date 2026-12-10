# Total only; the subscale assignment is not verified yet. Answers coded 0-4.
instrument_asi_3 <- function() {
  new_instrument(
    id = "asi_3",
    label = "Angstsensitivit\u00e4tsindex (ASI-3)",
    category = "Angst",
    prefix = c("asi3", "asi_3"),
    dims = 18,
    values = 0:4,
    score = score_sum()
  )
}
