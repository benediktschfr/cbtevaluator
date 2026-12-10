# Base R only has this from 4.4 on, the package supports R >= 4.1
`%||%` <- function(x, y) {
  if (is.null(x)) y else x
}
