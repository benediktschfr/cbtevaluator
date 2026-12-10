# Items 16 and 18 offer codes like "1a"/"1b" (more/less sleep or appetite);
# both variants score the number.
instrument_bdi_ii <- function() {
  new_instrument(
    id = "bdi_ii",
    label = "Beck Depression Inventory - II",
    category = "Depression",
    prefix = "bdi",
    dims = 21,
    values = 0:3,
    coerce = \(x) suppressWarnings(readr::parse_number(as.character(x))),
    score = score_sum()
  )
}
