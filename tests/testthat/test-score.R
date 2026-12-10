test_that("sum scores are returned in long format with id and date", {
  data <- fake_items("gad7", 7, values = c(0, 1, 2, 3))
  data$pid <- c("a", "a", "a")
  data$when <- as.Date("2026-01-01") + 0:2

  scores <- score_instruments(data, id = "pid", date = "when")

  expect_named(scores, c("row", "id", "date", "instrument", "scale", "score"))
  expect_equal(unique(scores$instrument), "gad_7")
  expect_equal(scores$score, rowSums(data[paste0("gad7_", 1:7)]))
})

test_that("LSAS subscales and total are computed", {
  data <- tibble::as_tibble(
    stats::setNames(
      rep(list(c(1, 2)), 48),
      sprintf("lsas_%d_%d", rep(1:24, each = 2), rep(1:2, 24))
    )
  )

  scores <- score_instruments(data)
  value <- \(s) scores$score[scores$scale == s]

  expect_equal(value("fear_anxiety"), c(24, 48))
  expect_equal(value("avoidance"), c(24, 48))
  expect_equal(value("total"), c(48, 96))
})

test_that("partial instruments are skipped with a warning unless allowed", {
  data <- fake_items("gad7", 5)

  expect_snapshot(scores <- score_instruments(data))
  expect_equal(nrow(scores), 0)
  expect_true(all(is.na(score_instruments(data, allow_partial = TRUE)$score)))
})

test_that("a registry without names is matched by instrument id", {
  data <- fake_items("gad7", 7)
  registry <- unname(list(instrument_gad_7()))

  expect_equal(unique(score_instruments(data, registry = registry)$instrument), "gad_7")
})
