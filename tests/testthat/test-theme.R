test_that("theme_cbt places titles and legend as intended", {
  theme <- theme_cbt()

  expect_equal(ggplot2::calc_element("axis.title.x.bottom", theme)$hjust, 0)
  expect_equal(ggplot2::calc_element("axis.title.y.left", theme)$hjust, 0)
  expect_equal(theme$legend.position, "bottom")
})

test_that("use_cbt_theme sets the theme and returns the old one", {
  before <- ggplot2::get_theme()
  withr::defer(ggplot2::set_theme(before))

  old <- use_cbt_theme()

  expect_identical(old, before)
  plot <- ggplot2::ggplot(
    data.frame(x = 1:2, g = c("a", "b")),
    ggplot2::aes(x, x, colour = g)
  ) +
    ggplot2::geom_point()
  expect_equal(
    unique(ggplot2::layer_data(plot)$colour),
    unname(.cbt_colours[1:2])
  )
})

test_that("writing figures leaves the user's theme alone", {
  before <- ggplot2::get_theme()
  data <- fake_items("gad7", 7)
  data$date <- as.Date("2026-01-01") + 30 * 0:2

  evaluate_data(data, "x", out_dir = withr::local_tempdir())

  expect_identical(ggplot2::get_theme(), before)
})
