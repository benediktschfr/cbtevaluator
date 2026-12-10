# Repetitive negative thinking (Ehring et al., 2011).
instrument_ptq <- function() {
  new_instrument(
    id = "ptq",
    label = "Perseverative Thinking Questionnaire (PTQ)",
    category = "Pers\u00f6nlichkeit und transdiagnostisch",
    prefix = "ptq",
    dims = 15,
    values = 0:4,
    score = score_subscales(
      kernmerkmale = paste0("ptq_", c(1, 2, 3, 6, 7, 8, 11, 12, 13)),
      unproduktivitaet = paste0("ptq_", c(4, 9, 14)),
      kapazitaet = paste0("ptq_", c(5, 10, 15)),
      total = TRUE
    ),
    plot = list(scale_labels = c(
      kernmerkmale = "Kernmerkmale",
      unproduktivitaet = "Unproduktivit\u00e4t",
      kapazitaet = "Belegte Kapazit\u00e4t"
    ))
  )
}
