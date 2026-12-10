instrument_wai_sr <- function() {
  new_instrument(
    id = "wai_sr",
    label = "Working Alliance Inventory - Short Revised",
    category = "Therapieverlauf",
    prefix = "waisr",
    dims = 12,
    values = 1:5,
    score = score_subscales(
      bond = paste0("waisr_", c(3, 5, 7, 9)),
      tasks = paste0("waisr_", c(1, 2, 10, 12)),
      goals = paste0("waisr_", c(4, 6, 8, 11))
    ),
    plot = list(
      hlines = c(4, 20),
      scale_labels = c(bond = "Bindung", tasks = "Aufgaben", goals = "Ziele")
    )
  )
}
