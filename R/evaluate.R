#' Score and plot the questionnaires of one person
#'
#' Works on data from any source, e.g. a CSV export of another survey tool.
#' Writes a folder with the raw data and the scores (`01-rohdaten`) and one
#' figure per instrument (`02-abbildungen`).
#'
#' @param data Data frame with one row per measurement of **one** person and
#'   item columns as described in [detect_instruments()]. `NULL` or zero rows
#'   are reported as `"no_data"`.
#' @param title Name of the person, used as folder name.
#' @param out_dir Directory in which the folder is created.
#' @param plots Create figures (only with more than one measurement)?
#' @param registry List of `cbt_instrument`.
#' @param date Name of the column with the measurement date: a `Date`, a date
#'   time or text in the form `YYYY-MM-DD`.
#' @param only_new Skip the person if data and scores are identical to the
#'   files already saved in `out_dir`? Nothing is written then.
#'
#' @return A list: `status` (`"ok"`, `"no_data"` or `"unchanged"`), `folder`, `measurements`,
#'   `instruments` (detection report), `unrecognised` (column prefixes no
#'   instrument claimed), `summary` (last and previous value per scale) and
#'   `files`.
#' @export
evaluate_data <- function(
  data,
  title,
  out_dir = getwd(),
  plots = TRUE,
  registry = instrument_registry(),
  date = "date",
  only_new = FALSE
) {
  if (is.null(data) || nrow(data) == 0) {
    return(list(status = "no_data", title = title, measurements = 0L))
  }
  data[["date"]] <- .as_measurement_date(data, date)
  if (date != "date") {
    data[[date]] <- NULL
  }
  data <- data[order(data$date), ]

  id <- if ("id" %in% names(data)) "id"
  detected <- detect_instruments(data, registry)
  scores <- score_instruments(data, id = id, date = "date", registry = registry)

  folder <- file.path(out_dir, gsub("[<>:\"/\\\\|?*]", "_", title))
  files <- c(
    file.path(folder, "01-rohdaten", "rohdaten.csv"),
    file.path(folder, "01-rohdaten", "auswertung.csv")
  )
  if (only_new && .same_as_saved(list(data, scores), files)) {
    return(list(status = "unchanged", title = title, measurements = nrow(data)))
  }

  dir.create(file.path(folder, "01-rohdaten"), recursive = TRUE, showWarnings = FALSE)
  dir.create(file.path(folder, "02-abbildungen"), showWarnings = FALSE)

  figures <- character()
  if (plots && nrow(data) > 1 && nrow(scores) > 0) {
    figures <- .save_plots(scores, registry, file.path(folder, "02-abbildungen"))
  }
  # written last: if a figure fails, the next `only_new` run tries again
  readr::write_excel_csv2(data, files[[1]])
  readr::write_excel_csv2(scores, files[[2]])

  list(
    status = "ok",
    title = title,
    folder = folder,
    measurements = nrow(data),
    instruments = .records(detected[detected$status != "absent", ]),
    unrecognised = I(.unclaimed_prefixes(data, detected)),
    summary = .summarise_scores(scores, registry),
    files = I(c(files, figures))
  )
}


# Would writing these tables reproduce the files byte for byte?
.same_as_saved <- function(tables, files) {
  all(file.exists(files)) && all(mapply(\(table, file) {
    new <- tempfile(fileext = ".csv")
    on.exit(unlink(new))
    readr::write_excel_csv2(table, new)
    unname(tools::md5sum(new) == tools::md5sum(file))
  }, tables, files))
}


# Refuses other date formats: "01/02/2026" would silently become the year 1
.as_measurement_date <- function(data, column) {
  if (!column %in% names(data)) {
    cli::cli_abort("Die Datumsspalte {.val {column}} fehlt in den Daten.")
  }
  x <- data[[column]]
  if (inherits(x, c("Date", "POSIXt"))) {
    return(as.Date(x))
  }
  x <- as.character(x)
  if (!all(is.na(x) | grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}", x))) {
    cli::cli_abort(
      "Die Datumsspalte {.val {column}} braucht Werte im Format JJJJ-MM-TT."
    )
  }
  as.Date(x)
}
