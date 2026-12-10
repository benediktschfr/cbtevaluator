instrument_lsas <- function() {
  new_instrument(
    id = "lsas",
    label = "Liebowitz Social Anxiety Scale",
    category = "Angst",
    prefix = "lsas",
    dims = c(24, 2),
    values = 0:3,
    score = score_subscales(
      fear_anxiety = sprintf("lsas_%d_1", 1:24),
      avoidance = sprintf("lsas_%d_2", 1:24),
      total = TRUE
    ),
    plot = list(scale_labels = c(
      fear_anxiety = "Furcht/Angst",
      avoidance = "Vermeidung"
    ))
  )
}
