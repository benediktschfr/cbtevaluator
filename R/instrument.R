#' Define an instrument
#'
#' An instrument is a declarative description of a questionnaire: which items
#' it has, which values they may take and how it is scored. Instruments are
#' detected in data by item column names, see [detect_instruments()].
#'
#' Columns are matched after normalisation (lower case, non-alphanumeric
#' characters become `_`, leading zeros of item numbers are ignored), so
#' `GAD7[1]`, `gad7_01` and `gad7_1` all refer to item 1 of the GAD-7.
#'
#' @param id String, unique identifier, e.g. `"gad_7"`.
#' @param label String, human readable name.
#' @param category String, area used to group instruments in the overview.
#' @param prefix Character vector of accepted column prefixes (lower case,
#'   letters, digits and `_` only). The first one is the canonical prefix.
#' @param dims Integer vector, number of items per index. `7` means items
#'   `<prefix>_1` to `<prefix>_7`, `c(24, 2)` means `<prefix>_1_1` to
#'   `<prefix>_24_2`.
#' @param values Numeric vector of valid item responses, or `NULL` to skip the
#'   value check.
#' @param value_items Optional character vector of canonical item names whose
#'   responses are checked against `values`. Defaults to all items. Use it for
#'   instruments that also contain count items (e.g. days per month).
#' @param block Logical. If `TRUE`, a question-block number may sit between
#'   prefix and item number (`edeq2_13` is item 13 of prefix `edeq`), as
#'   LimeSurvey codes array questions.
#' @param items Optional character vector of full, normalised column names, for
#'   instruments whose items do not share a prefix (then `prefix` and `dims`
#'   are not needed).
#' @param coerce Optional function turning a raw column into numbers. The
#'   default is `as.numeric()`; the BDI-II needs to read codes like `1a`.
#' @param plot Optional list with plotting hints:
#'   * `y_range`: axis range to show, `c(lowest, highest)` for all scales or a
#'     named list with one such vector per scale. With [score_sum()] and
#'     [score_subscales()] it is derived from `values` and the number of items.
#'   * `hlines`: reference lines.
#'   * `scale_labels`: named character vector with the display name per scale.
#'   * `fun`: function `(scores, instrument)` returning a custom figure
#'     instead of the generic one; `height` sets its height in cm.
#' @param score Function taking a data frame of numeric items (named with the
#'   canonical item names) and returning a named list of numeric vectors, one
#'   per scale. See [score_sum()] and [score_subscales()].
#'
#' @return An object of class `cbt_instrument`.
#' @export
new_instrument <- function(
  id,
  label,
  prefix = NULL,
  dims = NULL,
  values = NULL,
  score,
  value_items = NULL,
  block = FALSE,
  items = NULL,
  coerce = NULL,
  plot = list(),
  category = "Sonstiges"
) {
  stopifnot(
    is.character(id), length(id) == 1,
    is.character(label), length(label) == 1,
    is.character(items) ||
      (is.character(prefix) &&
        all(grepl("^[a-z0-9_]+$", prefix)) &&
        is.numeric(dims) &&
        all(dims >= 1)),
    is.null(coerce) || is.function(coerce),
    is.list(plot),
    is.character(category), length(category) == 1,
    is.null(values) || is.numeric(values),
    is.function(score),
    is.null(value_items) || is.character(value_items),
    is.logical(block), length(block) == 1
  )

  instrument <- structure(
    list(
      id = id,
      label = label,
      category = category,
      prefix = prefix,
      dims = if (!is.null(dims)) as.integer(dims),
      values = values,
      score = score,
      value_items = value_items,
      block = block,
      items = items,
      coerce = coerce,
      plot = plot
    ),
    class = "cbt_instrument"
  )

  # possible score range per scale, if the scoring helper can tell
  ranges <- attr(score, "ranges")
  if (is.null(plot$y_range) && !is.null(ranges) && !is.null(values)) {
    instrument$plot$y_range <- ranges(values, .instrument_items(instrument))
  }
  instrument
}


#' @export
print.cbt_instrument <- function(x, ...) {
  cli::cli_text("{.cls cbt_instrument} {.val {x$id}}: {x$label}")
  cli::cli_text(
    "{length(.instrument_items(x))} items, prefix {.val {x$prefix}}, values {.val {x$values}}"
  )
  invisible(x)
}


#' Canonical item names of an instrument
#'
#' @param instrument A `cbt_instrument`.
#'
#' @return Character vector, ordered by item number.
#' @noRd
.instrument_items <- function(instrument) {
  if (!is.null(instrument$items)) {
    return(instrument$items)
  }

  index <- do.call(
    expand.grid,
    c(lapply(instrument$dims, seq_len), KEEP.OUT.ATTRS = FALSE)
  )
  index <- index[do.call(order, unname(as.list(index))), , drop = FALSE]

  do.call(
    paste,
    c(list(instrument$prefix[[1]]), unname(as.list(index)), sep = "_")
  )
}


#' Scoring: sum of all items
#'
#' @param multiplier Numeric, factor applied to the raw sum (e.g. 4 for the
#'   WHO-5).
#' @param reverse Optional character vector of canonical item names that are
#'   reverse-scored before summing.
#' @param range Numeric of length 2, lowest and highest response; needed with
#'   `reverse` (a response `x` becomes `min + max - x`).
#'
#' @return A scoring function for [new_instrument()] with scale `total`.
#' @export
score_sum <- function(multiplier = 1, reverse = NULL, range = NULL) {
  force(multiplier)
  stopifnot(is.null(reverse) || length(range) == 2)

  structure(
    function(items) {
      if (!is.null(reverse)) {
        items[reverse] <- sum(range) - items[reverse]
      }
      list(total = rowSums(items) * multiplier)
    },
    ranges = function(values, items) {
      list(total = range(values) * length(items) * multiplier)
    }
  )
}


#' Scoring: subscale sums or means
#'
#' @param ... Named character vectors of canonical item names, one per
#'   subscale.
#' @param fun `"sum"` or `"mean"` of the answered items.
#' @param max_missing Largest share of missing items (0 to 1) of a subscale for
#'   which a score is still computed. Above it the score is `NA`. The default
#'   `0` requires all items. For means over answered items, `0.5` is a common
#'   rule.
#' @param total Logical, also return the score over all items as `total`?
#'
#' @return A scoring function for [new_instrument()].
#' @export
score_subscales <- function(
  ...,
  fun = c("sum", "mean"),
  max_missing = 0,
  total = FALSE
) {
  subscales <- list(...)
  stopifnot(length(subscales) > 0, !is.null(names(subscales)))
  fun <- match.arg(fun)
  force(max_missing)
  force(total)

  structure(
    function(items) {
      out <- lapply(subscales, \(cols) {
        .score_rows(items[cols], fun = fun, max_missing = max_missing)
      })
      if (total) {
        out$total <- .score_rows(items, fun = fun, max_missing = max_missing)
      }
      out
    },
    ranges = function(values, items) {
      sizes <- lengths(subscales)
      if (total) {
        sizes <- c(sizes, total = length(items))
      }
      lapply(sizes, \(n) range(values) * if (fun == "sum") n else 1)
    }
  )
}


#' Row-wise sum or mean of answered items with a missing-value rule
#'
#' @param items Data frame of numeric items.
#' @param fun `"sum"` or `"mean"`.
#' @param max_missing Largest tolerated share of missing items.
#'
#' @return Numeric vector, `NA` where too many items are missing.
#' @noRd
.score_rows <- function(items, fun = "sum", max_missing = 0) {
  share_missing <- rowMeans(is.na(items))
  value <- if (fun == "mean") {
    rowMeans(items, na.rm = TRUE)
  } else {
    rowSums(items, na.rm = TRUE)
  }
  value[share_missing > max_missing | share_missing == 1] <- NA_real_
  value
}

# Raw column to numbers, using the instrument's own rule
.coerce <- function(instrument, x) {
  if (is.null(instrument$coerce)) {
    suppressWarnings(as.numeric(x))
  } else {
    instrument$coerce(x)
  }
}
