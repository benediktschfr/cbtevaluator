# Items 4, 5, 7 and 8 are reverse-scored. Answers coded 0-4 (some surveys use 1-5, which is rejected).
instrument_pss_10 <- function() {
  new_instrument(
    id = "pss_10",
    label = "Perceived Stress Scale (PSS-10)",
    category = "Pers\u00f6nlichkeit und transdiagnostisch",
    prefix = c("pss10", "pss_10", "pss"),
    dims = 10,
    values = 0:4,
    score = score_sum(reverse = paste0("pss10_", c(4, 5, 7, 8)), range = c(0, 4))
  )
}
