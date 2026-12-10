#' All registered instruments
#'
#' Every function named `instrument_<id>()` in the package namespace that
#' returns a `cbt_instrument` is part of the registry. Adding an instrument
#' therefore only requires a new file `R/inst-<id>.R`.
#'
#' @return A named list of `cbt_instrument` objects.
#' @export
instrument_registry <- function() {
  ns <- topenv(environment(instrument_registry))
  constructors <- ls(ns, pattern = "^instrument_[a-z0-9_]+$")
  constructors <- setdiff(constructors, "instrument_registry")

  instruments <- lapply(constructors, \(a) get(a, envir = ns)())
  names(instruments) <- vapply(instruments, \(a) a$id, character(1))
  instruments
}
