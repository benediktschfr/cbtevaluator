# One figure per instrument, written as PNG
.save_plots <- function(scores, registry, dir) {
  # the theme applies while writing only, the user's own stays untouched
  old <- ggplot2::set_theme(theme_cbt())
  on.exit(ggplot2::set_theme(old))

  # rounds in which a questionnaire was switched off have no score: skip them,
  # so lines connect and a never answered instrument gets no figure
  scores <- scores[!is.na(scores$score), ]

  vapply(split(scores, scores$instrument), \(d) {
    instrument <- registry[[d$instrument[[1]]]]
    file <- file.path(dir, paste0(d$instrument[[1]], ".png"))
    fun <- instrument$plot$fun %||% .plot_scales
    suppressWarnings(
      ggplot2::ggsave(
        file,
        fun(d, instrument),
        width = 18,
        height = instrument$plot$height %||% 10,
        units = "cm",
        dpi = 300
      )
    )
    file
  }, character(1), USE.NAMES = FALSE)
}


# Generic figure: one panel per scale, each showing its full possible range
.plot_scales <- function(scores, instrument) {
  # keep the order in which the instrument defines its scales
  present <- unique(scores$scale)
  scores$scale <- factor(scores$scale, levels = present)
  spec <- instrument$plot

  limits <- do.call(rbind, lapply(present, \(s) {
    range <- if (is.list(spec$y_range)) spec$y_range[[s]] else spec$y_range
    data.frame(scale = factor(s, levels = present), score = range %||% 0)
  }))

  hlines <- if (!is.null(spec$hlines)) {
    ggplot2::geom_hline(yintercept = spec$hlines, linetype = "dashed")
  }

  ggplot2::ggplot(scores, ggplot2::aes(date, score)) +
    ggplot2::geom_blank(
      ggplot2::aes(y = score),
      data = limits,
      inherit.aes = FALSE
    ) +
    hlines +
    ggplot2::geom_line() +
    ggplot2::geom_point() +
    ggplot2::scale_x_date(labels = scales::label_date_short()) +
    ggplot2::facet_wrap(
      ~scale,
      scales = "free_y",
      labeller = ggplot2::as_labeller(\(x) {
        vapply(x, \(s) .scale_label(instrument, s), character(1))
      })
    ) +
    ggplot2::labs(x = "Datum", y = "Wert", title = instrument$label)
}


# Display name of a scale: from the instrument spec, else the id with spaces
.scale_label <- function(instrument, scale) {
  label <- instrument$plot$scale_labels[scale]
  if (!is.null(label) && !is.na(label)) {
    unname(label)
  } else if (scale == "total") {
    "Gesamtwert"
  } else {
    gsub("_", " ", scale)
  }
}


# Scales as a factor of display names, in the order of the scores
.scale_factor <- function(instrument, scale) {
  ids <- unique(scale)
  labels <- vapply(ids, \(s) .scale_label(instrument, s), character(1))
  factor(scale, levels = ids, labels = labels)
}
