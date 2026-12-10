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


#' Send an invitation
#'
#' @param survey_id LimeSurvey survey ID of the patient.
#' @param first Logical. `TRUE` sends the invitation to participants who have
#'   not been invited yet, `FALSE` sends it again to those who have.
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
    .check_invitation(.get_results(response))
  })
}


# LimeSurvey answers with one entry per recipient and a status like
# "-1 left to send", whose number depends on how many participants there are
.check_invitation <- function(result) {
  status <- if (is.list(result)) result$status
  if (is.null(status) || !grepl("^-?[0-9]+ left to send$", status)) {
    cli::cli_abort(
      "Einladung nicht versendet: {status %||% 'unbekannte Antwort von LimeSurvey'}"
    )
  }

  failed <- Filter(\(a) is.list(a) && identical(a$status, "fail"), result)
  if (length(failed) > 0) {
    who <- vapply(failed, \(a) a$email %||% a$name %||% "?", character(1))
    cli::cli_abort("Nicht an alle versendet, fehlgeschlagen: {who}")
  }
  invisible(status)
}
