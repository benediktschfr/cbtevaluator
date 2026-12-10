edeq_data <- function(rows = 2, block = "edeq1_") {
  items <- lapply(1:28, \(i) rep(2, rows))
  names(items) <- paste0(block, 1:28)
  items <- tibble::as_tibble(items)
  items[[paste0(block, 15)]] <- rep_len(c(10, 0), rows)
  items
}

scale_of <- \(scores, s) scores$score[scores$scale == s]

test_that("EDE-Q is detected with LimeSurvey block numbers", {
  detected <- detect_instruments(edeq_data())
  expect_equal(detected$status[detected$instrument == "ede_q"], "complete")

  detected <- detect_instruments(edeq_data(block = "edeq_"))
  expect_equal(detected$status[detected$instrument == "ede_q"], "complete")
})

test_that("count items 13-18 do not trigger the value check", {
  data <- edeq_data()
  data$edeq1_13 <- c(25, 3)

  detected <- detect_instruments(data)
  expect_equal(detected$status[detected$instrument == "ede_q"], "complete")
})

test_that("EDE-Q subscale means and global are computed", {
  data <- edeq_data()
  data$edeq1_1 <- c(0, 6)
  scores <- score_instruments(data)

  expect_equal(scale_of(scores, "restraint"), c((0 + 2 * 4) / 5, (6 + 2 * 4) / 5))
  expect_equal(scale_of(scores, "eating_concern"), c(2, 2))
  expect_equal(scale_of(scores, "global"), c(mean(c(1.6, 2, 2, 2)), mean(c(2.8, 2, 2, 2))))
  expect_equal(scale_of(scores, "item_15"), c(10, 0))
})

test_that("item 8 counts for weight and shape concern", {
  data <- edeq_data(rows = 1)
  data$edeq1_8 <- 6
  scores <- score_instruments(data)

  expect_equal(scale_of(scores, "weight_concern"), (6 + 2 * 4) / 5)
  expect_equal(scale_of(scores, "shape_concern"), (6 + 2 * 7) / 8)
})

test_that("missing-value rules follow the manual", {
  data <- edeq_data(rows = 1)
  data[paste0("edeq1_", 1:2)] <- NA_real_
  scores <- score_instruments(data)
  expect_equal(scale_of(scores, "restraint"), 2)

  data[paste0("edeq1_", 1:3)] <- NA_real_
  scores <- score_instruments(data)
  expect_true(is.na(scale_of(scores, "restraint")))
  expect_equal(scale_of(scores, "global"), 2)

  data[paste0("edeq1_", c(7, 9, 19))] <- NA_real_
  scores <- score_instruments(data)
  expect_true(is.na(scale_of(scores, "global")))
})
