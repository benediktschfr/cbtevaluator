#' Score all detected instruments
#'
#' Detects instruments by column name with [detect_instruments()] and scores
#' every complete one.
#'
#' @param data A data frame, one row per measurement.
#' @param id,date Optional names of columns identifying the participant and
#'   the measurement date. They are carried into the result.
#' @param allow_partial Logical, also score instruments with missing items
#'   (the missing items count as `NA`, so scores are `NA`)?
#' @param registry List of `cbt_instrument`.
#'
#' @return A long tibble: `row`, optionally `id` and `date`, `instrument`,
#'   `scale`, `score`. Instruments that were not scored raise a warning.
#' @export
score_instruments <- function(
  data,
  id = NULL,
  date = NULL,
  allow_partial = FALSE,
  registry = instrument_registry()
) {
  names(registry) <- vapply(registry, \(a) a$id, character(1))
  detected <- detect_instruments(data, registry)

  base <- tibble::tibble(row = seq_len(nrow(data)))
  if (!is.null(id)) {
    base$id <- data[[id]]
  }
  if (!is.null(date)) {
    base$date <- data[[date]]
  }

  scorable <- c("complete", if (allow_partial) "partial")
  problems <- detected[
    detected$status %in% c("partial", "values_out_of_range", "ambiguous") &
      !detected$status %in% scorable,
  ]
  for (i in seq_len(nrow(problems))) {
    cli::cli_warn(
      "{problems$label[[i]]} not scored: {problems$status[[i]]} ({problems$found[[i]]}/{problems$expected[[i]]} items)."
    )
  }

  scored <- lapply(detected$instrument[detected$status %in% scorable], \(a) {
    instrument <- registry[[a]]
    matched <- detected$columns[[which(detected$instrument == a)]]

    items <- lapply(data[matched$column], \(b) .coerce(instrument, b))
    names(items) <- matched$item
    items <- tibble::as_tibble(items)
    for (missing in setdiff(.instrument_items(instrument), names(items))) {
      items[[missing]] <- NA_real_
    }

    scores <- instrument$score(items)
    dplyr::bind_rows(lapply(names(scores), \(scale) {
      dplyr::bind_cols(
        base,
        tibble::tibble(
          instrument = instrument$id,
          scale = scale,
          score = as.numeric(scores[[scale]])
        )
      )
    }))
  })

  dplyr::bind_rows(scored)
}
