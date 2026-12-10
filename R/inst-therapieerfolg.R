# Four single questions, reported as they are (no computation).
instrument_therapieerfolg <- function() {
  new_instrument(
    id = "therapieerfolg",
    label = "Therapieerfolg",
    category = "Therapieverlauf",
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
    plot = list(
      fun = .plot_therapieerfolg,
      scale_labels = c(
        therapieerfolg = "Therapieerfolg",
        belastung_arbeitausbildung = "Arbeit/Ausbildung",
        belastung_freizeitsozialleben = "Freizeit/Sozialleben",
        belastung_familienleben = "Familienleben/H\u00e4uslich"
      )
    )
  )
}


# Burden (0 to 100 %) next to therapy success (-100 to 100 %)
.plot_therapieerfolg <- function(scores, instrument) {
  scores$name <- .scale_factor(instrument, scores$scale)
  burden <- grepl("^belastung_", scores$scale)

  panel <- function(data, mapping, limits, title) {
    ggplot2::ggplot(data, mapping) +
      ggplot2::geom_line() +
      ggplot2::geom_point() +
      ggplot2::scale_x_date(labels = scales::label_date_short()) +
      ggplot2::scale_y_continuous(labels = scales::label_number(suffix = "%")) +
      ggplot2::expand_limits(y = limits) +
      ggplot2::labs(x = "Datum", y = NULL, colour = NULL, title = title)
  }

  left <- panel(
    scores[burden, ],
    ggplot2::aes(date, score, colour = name),
    c(0, 100),
    "Eingesch\u00e4tzte Belastung"
  ) +
    ggplot2::theme(
      legend.position = "bottom",
      legend.direction = "vertical"
    )
  right <- panel(
    scores[!burden, ],
    ggplot2::aes(date, score),
    c(-100, 100),
    "Eingesch\u00e4tzter Therapieerfolg"
  )

  patchwork::wrap_plots(left, right, ncol = 2)
}
