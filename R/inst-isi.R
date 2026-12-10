# Sum of seven items.
instrument_isi <- function() {
  new_instrument(
    id = "isi",
    label = "Insomnia Severity Index (ISI)",
    category = "Schlaf und ADHS",
    prefix = "isi",
    dims = 7,
    values = 0:4,
    score = score_sum()
  )
}
