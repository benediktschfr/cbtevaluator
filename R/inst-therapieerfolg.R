# Four single questions, reported as they are (no computation).
instrument_therapieerfolg <- function() {
  new_instrument(
    id = "therapieerfolg",
    label = "Therapieerfolg",
    items = c(
      "therapieerfolg_1",
      "arbeitausbildung_1",
      "freizeitsozialleben_1",
      "familienleben_1"
    ),
    score = \(items) list(
      therapieerfolg = items$therapieerfolg_1,
      belastung_arbeitausbildung = items$arbeitausbildung_1,
      belastung_freizeitsozialleben = items$freizeitsozialleben_1,
      belastung_familienleben = items$familienleben_1
    ),
    plot = list(scale_labels = c(
      therapieerfolg = "Therapieerfolg",
      belastung_arbeitausbildung = "Belastung Arbeit/Ausb.",
      belastung_freizeitsozialleben = "Belastung Freizeit/Soz.",
      belastung_familienleben = "Belastung Familie"
    ))
  )
}
