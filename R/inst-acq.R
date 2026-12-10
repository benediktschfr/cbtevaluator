# Mean of the 14 items; the open item 'other' is not scored.
instrument_acq <- function() {
  new_instrument(
    id = "acq",
    label = "Angstkognitionen (ACQ, AKV)",
    category = "Angst",
    prefix = "acq",
    dims = 14,
    values = 1:5,
    score = score_subscales(mittelwert = paste0("acq_", 1:14), fun = "mean"),
    plot = list(scale_labels = c(
      mittelwert = "Mittelwert"
    ))
  )
}
