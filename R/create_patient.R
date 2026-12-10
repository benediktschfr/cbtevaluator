#' Set up the survey for a new patient
#'
#' Copies the template survey, names it `"Lastname, Firstname"`, activates it
#' in closed access mode (only with an access code) and adds the patient as the
#' only participant, with a generated code. The salutation is stored in the
#' participant's `ATTRIBUTE_1`, which the invitation text can use.
#'
#' @param lastname,firstname Name of the patient.
#' @param email E-mail address for the invitations.
#' @param salutation First line of the invitation, such as `"Liebe Frau Muster"`,
#'   without the comma.
#' @param groups Names of the questionnaires to show, `NULL` keeps the choice of
#'   the template.
#' @param invite Logical. `TRUE` also sends the first invitation.
#' @param uses How often the access code can be used to fill in the survey.
#' @inheritParams update_template
#'
#' @return A list with `survey_id`, `title`, `groups` (the active
#'   questionnaires) and `invited`.
#' @export
create_patient <- function(
  lastname,
  firstname,
  email,
  salutation,
  groups = NULL,
  invite = FALSE,
  template = .template_title(),
  uses = 100
) {
  lastname <- .required(lastname, "Nachname")
  firstname <- .required(firstname, "Vorname")
  email <- .required(email, "E-Mail")
  salutation <- sub("[ ,]+$", "", .required(salutation, "Anrede"))
  if (!grepl("^[^@[:space:]]+@[^@[:space:]]+\\.[^@[:space:]]+$", email)) {
    cli::cli_abort("Das ist keine gültige E-Mail-Adresse: {email}")
  }
  title <- paste0(lastname, ", ", firstname)

  patient <- .with_session(\() {
    if (title %in% lime_list_surveys()$title) {
      cli::cli_abort("Es gibt bereits eine Umfrage {.val {title}}.")
    }
    template_id <- .find_template(template)
    available <- .list_groups(template_id)
    if (!is.null(groups)) {
      .check_group_names(unlist(groups), available$name)
    }
    if (!grepl("{ATTRIBUTE_1}", .invitation_text(template_id), fixed = TRUE)) {
      cli::cli_warn(
        "Der Einladungstext der Vorlage enthält kein {{ATTRIBUTE_1}}, die Anrede wird nicht verwendet."
      )
    }

    copy <- .lime("copy_survey", iSurveyID_org = template_id, sNewname = title)
    .check_status(copy, "Vorlage kopieren")
    survey_id <- as.character(copy[["newsid"]])

    active <- tryCatch(
      .prepare_survey(survey_id, groups, list(
        firstname = firstname,
        lastname = lastname,
        email = email,
        language = "de",
        usesleft = uses,
        attribute_1 = salutation
      )),
      error = \(e) {
        cli::cli_abort(
          c(
            "Die Umfrage {survey_id} wurde angelegt, aber nicht fertig eingerichtet.",
            "i" = "Bitte in LimeSurvey prüfen oder löschen."
          ),
          parent = e
        )
      }
    )
    list(survey_id = survey_id, title = title, groups = active)
  })

  patient$invited <- FALSE
  if (invite) {
    # the patient exists at this point, so a failed mail is only a warning
    patient$invited <- tryCatch(
      {
        invite_patient(patient$survey_id, first = TRUE)
        TRUE
      },
      error = \(e) {
        cli::cli_warn(c(
          "Angelegt, aber die Einladung wurde nicht versendet.",
          "x" = conditionMessage(e)
        ))
        FALSE
      }
    )
  }
  patient
}


.required <- function(x, what) {
  x <- trimws(x %||% "")
  if (length(x) != 1 || !nzchar(x)) {
    cli::cli_abort("{what} fehlt.")
  }
  x
}


# Turn a fresh copy of the template into a patient's survey; returns the names
# of the active questionnaires
.prepare_survey <- function(survey_id, groups, participant) {
  current <- if (is.null(groups)) {
    .list_groups(survey_id)
  } else {
    .set_groups(survey_id, groups)
  }

  # the copy takes over the access mode of the template, which may be open
  .check_status(
    .lime(
      "set_survey_properties",
      iSurveyID = survey_id,
      aSurveyData = list(access_mode = "C")
    ),
    "Zugang beschränken"
  )

  # without a date stamp LimeSurvey records no submission dates
  .check_status(
    .lime(
      "activate_survey",
      iSurveyID = survey_id,
      userActivationSettings = list(datestamp = "Y", anonymized = "N", ipaddr = "N")
    ),
    "Umfrage aktivieren"
  )
  .check_status(
    .lime("activate_tokens", iSurveyID = survey_id, aAttributeFields = list(1L)),
    "Teilnehmerliste anlegen"
  )

  added <- .lime(
    "add_participants",
    iSurveyID = survey_id,
    aParticipantData = list(participant),
    bCreateToken = TRUE
  )
  .check_status(added, "Teilnehmer anlegen")
  errors <- added[[1]][["errors"]]
  if (!is.null(errors)) {
    cli::cli_abort("Teilnehmer nicht angelegt: {unlist(errors)}")
  }
  if (!nzchar(added[[1]][["token"]] %||% "")) {
    cli::cli_abort("Es wurde kein Zugangscode erzeugt.")
  }
  # LimeSurvey does not complain about every ignored setting, so look again
  if (!identical(.access_mode(survey_id), "C")) {
    cli::cli_abort("Die Umfrage ist nicht auf geschlossenen Zugang gestellt.")
  }

  current$name[current$active]
}
