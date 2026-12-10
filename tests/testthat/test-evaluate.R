test_that("evaluate_data works on data that did not come from LimeSurvey", {
  data <- fake_items("gad7", 7, values = 0:3)
  data$wann <- c("2026-03-01", "2026-01-01", "2026-02-01")
  out <- withr::local_tempdir()

  result <- evaluate_data(data, "Muster, Max", out_dir = out, date = "wann")

  expect_equal(result$status, "ok")
  expect_equal(result$summary[[1]]$last_date, "2026-03-01")
  expect_length(result$unrecognised, 0)
  expect_true(file.exists(file.path(out, "Muster, Max", "02-abbildungen", "gad_7.png")))
})

test_that("evaluate_data refuses missing or ambiguous dates", {
  data <- fake_items("gad7", 7, values = 0:3)
  out <- withr::local_tempdir()

  expect_error(evaluate_data(data, "x", out_dir = out), "fehlt")
  data$date <- c("01/02/2026", "01/03/2026", "01/04/2026")
  expect_error(evaluate_data(data, "x", out_dir = out), "JJJJ-MM-TT")
})

test_that("evaluate_data reports empty data", {
  expect_equal(evaluate_data(NULL, "x")$status, "no_data")
})

test_that("only_new skips unchanged data and picks up new measurements", {
  data <- fake_items("gad7", 7, values = 0:3)
  data$date <- as.Date("2026-01-01") + 30 * 0:2
  out <- withr::local_tempdir()
  run <- \(d) evaluate_data(d, "x", out_dir = out, only_new = TRUE)$status

  expect_equal(run(data[1:2, ]), "ok")
  expect_equal(run(data[1:2, ]), "unchanged")
  expect_equal(run(data), "ok")

  data$gad7_1[[1]] <- 3
  expect_equal(run(data), "ok")
})

test_that("unanswered instruments get no figure", {
  data <- cbind(fake_items("gad7", 7), fake_items("who5", 5))
  data[paste0("who5_", 1:5)] <- NA_real_
  data$date <- as.Date("2026-01-01") + 7 * 0:2

  result <- evaluate_data(data, "x", out_dir = withr::local_tempdir())

  expect_equal(basename(grep("png$", result$files, value = TRUE)), "gad_7.png")
})

test_that("the EDE-Q figure works without the frequency items", {
  data <- fake_items("edeq", 28)
  data[paste0("edeq_", 13:18)] <- NA_real_
  data$date <- as.Date("2026-01-01") + 7 * 0:2

  result <- evaluate_data(data, "x", out_dir = withr::local_tempdir())

  expect_match(result$files, "ede_q.png", all = FALSE)
})
