#' Normalise column names for matching
#'
#' @param x Character vector.
#' @return Lower case names with runs of non-alphanumerics replaced by `_`.
#' @noRd
.normalize_names <- function(x) {
  x |>
    tolower() |>
    gsub(pattern = "[^a-z0-9]+", replacement = "_") |>
    gsub(pattern = "^_+|_+$", replacement = "")
}


#' Match data columns to the items of one instrument
#'
#' @param instrument A `cbt_instrument`.
#' @param columns Character vector of column names.
#'
#' @return A tibble with columns `column` (original name) and `item`
#'   (canonical item name). When several prefix variants match, the one that
#'   matches most columns wins; duplicated items keep the first column.
#' @noRd
.match_columns <- function(instrument, columns) {
  normalized <- .normalize_names(columns)

  if (!is.null(instrument$items)) {
    hit <- normalized %in% instrument$items & !duplicated(normalized)
    return(tibble::tibble(column = columns[hit], item = normalized[hit]))
  }

  n_dims <- length(instrument$dims)

  candidates <- lapply(instrument$prefix, \(prefix) {
    # a separator is optional after the prefix unless it ends in a digit
    separator <- if (instrument$block) {
      "[0-9]*_"
    } else if (grepl("[0-9]$", prefix)) {
      "_"
    } else {
      "_?"
    }
    pattern <- paste0(
      "^", prefix, separator, "0*([0-9]+)",
      strrep("_0*([0-9]+)", n_dims - 1), "$"
    )
    parts <- regmatches(normalized, regexec(pattern, normalized))
    hit <- lengths(parts) > 0

    index <- lapply(parts[hit], \(a) as.integer(a[-1]))
    in_range <- vapply(index, \(a) all(a >= 1 & a <= instrument$dims), logical(1))

    tibble::tibble(
      column = columns[hit][in_range],
      item = vapply(
        index[in_range],
        \(a) paste(c(instrument$prefix[[1]], a), collapse = "_"),
        character(1)
      )
    )
  })

  best <- candidates[[which.max(vapply(candidates, nrow, integer(1)))]]
  best[!duplicated(best$item), ]
}


#' Detect instruments in a data frame
#'
#' Looks at the column names of `data` and reports, for every registered
#' instrument, how many of its items are present.
#'
#' Statuses:
#' * `complete`: all items present with valid values.
#' * `partial`: at least `min_share` of the items present.
#' * `values_out_of_range`: all items present, but some values are not valid
#'   responses of the instrument, so this is probably another instrument.
#' * `ambiguous`: complete, but at least one column is also claimed by another
#'   complete instrument. Nothing is guessed, resolve with a mapping.
#' * `absent`: not (sufficiently) present.
#'
#' @param data A data frame.
#' @param registry List of `cbt_instrument`, defaults to
#'   [instrument_registry()].
#' @param min_share Share of items needed for status `partial`.
#'
#' @return A tibble with one row per instrument: `instrument`, `label`,
#'   `found`, `expected`, `status`, `missing` (list of item names) and
#'   `columns` (list of tibbles mapping columns to items).
#' @export
detect_instruments <- function(
  data,
  registry = instrument_registry(),
  min_share = 0.5
) {
  stopifnot(is.data.frame(data))

  rows <- lapply(registry, \(inst) {
    matched <- .match_columns(inst, names(data))
    expected_items <- .instrument_items(inst)
    found <- nrow(matched)

    checked <- matched$column[
      is.null(inst$value_items) | matched$item %in% inst$value_items
    ]
    values <- unlist(lapply(data[checked], \(x) .coerce(inst, x)))
    invalid <- !is.null(inst$values) && any(!is.na(values) & !values %in% inst$values)

    status <- if (found == 0 || found / length(expected_items) < min_share) {
      "absent"
    } else if (found < length(expected_items)) {
      "partial"
    } else if (invalid) {
      "values_out_of_range"
    } else {
      "complete"
    }

    tibble::tibble(
      instrument = inst$id,
      label = inst$label,
      found = found,
      expected = length(expected_items),
      status = status,
      missing = list(setdiff(expected_items, matched$item)),
      columns = list(matched)
    )
  })

  result <- dplyr::bind_rows(rows)

  complete <- result$status == "complete"
  claimed <- unlist(result$columns[complete] |> lapply(\(a) a$column))
  shared <- unique(claimed[duplicated(claimed)])
  clash <- vapply(
    result$columns,
    \(a) any(a$column %in% shared),
    logical(1)
  )
  result$status[complete & clash] <- "ambiguous"

  result
}
