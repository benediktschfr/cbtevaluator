# German scoring sheet (Nilges & Essau): plain sums, not doubled to DASS-42 values.
instrument_dass_21 <- function() {
  new_instrument(
    id = "dass_21",
    label = "DASS-21",
    category = "Allgemein und Funktionsniveau",
    prefix = c("dass21", "dass_21", "dass"),
    dims = 21,
    values = 0:3,
    score = score_subscales(
      depression = paste0("dass21_", c(3, 5, 10, 13, 16, 17, 21)),
      angst = paste0("dass21_", c(2, 4, 7, 9, 15, 19, 20)),
      stress = paste0("dass21_", c(1, 6, 8, 11, 12, 14, 18))
    ),
    plot = list(scale_labels = c(
      depression = "Depression",
      angst = "Angst",
      stress = "Stress"
    ))
  )
}
