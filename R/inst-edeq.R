# Eating Disorder Examination-Questionnaire (EDE-Q), 28 items.
# Rules (German manual): subscale mean = sum of items / number of items, only
# if at most half of the subscale's items are missing; global = mean of the four
# subscale means, only if at most one subscale mean is missing; items 13-18
# (core behaviours) are interpreted on item level.
# Item-to-subscale assignment follows the standard EDE-Q scoring sheet; item 8
# counts towards both Weight and Shape Concern. Verify against the
# Auswertungsbogen of the version you use.
instrument_ede_q <- function() {
  subscales <- list(
    restraint = 1:5,
    eating_concern = c(7, 9, 19, 20, 21),
    weight_concern = c(8, 12, 22, 24, 25),
    shape_concern = c(6, 8, 10, 11, 23, 26, 27, 28)
  )
  behaviour_items <- 13:18

  new_instrument(
    id = "ede_q",
    label = "Eating Disorder Examination-Questionnaire",
    category = "Essen",
    prefix = "edeq",
    dims = 28,
    values = 0:6,
    value_items = paste0("edeq_", setdiff(1:28, behaviour_items)),
    block = TRUE,
    score = function(items) {
      means <- lapply(subscales, \(i) {
        .score_rows(items[paste0("edeq_", i)], fun = "mean", max_missing = 0.5)
      })
      matrix_means <- do.call(cbind, means)

      global <- .score_rows(
        tibble::as_tibble(matrix_means, .name_repair = "minimal"),
        fun = "mean",
        max_missing = 0.25
      )

      behaviour <- lapply(behaviour_items, \(i) items[[paste0("edeq_", i)]])
      names(behaviour) <- paste0("item_", behaviour_items)

      c(means, list(global = global), behaviour)
    },
    plot = list(
      fun = .plot_ede_q,
      height = 20,
      scale_labels = c(
        restraint = "Gez\u00fcgeltes Essen",
        eating_concern = "Essensbezogene Sorgen",
        weight_concern = "Gewichtssorgen",
        shape_concern = "Figursorgen",
        global = "Gesamtwert",
        item_13 = "H\u00e4ufigkeit viel Nahrung",
        item_14 = "H\u00e4ufigkeit Essanf\u00e4lle",
        item_15 = "Tage mit Essanf\u00e4llen",
        item_16 = "H\u00e4ufigkeit Erbrechen",
        item_17 = "H\u00e4ufigkeit Abf\u00fchrmittel",
        item_18 = "H\u00e4ufigkeit Sport"
      )
    )
  )
}


# Subscales and global score together, core behaviours item by item
.plot_ede_q <- function(scores, instrument) {
  scores$name <- .scale_factor(instrument, scores$scale)
  behaviour <- grepl("^item_", scores$scale)

  top <- ggplot2::ggplot(
    scores[!behaviour, ],
    ggplot2::aes(date, score, colour = name)
  ) +
    ggplot2::geom_line() +
    ggplot2::geom_point() +
    ggplot2::scale_x_date(labels = scales::label_date_short()) +
    ggplot2::expand_limits(y = c(0, 6)) +
    ggplot2::labs(x = NULL, y = "Mittelwert", colour = NULL)

  if (!any(behaviour)) {
    return(top + ggplot2::labs(x = "Datum", title = instrument$label))
  }

  bottom <- ggplot2::ggplot(scores[behaviour, ], ggplot2::aes(date, score)) +
    ggplot2::geom_line() +
    ggplot2::geom_point() +
    ggplot2::scale_x_date(labels = scales::label_date_short()) +
    ggplot2::expand_limits(y = 0) +
    ggplot2::facet_wrap(~name, ncol = 2) +
    ggplot2::labs(x = "Datum", y = "H\u00e4ufigkeit")

  patchwork::wrap_plots(top, bottom, ncol = 1, heights = c(2, 3)) +
    patchwork::plot_annotation(title = instrument$label)
}
