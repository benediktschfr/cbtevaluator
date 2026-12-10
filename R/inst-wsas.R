# Impairment in five areas of life.
instrument_wsas <- function() {
  new_instrument(
    id = "wsas",
    label = "Work and Social Adjustment Scale (WSAS)",
    category = "Allgemein und Funktionsniveau",
    prefix = "wsas",
    dims = 5,
    values = 0:8,
    score = score_sum()
  )
}
