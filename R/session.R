.state <- new.env(parent = emptyenv())


# `~` differs between RStudio (Documents) and a terminal (user profile), so a
# CLI started from a terminal would not see the credentials set up in RStudio.
.load_credentials <- function() {
  vars <- c("LIM_URL", "LIM_USER", "LIM_PW")
  has_all <- \() all(nzchar(Sys.getenv(vars)))

  if (!has_all()) {
    home <- Sys.getenv("USERPROFILE", Sys.getenv("HOME"))
    candidates <- unique(c(
      path.expand("~/.Renviron"),
      file.path(home, "Documents", ".Renviron"),
      file.path(home, ".Renviron")
    ))
    for (file in candidates[file.exists(candidates)]) {
      readRenviron(file)
      if (has_all()) break
    }
  }

  if (!has_all()) {
    cli::cli_abort(c(
      "LimeSurvey-Zugangsdaten fehlen.",
      "i" = "Setze {.envvar LIM_URL}, {.envvar LIM_USER} und {.envvar LIM_PW} in {.file ~/.Renviron}."
    ))
  }
  invisible(TRUE)
}


.ensure_session <- function() {
  if (!isTRUE(.state$connected)) {
    .load_credentials()
    lime_get_session_key()
    .state$connected <- TRUE
  }
  invisible()
}


.close_session <- function() {
  if (isTRUE(.state$connected)) {
    try(lime_release_session_key(), silent = TRUE)
    .state$connected <- FALSE
  }
  invisible()
}


# Run `f` with an open session; reconnect once if LimeSurvey dropped it
.with_session <- function(f) {
  .ensure_session()
  tryCatch(
    f(),
    error = \(e) {
      if (grepl("session key", conditionMessage(e), ignore.case = TRUE)) {
        .state$connected <- FALSE
        .ensure_session()
        f()
      } else {
        stop(e)
      }
    }
  )
}
