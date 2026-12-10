#' Who would receive an invitation?
#'
#' Lists the participants of a patient's survey and when they were last
#' written to, to check before calling [invite_patient()].
#'
#' @param survey_id LimeSurvey survey ID of the patient.
#'
#' @return A tibble with `name`, `email`, `email_ok`, `invited` and `reminded`
#'   (date and time as text, `NA` if never) and `reminder_count`. No rows if
#'   the survey has no participants.
#' @export
list_participants <- function(survey_id) {
  result <- .with_session(\() {
    .get_results(lime_call_api(
      "list_participants",
      list(
        iSurveyID = survey_id,
        iStart = 0,
        iLimit = 100,
        bUnused = FALSE,
        aAttributes = I(c("sent", "remindersent", "remindercount", "emailstatus"))
      ),
      ignore_status = TRUE
    ))
  })

  status <- result[["status"]]
  if (!is.null(status)) {
    if (!grepl("no (survey )?participants", status, ignore.case = TRUE)) {
      cli::cli_abort("Teilnehmer konnten nicht abgerufen werden: {status}")
    }
    result <- list()
  }

  text <- \(x) if (is.null(x)) "" else as.character(x)
  # LimeSurvey writes "N" for "not yet"
  when <- \(x) if (text(x) %in% c("", "N")) NA_character_ else text(x)
  column <- \(f, type) vapply(result, f, type)

  tibble::tibble(
    name = column(\(a) trimws(paste(
      text(a$participant_info$firstname),
      text(a$participant_info$lastname)
    )), character(1)),
    email = column(\(a) text(a$participant_info$email), character(1)),
    email_ok = column(\(a) identical(a$emailstatus, "OK"), logical(1)),
    invited = column(\(a) when(a$sent), character(1)),
    reminded = column(\(a) when(a$remindersent), character(1)),
    reminder_count = column(\(a) as.integer(a$remindercount %||% 0), integer(1))
  )
}
