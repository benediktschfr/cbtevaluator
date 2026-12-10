# The template is an inactive survey holding all questionnaires. Every new
# patient gets a copy of it. Which groups are switched on in the template is the
# default for new patients.

.template_title <- function() {
  Sys.getenv("CBT_VORLAGE", unset = "therapie-evaluation")
}


.find_template <- function(title = .template_title()) {
  surveys <- lime_list_surveys()
  id <- surveys$survey_id[surveys$title == title]
  if (length(id) != 1) {
    cli::cli_abort(c(
      "Vorlage {.val {title}} {if (length(id)) 'ist mehrfach vorhanden' else 'nicht gefunden'}.",
      "i" = "Mit der Umgebungsvariable {.envvar CBT_VORLAGE} lässt sich ein anderer Titel angeben."
    ))
  }
  id
}


# Question codes and group name of a LimeSurvey group file (.lsg)
.read_group_file <- function(file) {
  doc <- xml2::read_xml(file)
  rows <- xml2::xml_find_all(doc, "/document/questions/rows/row")
  field <- \(name) xml2::xml_text(xml2::xml_find_first(rows, name))
  name <- xml2::xml_text(xml2::xml_find_first(
    doc,
    "/document/group_l10ns/rows/row/group_name"
  ))

  list(name = name, codes = field("title")[field("parent_qid") == "0"])
}


# Top level questions with the group they belong to
.parent_questions <- function(survey_id) {
  result <- .lime("list_questions", iSurveyID = survey_id)
  status <- result[["status"]]
  if (!is.null(status)) {
    if (!grepl("no questions", status, ignore.case = TRUE)) {
      cli::cli_abort("Fragen konnten nicht abgerufen werden: {status}")
    }
    result <- list()
  }
  parent <- vapply(result, \(q) as.character(q$parent_qid %||% 0), character(1))
  result <- result[parent == "0"]

  data.frame(
    gid = vapply(result, \(q) as.integer(q$gid), integer(1)),
    code = vapply(result, \(q) q$title, character(1))
  )
}


# "Liebe Frau {LASTNAME}" written into the invitation only fits some patients;
# the salutation is stored with each participant instead
.salutation_pattern <-
  "(Liebe Frau|Lieber Herr|Liebe/r|Liebe\\(r\\)|Hallo) \\{(LASTNAME|FIRSTNAME)\\}"


.invitation_text <- function(survey_id) {
  result <- .lime(
    "get_language_properties",
    iSurveyID = survey_id,
    aSurveyLocaleSettings = list("surveyls_email_invite")
  )
  .check_status(result, "Einladungstext lesen")
  result[["surveyls_email_invite"]] %||% ""
}


#' Add questionnaires to the template survey
#'
#' Imports every LimeSurvey group file (`.lsg`) of a folder that the template
#' does not contain yet. Imported questionnaires are switched off, so new
#' patients only see them when chosen. A file counts as present if the template
#' already has all its question codes. A hard-coded salutation in the invitation
#' (`Liebe Frau {LASTNAME}`) is replaced by the placeholder `{ATTRIBUTE_1}`,
#' which [create_patient()] fills.
#'
#' @param dir Folder with `.lsg` files.
#' @param template Title of the template survey. Defaults to the environment
#'   variable `CBT_VORLAGE` or `"therapie-evaluation"`.
#' @param dry_run Logical. `TRUE` only reports what would happen.
#'
#' @return A list with `template`, `survey_id`, `salutation` (whether the
#'   invitation text was or would be changed) and `files`, a tibble with
#'   `file`, `name` and `status`: `"import"` (dry run), `"imported"`,
#'   `"present"`, `"overlap"` (some question codes exist, not imported) or
#'   `"failed"`.
#' @export
update_template <- function(
  dir = Sys.getenv("CBT_INSTRUMENTE"),
  template = .template_title(),
  dry_run = FALSE
) {
  if (!nzchar(dir) || !dir.exists(dir)) {
    cli::cli_abort(c(
      "Ordner mit Fragebögen nicht gefunden: {.file {dir}}",
      "i" = "Angeben oder als {.envvar CBT_INSTRUMENTE} setzen."
    ))
  }
  files <- list.files(dir, pattern = "\\.lsg$", full.names = TRUE, ignore.case = TRUE)

  .with_session(\() {
    survey_id <- .find_template(template)
    properties <- .lime(
      "get_survey_properties",
      iSurveyID = survey_id,
      aSurveySettings = list("active")
    )
    if (identical(properties[["active"]], "Y")) {
      cli::cli_abort(
        "Die Vorlage {.val {template}} ist aktiviert, in aktive Umfragen lässt sich nichts importieren."
      )
    }

    codes <- .parent_questions(survey_id)$code
    status <- character(length(files))
    name <- character(length(files))

    for (i in seq_along(files)) {
      group <- .read_group_file(files[[i]])
      name[[i]] <- group$name
      present <- group$codes %in% codes
      if (all(present)) {
        status[[i]] <- "present"
      } else if (any(present)) {
        status[[i]] <- "overlap"
      } else {
        status[[i]] <- if (dry_run) "import" else .import_group(survey_id, files[[i]])
        if (status[[i]] != "failed") {
          codes <- c(codes, group$codes)
        }
      }
    }

    text <- .invitation_text(survey_id)
    salutation <- grepl(.salutation_pattern, text)
    if (salutation && !dry_run) {
      result <- .lime(
        "set_language_properties",
        iSurveyID = survey_id,
        aSurveyLocaleData = list(surveyls_email_invite = sub(
          .salutation_pattern,
          "{ATTRIBUTE_1}",
          text
        ))
      )
      .check_status(result, "Einladungstext ändern")
    }

    list(
      template = template,
      survey_id = survey_id,
      salutation = salutation,
      files = tibble::tibble(file = basename(files), name = name, status = status)
    )
  })
}


# Import one group, switched off
.import_group <- function(survey_id, file) {
  gid <- .lime(
    "import_group",
    iSurveyID = survey_id,
    sImportData = base64enc::base64encode(file),
    sImportDataType = "lsg"
  )
  if (is.list(gid)) {
    cli::cli_warn("{basename(file)} nicht importiert: {gid[['status']]}")
    return("failed")
  }
  .set_relevance(gid, FALSE)
  "imported"
}
