# Syndrome scales as item means. Supplementary items 18-29 and the total score are not computed (weighting not verified).
instrument_isr <- function() {
  new_instrument(
    id = "isr",
    label = "ICD-10-Symptom-Rating (ISR)",
    category = "Allgemein und Funktionsniveau",
    prefix = "isr",
    dims = 29,
    values = 0:4,
    score = score_subscales(
      depression = paste0("isr_", 1:4),
      angst = paste0("isr_", 5:8),
      zwang = paste0("isr_", 9:11),
      somatisierung = paste0("isr_", 12:14),
      essstoerung = paste0("isr_", 15:17),
      fun = "mean"
    ),
    plot = list(scale_labels = c(
      depression = "Depression",
      angst = "Angst",
      zwang = "Zwang",
      somatisierung = "Somatisierung",
      essstoerung = "Essst\u00f6rung"
    ))
  )
}
