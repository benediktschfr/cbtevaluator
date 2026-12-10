# Areas in the order in which they are listed
.category_order <- c(
  "Depression", "Angst", "Zwang und Trauma", "Allgemein und Funktionsniveau",
  "Pers\u00f6nlichkeit und transdiagnostisch", "Essen", "Sucht",
  "Schlaf und ADHS", "Therapieverlauf"
)


# Markdown overview of all registered instruments, written to INSTRUMENTS.md.
# Regenerate after adding an instrument:
#   devtools::load_all(); writeLines(.instrument_overview(), "INSTRUMENTS.md", useBytes = TRUE)
.instrument_overview <- function(registry = instrument_registry()) {
  categories <- vapply(registry, \(a) a$category, character(1))
  groups <- c(intersect(.category_order, categories), setdiff(categories, .category_order))

  coding <- \(x) {
    if (is.null(x$values)) {
      "frei"
    } else if (length(x$values) > 2 && all(diff(x$values) == 1)) {
      paste0(min(x$values), "\u2013", max(x$values))
    } else {
      paste(x$values, collapse = ", ")
    }
  }
  scales <- \(x) {
    # score one empty row to learn the scale names
    items <- .instrument_items(x)
    empty <- tibble::as_tibble(
      stats::setNames(rep(list(NA_real_), length(items)), items)
    )
    ids <- names(x$score(empty))
    paste(vapply(ids, \(s) .scale_label(x, s), character(1)), collapse = ", ")
  }
  columns <- \(x) {
    if (!is.null(x$items)) {
      return(paste0("`", x$items, "`", collapse = ", "))
    }
    items <- .instrument_items(x)
    paste0("`", items[[1]], "` \u2026 `", items[[length(items)]], "`")
  }

  sections <- lapply(groups, \(group) {
    members <- registry[categories == group]
    members <- members[order(vapply(members, \(a) a$label, character(1)), method = "radix")]
    rows <- vapply(members, \(x) {
      paste0(
        "| ", x$label, " | `", x$id, "` | ", length(.instrument_items(x)),
        " | ", coding(x), " | ", scales(x), " | ", columns(x), " |"
      )
    }, character(1))
    c(
      paste("##", group), "",
      "| Instrument | K\u00fcrzel | Items | Antwortwerte | Skalen | Spalten |",
      "|---|---|---|---|---|---|",
      unname(rows), ""
    )
  })

  c(
    "# Implementierte Frageb\u00f6gen", "",
    paste0(length(registry), " Instrumente. Diese Seite wird aus den Definitionen in `R/inst-*.R` erzeugt (siehe `R/overview.R`)."),
    "",
    "- **Antwortwerte** sind die Zahlen, die in den Daten stehen m\u00fcssen. Die Umfrage muss genauso codiert sein; eine verschobene Codierung (z. B. 1\u20134 statt 0\u20133) kann zu falschen Werten f\u00fchren.",
    "- Die Auswertungsregeln stehen mit Anmerkungen in der jeweiligen Datei. Bitte vor klinischer Verwendung mit dem Manual abgleichen.",
    "- Das Paket enth\u00e4lt nur die Auswertung, keine Itemtexte. Die Nutzungsrechte je Fragebogen sind selbst zu kl\u00e4ren.",
    "",
    unlist(sections)
  )
}
