# Mean of the 17 items; the open item 'other' is not scored.
instrument_bsq <- function() {
  new_instrument(
    id = "bsq",
    label = "K\u00f6rperempfindungen (BSQ, AKV)",
    category = "Angst",
    prefix = "bsq",
    dims = 17,
    values = 1:5,
    score = score_subscales(mittelwert = paste0("bsq_", 1:17), fun = "mean"),
    plot = list(scale_labels = c(
      mittelwert = "Mittelwert"
    ))
  )
}
