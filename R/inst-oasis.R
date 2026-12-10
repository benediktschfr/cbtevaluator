# Sum of five items.
instrument_oasis <- function() {
  new_instrument(
    id = "oasis",
    label = "OASIS (Angst: Schwere und Beeintr\u00e4chtigung)",
    category = "Angst",
    prefix = "oasis",
    dims = 5,
    values = 0:4,
    score = score_sum()
  )
}
