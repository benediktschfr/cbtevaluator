# Items 5, 9 and 11 are reverse-scored.
instrument_sias <- function() {
  new_instrument(
    id = "sias",
    label = "Soziale-Interaktions-Angst-Skala (SIAS)",
    category = "Angst",
    prefix = "sias",
    dims = 20,
    values = 0:4,
    score = score_sum(reverse = paste0("sias_", c(5, 9, 11)), range = c(0, 4))
  )
}
