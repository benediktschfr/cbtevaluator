# Synthetic responses, one row per measurement
fake_items <- function(prefix, n, values = 0:3, rows = 3, sep = "_") {
  out <- lapply(seq_len(n), \(i) rep_len(values, rows))
  names(out) <- paste0(prefix, sep, seq_len(n))
  tibble::as_tibble(out)
}

synthetic <- function(instrument, rows = 5, seed = 1) {
  set.seed(seed)
  values <- instrument$values %||% -100:100
  items <- .instrument_items(instrument)
  tibble::as_tibble(stats::setNames(
    lapply(items, \(i) sample(values, rows, replace = TRUE)),
    items
  ))
}

