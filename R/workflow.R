#' List patients
#'
#' Patients are surveys whose title looks like `"Nachname, Vorname"`.
#'
#' @return A tibble with `survey_id` and `title`.
#' @export
list_patients <- function() {
  surveys <- .with_session(lime_list_surveys)
  surveys <- surveys[grepl(", ", surveys$title, fixed = TRUE), ]
  surveys[order(surveys$title), ]
}


# Cleaned responses of one survey, or NULL if nobody has answered yet
.export_clean <- function(survey_id) {
  response <- lime_call_api(
    "export_responses",
    list(
      iSurveyID = survey_id,
      sDocumentType = "csv",
      sCompletionStatus = "complete"
    )
  )

  text <- response |>
    .get_results() |>
    base64enc::base64decode() |>
    rawToChar()
  Encoding(text) <- "UTF-8"

  if (length(strsplit(text, "\n", fixed = TRUE)[[1]]) < 2) {
    return(NULL)
  }

  readr::read_csv2(
    I(text),
    name_repair = janitor::make_clean_names,
    show_col_types = FALSE,
    locale = readr::locale(decimal_mark = ",", grouping_mark = ".")
  ) |>
    dplyr::select(-dplyr::any_of(c(
      "lastpage", "startlanguage", "seed", "startdate", "datestamp", "token"
    ))) |>
    dplyr::rename(date = "submitdate") |>
    dplyr::mutate(date = lubridate::as_date(date)) |>
    dplyr::arrange(date)
}


#' Download, clean, score and plot one patient
#'
#' @param survey_id LimeSurvey survey ID of the patient.
#' @param title Patient name, used as folder name.
#' @param out_dir Directory in which the patient folder is created.
#' @param plots Create figures (only with more than one measurement)?
#' @param registry List of `cbt_instrument`.
#'
#' @return A list: `status` (`"ok"` or `"no_data"`), `folder`, `measurements`,
#'   `instruments` (detection report), `unrecognised` (column prefixes no
#'   instrument claimed), `summary` (last and previous value per scale) and
#'   `files`.
#' @export
evaluate_patient <- function(
  survey_id,
  title,
  out_dir = getwd(),
  plots = TRUE,
  registry = instrument_registry()
) {
  data <- .with_session(\() .export_clean(survey_id))
  if (is.null(data) || nrow(data) == 0) {
    return(list(status = "no_data", title = title, measurements = 0L))
  }

  detected <- detect_instruments(data, registry)
  scores <- score_instruments(data, id = "id", date = "date", registry = registry)

  folder <- file.path(out_dir, gsub("[<>:\"/\\\\|?*]", "_", title))
  dir.create(file.path(folder, "01-rohdaten"), recursive = TRUE, showWarnings = FALSE)
  dir.create(file.path(folder, "02-abbildungen"), showWarnings = FALSE)

  files <- c(
    file.path(folder, "01-rohdaten", "rohdaten.csv"),
    file.path(folder, "01-rohdaten", "auswertung.csv")
  )
  readr::write_excel_csv2(data, files[[1]])
  readr::write_excel_csv2(scores, files[[2]])

  figures <- character()
  if (plots && nrow(data) > 1 && nrow(scores) > 0) {
    figures <- .save_plots(scores, registry, file.path(folder, "02-abbildungen"))
  }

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


# Column prefixes that no instrument claimed (so the user knows what was skipped)
.unclaimed_prefixes <- function(data, detected) {
  claimed <- unlist(lapply(detected$columns[detected$status != "absent"], \(a) a$column))
  meta <- c("id", "date", "quota_exit")
  rest <- setdiff(names(data), c(claimed, meta))
  unique(sub("_?[0-9]+(_[0-9]+)?$", "", rest))
}


.summarise_scores <- function(scores, registry) {
  scores <- scores[!is.na(scores$score), ]
  key <- paste(scores$instrument, scores$scale)
  groups <- split(scores, factor(key, levels = unique(key)))

  unname(lapply(groups, \(d) {
    d <- d[order(d$date), ]
    n <- nrow(d)
    list(
      instrument = d$instrument[[1]],
      label = registry[[d$instrument[[1]]]]$label,
      scale = d$scale[[1]],
      scale_label = .scale_label(registry[[d$instrument[[1]]]], d$scale[[1]]),
      n = n,
      last_date = as.character(d$date[[n]]),
      last = d$score[[n]],
      previous = if (n > 1) d$score[[n - 1]]
    )
  }))
}


.save_plots <- function(scores, registry, dir) {
  if (!isTRUE(.state$themed) && requireNamespace("benelib", quietly = TRUE)) {
    try(benelib::use_carto_theme(), silent = TRUE)
    .state$themed <- TRUE
  }

  vapply(split(scores, scores$instrument), \(d) {
    file <- file.path(dir, paste0(d$instrument[[1]], ".png"))
    spec <- registry[[d$instrument[[1]]]]$plot
    # keep the order in which the instrument defines its scales
    d$scale <- factor(d$scale, levels = unique(d$scale))
    hlines <- if (!is.null(spec$hlines)) {
      ggplot2::geom_hline(yintercept = spec$hlines, linetype = "dashed")
    }
    plot <- ggplot2::ggplot(d, ggplot2::aes(date, score)) +
      hlines +
      ggplot2::geom_line() +
      ggplot2::geom_point() +
      ggplot2::expand_limits(y = spec$y_range %||% 0) +
      ggplot2::scale_x_date(labels = scales::label_date_short()) +
      ggplot2::facet_wrap(
        ~scale,
        scales = "free_y",
        labeller = ggplot2::as_labeller(\(x) {
          vapply(x, \(s) .scale_label(registry[[d$instrument[[1]]]], s), character(1))
        })
      ) +
      ggplot2::labs(
        x = "Datum",
        y = "Wert",
        title = registry[[d$instrument[[1]]]]$label
      )
    # thematic warns about already registered fonts, harmless
    suppressWarnings(
      ggplot2::ggsave(file, plot, width = 18, height = 10, units = "cm", dpi = 300)
    )
    file
  }, character(1), USE.NAMES = FALSE)
}


#' Send an invitation or reminder
#'
#' @param survey_id LimeSurvey survey ID of the patient.
#' @param first Logical, `TRUE` for the very first invitation, `FALSE` for a
#'   reminder to participants who were already invited.
#'
#' @return Invisibly the status text returned by LimeSurvey.
#' @export
invite_patient <- function(survey_id, first = FALSE) {
  .with_session(\() {
    response <- lime_call_api(
      "invite_participants",
      list(iSurveyID = survey_id, bEmail = first),
      ignore_status = TRUE
    )
    result <- .get_results(response)
    status <- if (is.list(result)) result$status else NULL

    if (!identical(status, "-1 left to send")) {
      cli::cli_abort(
        "Einladung nicht versendet: {status %||% 'unbekannte Antwort von LimeSurvey'}"
      )
    }
    invisible(status)
  })
}


# Display name of a scale: from the instrument spec, else the id with spaces
.scale_label <- function(instrument, scale) {
  label <- instrument$plot$scale_labels[scale]
  if (is.null(label) || is.na(label)) gsub("_", " ", scale) else unname(label)
}
