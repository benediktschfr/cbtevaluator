# German AAQ-II (Hoyer & Gloster, 2013). Higher = less psychological flexibility.
instrument_fah_2 <- function() {
  new_instrument(
    id = "fah_2",
    label = "Akzeptanz und Handeln (FAH-II)",
    category = "Pers\u00f6nlichkeit und transdiagnostisch",
    prefix = c("fah2", "fah_2", "aaq2", "aaq_2"),
    dims = 7,
    values = 1:7,
    score = score_sum()
  )
}
