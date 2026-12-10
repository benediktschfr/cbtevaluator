# Answers coded as points; items 9 and 10 only offer 0, 2 and 4.
instrument_audit <- function() {
  new_instrument(
    id = "audit",
    label = "Alkoholkonsum (AUDIT)",
    category = "Sucht",
    prefix = "audit",
    dims = 10,
    values = 0:4,
    score = score_sum()
  )
}
