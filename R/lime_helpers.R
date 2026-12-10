# One LimeSurvey call, returning the result as it comes. Most methods report
# problems as a status inside the result, see .check_status().
.lime <- function(method, ...) {
  .get_results(lime_call_api(method, list(...), ignore_status = TRUE))
}


.check_status <- function(result, action) {
  status <- if (is.list(result)) result[["status"]]
  if (!is.null(status) && status != "OK") {
    reason <- paste(c(status, result[["error"]]), collapse = ", ")
    cli::cli_abort("{action} fehlgeschlagen: {reason}")
  }
  invisible(result)
}


# "C" = only with an access code, "O" = anyone with the link; NULL on servers
# that do not know the setting
.access_mode <- function(survey_id) {
  .lime(
    "get_survey_properties",
    iSurveyID = survey_id,
    aSurveySettings = list("access_mode")
  )[["access_mode"]]
}
