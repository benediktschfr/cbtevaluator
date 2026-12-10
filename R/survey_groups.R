# A questionnaire in a survey is a question group. Relevance "0" hides a group
# from the participant, which LimeSurvey allows in active surveys too; answers
# given earlier stay in the data.

#' Questionnaires in a patient's survey
#'
#' Lists the question groups of a survey, whether participants currently see
#' them and which area they belong to. The area is found by the question codes
#' of the group; groups without a known instrument are `"Sonstige"`.
#'
#' @param survey_id LimeSurvey survey ID.
#'
#' @return A tibble with `gid`, `name`, `active`, `relevance` and `category`, in
#'   the order of the survey.
#' @export
survey_groups <- function(survey_id) {
  .with_session(\() .add_categories(.list_groups(survey_id), survey_id))
}


.add_categories <- function(groups, survey_id) {
  questions <- .parent_questions(survey_id)
  groups$category <- vapply(
    groups$gid,
    \(gid) .code_category(questions$code[questions$gid == gid]),
    character(1)
  )
  groups
}


# Area of the instrument whose naming the question codes follow: `gad7`,
# `bdi1` ... `bdi21`, `therapieerfolg`
.code_category <- function(codes, registry = instrument_registry()) {
  codes <- .normalize_names(codes)
  stems <- lapply(registry, \(a) c(a$prefix, sub("_[0-9]+$", "", a$items)))
  for (candidate in list(codes, sub("_?[0-9]+$", "", codes))) {
    for (i in seq_along(registry)) {
      if (any(candidate %in% stems[[i]])) {
        return(registry[[i]]$category)
      }
    }
  }
  "Sonstige"
}


# Groups sorted by area, within an area as in the survey
.sort_by_category <- function(groups) {
  rank <- match(groups$category, .category_order, nomatch = length(.category_order) + 1)
  groups[order(rank), ]
}


.list_groups <- function(survey_id) {
  result <- .lime("list_groups", iSurveyID = survey_id)
  status <- result[["status"]]
  if (!is.null(status)) {
    if (!grepl("no groups", status, ignore.case = TRUE)) {
      cli::cli_abort("Fragebögen konnten nicht abgerufen werden: {status}")
    }
    result <- list()
  }

  order <- vapply(result, \(g) as.integer(g$group_order), integer(1))
  result <- result[order(order)]
  relevance <- vapply(result, \(g) g$grelevance %||% "", character(1))

  tibble::tibble(
    gid = vapply(result, \(g) as.integer(g$gid), integer(1)),
    name = vapply(result, \(g) g$group_name %||% "", character(1)),
    active = relevance != "0",
    relevance = relevance
  )
}


#' Choose which questionnaires a patient sees
#'
#' Switches the named question groups on and all others off. Nothing is
#' deleted: answers given earlier stay, and a questionnaire can be switched on
#' again any time. Takes effect the next time the patient opens the survey.
#'
#' @param survey_id LimeSurvey survey ID.
#' @param groups Names of the question groups to show.
#'
#' @return Invisibly the groups of the survey after the change (`gid`, `name`,
#'   `active`, `relevance`).
#' @export
set_survey_groups <- function(survey_id, groups) {
  .with_session(\() .set_groups(survey_id, groups))
}


.set_groups <- function(survey_id, groups) {
  groups <- as.character(unlist(groups))
  current <- .list_groups(survey_id)
  .check_group_names(groups, current$name)

  wanted <- current$name %in% groups
  change <- which(wanted != current$active)

  # a hand-written condition would be lost when switching the group off
  custom <- change[!current$relevance[change] %in% c("", "0", "1")]
  if (length(custom) > 0) {
    cli::cli_abort(c(
      "Nicht geändert: {current$name[custom]} hat in LimeSurvey eine eigene Bedingung.",
      "i" = "Bitte diese Gruppe direkt in LimeSurvey schalten."
    ))
  }

  for (i in change) {
    .set_relevance(current$gid[[i]], wanted[[i]])
  }
  current$active <- wanted
  current$relevance[change] <- ifelse(wanted[change], "1", "0")
  invisible(current)
}


.check_group_names <- function(groups, available) {
  if (length(groups) == 0) {
    cli::cli_abort("Mindestens ein Fragebogen muss aktiv bleiben.")
  }
  unknown <- setdiff(groups, available)
  if (length(unknown) > 0) {
    cli::cli_abort(c(
      "Unbekannte Fragebögen: {unknown}",
      "i" = "Vorhanden sind: {available}"
    ))
  }
}


.set_relevance <- function(gid, active) {
  result <- .lime(
    "set_group_properties",
    iGroupID = gid,
    aGroupData = list(grelevance = if (active) "1" else "0")
  )
  .check_status(result, "Fragebogen umschalten")
  if (isFALSE(result[["grelevance"]])) {
    cli::cli_abort("LimeSurvey hat die Änderung abgelehnt.")
  }
}
