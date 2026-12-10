#' Install the `cbt` command line tool
#'
#' `cbt` is the terminal interface for the daily routine: choose a patient,
#' evaluate, invite. It is a small Node.js program shipped with this package
#' that talks to R in the background. This function installs its dependencies
#' and registers the `cbt` command globally, so you can start it from any
#' terminal. It has to be run once after installing or updating the package.
#'
#' Node.js 20 or newer is needed for `cbt` (not for the R functions). If it is
#' missing, the function says where to get it.
#'
#' @param prefix Optional npm prefix for the global installation. Only useful
#'   for testing; leave it `NULL` normally.
#'
#' @return Invisibly `TRUE`.
#' @seealso [install_cbtevaluator_cli()] for the older Rapp based interface.
#' @export
install_cbt <- function(prefix = NULL) {
  status <- .node_status()
  if (status$state != "ok") {
    .abort_node(status)
  }
  cli::cli_alert_info("Node.js {status$version} gefunden.")

  dir <- system.file("cli", package = "cbtevaluator")
  if (!nzchar(dir)) {
    cli::cli_abort(c(
      "Das Verzeichnis {.file cli} fehlt im installierten Paket.",
      "i" = "Bitte das Paket neu installieren."
    ))
  }

  .run_npm(
    status$npm,
    c("install", "--omit=dev", "--no-audit", "--no-fund"),
    wd = dir,
    step = "Abh\u00e4ngigkeiten installieren"
  )
  .run_npm(
    status$npm,
    c(
      "install", "--global", "--no-audit", "--no-fund",
      if (!is.null(prefix)) c("--prefix", prefix),
      dir
    ),
    wd = dir,
    step = "cbt registrieren"
  )

  if (nzchar(Sys.which("cbt")) || !is.null(prefix)) {
    cli::cli_alert_success("Fertig. Starte {.code cbt} in einem Terminal.")
  } else {
    cli::cli_alert_warning(
      "Installiert, aber {.code cbt} wird im PATH noch nicht gefunden."
    )
    cli::cli_bullets(c(
      "i" = "Ein neues Terminal \u00f6ffnen hilft meistens.",
      "i" = "Sonst den Ordner von {.code npm prefix -g} (Linux/macOS: dessen Unterordner {.file bin}) zum PATH hinzuf\u00fcgen."
    ))
  }
  invisible(TRUE)
}


# Is a usable Node.js there? `version` is injectable for tests.
.node_status <- function(
  node = Sys.which("node"),
  npm = Sys.which("npm"),
  version = NULL
) {
  if (!nzchar(node) || !nzchar(npm)) {
    return(list(state = "missing"))
  }

  if (is.null(version)) {
    version <- tryCatch(
      suppressWarnings(
        system2(node, "--version", stdout = TRUE, stderr = FALSE)
      )[[1]],
      error = \(e) NA_character_
    )
  }
  major <- suppressWarnings(as.integer(sub("^v?([0-9]+)\\..*$", "\\1", version)))

  if (is.na(major)) {
    list(state = "missing")
  } else if (major < 20) {
    list(state = "old", version = version, node = node, npm = npm)
  } else {
    list(state = "ok", version = version, node = node, npm = npm)
  }
}


.abort_node <- function(status) {
  headline <- if (status$state == "old") {
    "Node.js {status$version} ist zu alt (ben\u00f6tigt wird Version 20 oder neuer)."
  } else {
    "Node.js wurde nicht gefunden."
  }

  cli::cli_abort(c(
    headline,
    "i" = "{.code cbt} braucht Node.js; die R-Funktionen des Pakets funktionieren auch ohne.",
    "*" = "Download (LTS-Version, Standardoptionen): {.url https://nodejs.org/en/download}",
    "*" = "Windows: {.code winget install OpenJS.NodeJS.LTS}",
    "*" = "macOS: {.code brew install node}",
    "*" = "Linux: Paketmanager oder {.url https://github.com/nvm-sh/nvm}",
    "i" = "Danach R neu starten und {.code cbtevaluator::install_cbt()} erneut ausf\u00fchren."
  ))
}


.run_npm <- function(npm, args, wd, step) {
  cli::cli_alert_info("{step} \u2026")
  old <- setwd(wd)
  on.exit(setwd(old))

  output <- suppressWarnings(
    system2(npm, shQuote(args), stdout = TRUE, stderr = TRUE)
  )
  if (!is.null(attr(output, "status")) && attr(output, "status") != 0) {
    cli::cli_abort(c(
      "npm ist fehlgeschlagen ({step}).",
      "x" = utils::tail(output, 6)
    ))
  }
  invisible(output)
}
