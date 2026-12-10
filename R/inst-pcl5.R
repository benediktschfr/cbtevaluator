# DSM-5 clusters B-E as sums, plus the total.
instrument_pcl_5 <- function() {
  new_instrument(
    id = "pcl_5",
    label = "PTSD-Checkliste (PCL-5)",
    category = "Zwang und Trauma",
    prefix = c("pcl5", "pcl_5"),
    dims = 20,
    values = 0:4,
    score = score_subscales(
      intrusion = paste0("pcl5_", 1:5),
      vermeidung = paste0("pcl5_", 6:7),
      kognition_stimmung = paste0("pcl5_", 8:14),
      arousal = paste0("pcl5_", 15:20),
      total = TRUE
    ),
    plot = list(scale_labels = c(
      intrusion = "Intrusionen (B)",
      vermeidung = "Vermeidung (C)",
      kognition_stimmung = "Kognition/Stimmung (D)",
      arousal = "Arousal (E)"
    ))
  )
}
