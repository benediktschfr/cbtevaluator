# Total only; the subscale assignment is not verified yet.
instrument_ders_16 <- function() {
  new_instrument(
    id = "ders_16",
    label = "Emotionsregulation (DERS-16)",
    category = "Pers\u00f6nlichkeit und transdiagnostisch",
    prefix = c("ders16", "ders_16", "ders"),
    dims = 16,
    values = 1:5,
    score = score_sum()
  )
}
