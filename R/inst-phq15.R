# All 15 items coded 0-2. The two items taken from the PHQ depression module must already be recoded to 0-2.
instrument_phq_15 <- function() {
  new_instrument(
    id = "phq_15",
    label = "PHQ-15 (Somatische Symptome)",
    category = "Allgemein und Funktionsniveau",
    prefix = c("phq15", "phq_15"),
    dims = 15,
    values = 0:2,
    score = score_sum()
  )
}
