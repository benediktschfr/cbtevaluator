# German IES-R answer codes are 0, 1, 3 and 5. Subscales are sums.
instrument_ies_r <- function() {
  new_instrument(
    id = "ies_r",
    label = "Impact of Event Scale - Revised",
    category = "Zwang und Trauma",
    prefix = "iesr",
    dims = 22,
    values = c(0, 1, 3, 5),
    score = score_subscales(
      intrusion = paste0("iesr_", c(1, 3, 6, 9, 14, 16, 20)),
      vermeidung = paste0("iesr_", c(5, 7, 8, 11, 12, 13, 17, 22)),
      hyperarousal = paste0("iesr_", c(2, 4, 10, 15, 18, 19, 21))
    ),
    plot = list(scale_labels = c(
      intrusion = "Intrusion",
      vermeidung = "Vermeidung",
      hyperarousal = "Hyperarousal"
    ))
  )
}
