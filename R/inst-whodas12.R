# Simple sum scoring, answers coded 0-4.
instrument_whodas_12 <- function() {
  new_instrument(
    id = "whodas_12",
    label = "WHODAS 2.0 (12 Items)",
    category = "Allgemein und Funktionsniveau",
    prefix = c("whodas", "whodas12", "whodas_12"),
    dims = 12,
    values = 0:4,
    score = score_sum()
  )
}
