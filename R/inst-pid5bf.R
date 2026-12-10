# Domain sums per the APA form. No prorating: a scale needs all its items.
instrument_pid_5_bf <- function() {
  new_instrument(
    id = "pid_5_bf",
    label = "Pers\u00f6nlichkeitsinventar (PID-5-BF)",
    category = "Pers\u00f6nlichkeit und transdiagnostisch",
    prefix = c("pid5bf", "pid5"),
    dims = 25,
    values = 0:3,
    score = score_subscales(
      negative_affektivitaet = paste0("pid5bf_", c(8, 9, 10, 11, 15)),
      verschlossenheit = paste0("pid5bf_", c(4, 13, 14, 16, 18)),
      antagonismus = paste0("pid5bf_", c(17, 19, 20, 22, 25)),
      enthemmtheit = paste0("pid5bf_", c(1, 2, 3, 5, 6)),
      psychotizismus = paste0("pid5bf_", c(7, 12, 21, 23, 24)),
      total = TRUE
    ),
    plot = list(scale_labels = c(
      negative_affektivitaet = "Negative Affektivit\u00e4t",
      verschlossenheit = "Verschlossenheit",
      antagonismus = "Antagonismus",
      enthemmtheit = "Enthemmtheit",
      psychotizismus = "Psychotizismus"
    ))
  )
}
