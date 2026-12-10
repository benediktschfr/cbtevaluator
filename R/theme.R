# Colours after Edward Bulmer Natural Paint (Chatsworth Collection). The paint
# values were measured on the manufacturer's swatch photos; the hues are kept
# but lifted in chroma and lightness until neighbouring colours stay
# distinguishable, also with red-green colour blindness. The order is part of
# the palette.
.cbt_colours <- c(
  burlington = "#9F5533", dna = "#C79850", cyanotype = "#067D9E",
  faded_damask = "#B3B256", blue_john = "#913242", freudian = "#BF6242"
)

# Neutrals: Sekhmet as ink, the warm whites of the collection for lines
.cbt_neutrals <- list(
  ink = "#3A3633",
  paper = "#FFFFFF",
  grid = "#EEE9E1",
  border = "#D5CCBB",
  strip = "#F1ECE4"
)


# "Rubik" means the static files of the package: an installed variable Rubik
# would be drawn in its light weight. Other families are looked up as usual.
.cbt_font <- function(family) {
  if (family != "Rubik") {
    systemfonts::require_font(
      family,
      fallback = "sans",
      error = FALSE,
      verbose = FALSE
    )
    return(family)
  }

  name <- "Rubik cbt"
  if (!name %in% systemfonts::registry_fonts()$family) {
    file <- \(style) {
      system.file(
        "fonts",
        paste0("Rubik-", style, ".ttf"),
        package = "cbtevaluator",
        mustWork = TRUE
      )
    }
    systemfonts::register_font(
      name,
      plain = file("Regular"),
      bold = file("Bold"),
      italic = file("Italic"),
      bolditalic = file("BoldItalic")
    )
  }
  name
}


#' The cbtevaluator ggplot2 theme
#'
#' Based on [ggplot2::theme_light()]: axis titles sit at the start of their
#' axis (bottom of the y axis, left of the x axis), the legend is at the bottom
#' and the colours are inspired by the Chatsworth Collection of Edward Bulmer
#' Natural Paint. The font is Rubik, which ships with the package (SIL Open Font
#' License, see `fonts/OFL.txt`). It is available to graphics devices that use
#' systemfonts, such as ragg (used by [ggplot2::ggsave()] for PNG) and svglite.
#'
#' `use_cbt_theme()` makes it the default for all following plots, including
#' the discrete and continuous colour scales.
#'
#' @param base_size Base font size in points.
#' @param base_family Font family.
#'
#' @return `theme_cbt()` returns a theme. `use_cbt_theme()` invisibly returns
#'   the previous theme, to restore it with [ggplot2::set_theme()].
#' @export
#' @examples
#' \dontrun{
#' use_cbt_theme()
#' ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg, colour = factor(cyl))) +
#'   ggplot2::geom_point()
#' }
theme_cbt <- function(
  base_size = 11,
  base_family = "Rubik"
) {
  colours <- unname(.cbt_colours)
  neutral <- .cbt_neutrals

  base_family <- .cbt_font(base_family)

  ggplot2::theme_light(
    base_size = base_size,
    base_family = base_family,
    ink = neutral$ink,
    paper = neutral$paper,
    accent = colours[[1]]
  ) +
    ggplot2::theme_sub_axis_x(title = ggplot2::element_text(hjust = 0)) +
    ggplot2::theme_sub_axis_y(title = ggplot2::element_text(hjust = 0)) +
    ggplot2::theme_sub_legend(position = "bottom") +
    ggplot2::theme_sub_panel(
      grid.major = ggplot2::element_line(colour = neutral$grid),
      grid.minor = ggplot2::element_blank(),
      border = ggplot2::element_rect(colour = neutral$border, fill = NA)
    ) +
    ggplot2::theme_sub_strip(
      background = ggplot2::element_rect(
        fill = neutral$strip,
        colour = neutral$border
      ),
      text = ggplot2::element_text(colour = neutral$ink, hjust = 0)
    ) +
    ggplot2::theme(
      axis.ticks = ggplot2::element_line(colour = neutral$border),
      plot.title.position = "plot",
      geom = ggplot2::element_geom(
        ink = neutral$ink,
        paper = neutral$paper,
        accent = colours[[1]],
        linewidth = 0.7,
        pointsize = 2.2
      ),
      palette.colour.discrete = colours,
      palette.fill.discrete = colours,
      # one hue, light to dark
      palette.colour.continuous = c("#D3E3E8", "#067D9E", "#123C4A"),
      palette.fill.continuous = c("#D3E3E8", "#067D9E", "#123C4A")
    )
}


#' @rdname theme_cbt
#' @param ... Passed to `theme_cbt()`.
#' @export
use_cbt_theme <- function(...) {
  invisible(ggplot2::set_theme(theme_cbt(...)))
}
