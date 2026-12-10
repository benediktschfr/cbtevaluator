# Bump when requests or responses change in a way the frontend must know about;
# the frontend (inst/cli/src/backend.js) checks it.
.protocol <- 3L

#' Run the JSON backend for the command line frontend
#'
#' Reads one JSON request per line from standard input and writes one JSON
#' response per line to standard output. Requests look like
#' `{"id": 1, "method": "ping", "params": {}}`, responses like
#' `{"id": 1, "ok": true, "result": ...}` or
#' `{"id": 1, "ok": false, "error": "..."}`. Warnings raised while handling a
#' request are returned as `warnings`. Everything else (messages, progress)
#' goes to standard error, so standard output stays machine readable.
#'
#' @param input,output Connections, mainly for testing.
#'
#' @return Nothing, runs until the input is closed.
#' @export
serve <- function(input = file("stdin"), output = stdout()) {
  open(input)
  on.exit({
    close(input)
    .close_session()
  })

  while (length(line <- readLines(input, n = 1, warn = FALSE)) > 0) {
    if (!nzchar(trimws(line))) {
      next
    }
    writeLines(.handle_line(line), output, useBytes = TRUE)
    flush(output)
  }
  invisible()
}


.to_json <- function(x) {
  as.character(jsonlite::toJSON(
    x,
    auto_unbox = TRUE,
    null = "null",
    na = "null",
    digits = NA
  ))
}


.handle_line <- function(line) {
  request <- tryCatch(
    jsonlite::fromJSON(line, simplifyVector = FALSE),
    error = \(e) NULL
  )
  if (is.null(request) || is.null(request$method)) {
    return(.to_json(list(
      id = NULL,
      ok = FALSE,
      error = "Ungueltige Anfrage (JSON mit 'method' erwartet)."
    )))
  }
  .to_json(.handle_request(request))
}


.handle_request <- function(request) {
  methods <- .backend_methods()
  method <- methods[[request$method]]
  if (is.null(method)) {
    return(list(
      id = request$id,
      ok = FALSE,
      error = paste0("Unbekannte Methode: ", request$method)
    ))
  }

  warnings <- character()
  result <- tryCatch(
    withCallingHandlers(
      list(ok = TRUE, result = method(request$params %||% list())),
      warning = \(w) {
        warnings <<- c(warnings, cli::ansi_strip(conditionMessage(w)))
        invokeRestart("muffleWarning")
      },
      message = \(m) {
        message(conditionMessage(m), appendLF = FALSE)
        invokeRestart("muffleMessage")
      }
    ),
    error = \(e) list(ok = FALSE, error = cli::ansi_strip(conditionMessage(e)))
  )

  c(list(id = request$id), result, list(warnings = I(warnings)))
}


.backend_methods <- function() {
  list(
    ping = \(p) {
      list(
        version = as.character(utils::packageVersion("cbtevaluator")),
        protocol = .protocol
      )
    },
    instruments = .method_instruments,
    check_file = .method_check_file,
    score_file = .method_score_file,
    patients = .method_patients,
    evaluate_patient = .method_evaluate_patient,
    invite_patient = .method_invite_patient,
    participants = .method_participants,
    groups = .method_groups,
    set_groups = .method_set_groups,
    template = .method_template,
    update_template = .method_update_template,
    create_patient = .method_create_patient
  )
}


.method_instruments <- function(params) {
  unname(lapply(instrument_registry(), \(a) {
    list(
      id = a$id,
      label = a$label,
      prefix = I(as.character(a$prefix)),
      items = length(.instrument_items(a)),
      values = I(as.numeric(a$values))
    )
  }))
}


.method_check_file <- function(params) {
  data <- .read_table(params$path)
  list(
    rows = nrow(data),
    columns = ncol(data),
    column_names = I(names(data)),
    instruments = .records(detect_instruments(data))
  )
}


.method_score_file <- function(params) {
  data <- .read_table(params$path)
  scores <- score_instruments(data, id = params$id, date = params$date)

  out <- params$out
  if (!is.null(out)) {
    readr::write_excel_csv2(scores, out)
  }

  list(
    rows = nrow(data),
    scores = nrow(scores),
    out = out,
    preview = .records(utils::head(scores, 50))
  )
}



.method_patients <- function(params) {
  .records(list_patients())
}


.method_evaluate_patient <- function(params) {
  evaluate_patient(
    survey_id = params$survey_id,
    title = params$title,
    out_dir = params$out_dir %||% getwd(),
    plots = params$plots %||% TRUE,
    only_new = isTRUE(params$only_new)
  )
}


.method_invite_patient <- function(params) {
  list(status = invite_patient(params$survey_id, first = isTRUE(params$first)))
}


.method_participants <- function(params) {
  participants <- list_participants(params$survey_id)
  if (identical(.with_session(\() .access_mode(params$survey_id)), "O")) {
    cli::cli_warn(
      "Die Umfrage ist offen: Sie lässt sich auch ohne Zugangscode ausfüllen."
    )
  }
  .records(participants)
}


.method_groups <- function(params) {
  .records(.sort_by_category(survey_groups(params$survey_id)))
}


.method_set_groups <- function(params) {
  .records(set_survey_groups(params$survey_id, unlist(params$groups)))
}


.method_template <- function(params) {
  .with_session(\() {
    survey_id <- .find_template()
    list(
      survey_id = survey_id,
      title = .template_title(),
      instrument_dir = Sys.getenv("CBT_INSTRUMENTE"),
      groups = .records(.sort_by_category(
        .add_categories(.list_groups(survey_id), survey_id)
      ))
    )
  })
}


.method_update_template <- function(params) {
  result <- update_template(
    dir = params$dir %||% Sys.getenv("CBT_INSTRUMENTE"),
    dry_run = isTRUE(params$dry_run)
  )
  result$files <- .records(result$files)
  result
}


.method_create_patient <- function(params) {
  result <- create_patient(
    lastname = params$lastname,
    firstname = params$firstname,
    email = params$email,
    salutation = params$salutation,
    groups = unlist(params$groups),
    invite = isTRUE(params$invite)
  )
  result$groups <- I(result$groups)
  result
}


# Read a CSV file, comma or semicolon separated
.read_table <- function(path) {
  if (is.null(path) || !file.exists(path)) {
    cli::cli_abort("Datei nicht gefunden: {.file {path}}")
  }
  header <- readLines(path, n = 1, warn = FALSE)
  semicolons <- lengths(regmatches(header, gregexpr(";", header)))
  commas <- lengths(regmatches(header, gregexpr(",", header)))

  if (semicolons > commas) {
    readr::read_csv2(path, show_col_types = FALSE)
  } else {
    readr::read_csv(path, show_col_types = FALSE)
  }
}


# Data frame to a list of row records, list columns become arrays
.records <- function(data) {
  lapply(seq_len(nrow(data)), \(i) {
    row <- lapply(data, \(column) {
      value <- column[[i]]
      if (is.data.frame(value)) {
        NULL
      } else if (is.list(column) || length(value) != 1) {
        I(as.vector(value))
      } else {
        value
      }
    })
    row[!vapply(row, is.null, logical(1))]
  })
}
