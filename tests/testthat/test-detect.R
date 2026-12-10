test_that("registry contains uniquely named instruments", {
  registry <- instrument_registry()

  expect_s3_class(registry$gad_7, "cbt_instrument")
  expect_equal(names(registry), vapply(registry, \(a) a$id, character(1), USE.NAMES = FALSE))
})

test_that("instruments are detected regardless of naming style", {
  for (names_in in list(
    paste0("gad7_", 1:7),
    paste0("gad_7_", 1:7),
    paste0("GAD7[", 1:7, "]"),
    sprintf("gad7_%02d", 1:7)
  )) {
    data <- fake_items("x", 7)
    names(data) <- names_in
    detected <- detect_instruments(data)

    expect_equal(detected$status[detected$instrument == "gad_7"], "complete")
  }
})

test_that("multi-dimensional items are detected", {
  data <- tibble::as_tibble(
    stats::setNames(
      rep(list(c(0, 1, 2)), 48),
      sprintf("lsas_%d_%d", rep(1:24, each = 2), rep(1:2, 24))
    )
  )

  detected <- detect_instruments(data)
  expect_equal(detected$status[detected$instrument == "lsas"], "complete")
  expect_equal(detected$status[detected$instrument == "gad_7"], "absent")
})

test_that("partial, absent and out-of-range statuses are reported", {
  partial <- fake_items("gad7", 5)
  absent <- fake_items("gad7", 2)
  too_high <- fake_items("gad7", 7, values = 0:5, rows = 6)

  registry <- list(gad_7 = instrument_gad_7())
  status <- \(d) detect_instruments(d, registry)$status

  expect_equal(status(partial), "partial")
  expect_equal(status(absent), "absent")
  expect_equal(status(too_high), "values_out_of_range")
})

test_that("clashing complete instruments are marked ambiguous", {
  a <- new_instrument("a", "A", "q", 3, 0:3, score_sum())
  b <- new_instrument("b", "B", "q", 3, 0:3, score_sum())

  detected <- detect_instruments(fake_items("q", 3), list(a = a, b = b))
  expect_equal(detected$status, c("ambiguous", "ambiguous"))
})

test_that("missing items are listed by name", {
  registry <- list(gad_7 = instrument_gad_7())

  partial <- detect_instruments(fake_items("gad7", 5), registry)
  complete <- detect_instruments(fake_items("gad7", 7), registry)

  expect_equal(partial$missing[[1]], c("gad7_6", "gad7_7"))
  expect_equal(complete$missing[[1]], character())
})
