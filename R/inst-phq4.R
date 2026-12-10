# German item order: items 1-2 depression (PHQ-2), items 3-4 anxiety (GAD-2). English forms often start with anxiety.
instrument_phq_4 <- function() {
  new_instrument(
    id = "phq_4",
    label = "PHQ-4",
    category = "Allgemein und Funktionsniveau",
    prefix = c("phq4", "phq_4"),
    dims = 4,
    values = 0:3,
    score = score_subscales(
      depression = paste0("phq4_", 1:2),
      angst = paste0("phq4_", 3:4),
      total = TRUE
    ),
    plot = list(scale_labels = c(
      depression = "Depression (PHQ-2)",
      angst = "Angst (GAD-2)"
    ))
  )
}
