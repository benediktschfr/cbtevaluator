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
#' Downloads the completed responses of a LimeSurvey survey and hands them to
#' [evaluate_data()].
#'
#' @param survey_id LimeSurvey survey ID of the patient.
#' @inheritParams evaluate_data
#'
#' @inherit evaluate_data return
#' @export
evaluate_patient <- function(
  survey_id,
  title,
  out_dir = getwd(),
  plots = TRUE,
  registry = instrument_registry(),
  only_new = FALSE
) {
  data <- .with_session(\() .export_clean(survey_id))
  evaluate_data(
    data,
    title,
    out_dir = out_dir,
    plots = plots,
    registry = registry,
    only_new = only_new
  )
}


# Column prefixes that no instrument claimed (so the user knows what was skipped)
.unclaimed_prefixes <- function(data, detected, meta = c("id", "date")) {
  claimed <- unlist(lapply(detected$columns[detected$status != "absent"], \(a) a$column))
  rest <- setdiff(names(data), c(claimed, meta, "quota_exit"))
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
