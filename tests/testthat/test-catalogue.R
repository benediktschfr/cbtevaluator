score_all <- function(id, value) {
  instrument <- instrument_registry()[[id]]
  items <- .instrument_items(instrument)
  data <- tibble::as_tibble(stats::setNames(
    as.list(rep_len(value, length(items))), items
  ))
  scores <- score_instruments(data, registry = list(instrument) |> stats::setNames(id))
  stats::setNames(scores$score, scores$scale)
}

test_that("highest possible totals match the published ranges", {
  highest <- c(
    phq_9 = 27, phq_4 = 12, phq_15 = 30, wsas = 40, whodas_12 = 48,
    pcl_5 = 80, spin = 68, sps = 80, asi_3 = 72, oasis = 20,
    ptq = 60, fah_2 = 49, swls = 35, ders_16 = 80, pid_5_bf = 75,
    audit = 40, dudit = 44, eat_26 = 78, isi = 28
  )
  registry <- instrument_registry()

  for (id in names(highest)) {
    expect_equal(score_all(id, max(registry[[id]]$values))[["total"]], highest[[id]], label = id)
  }
})

test_that("ACQ and BSQ report the item mean", {
  expect_equal(score_all("acq", 5)[["mittelwert"]], 5)
  expect_equal(score_all("bsq", c(1, 5))[["mittelwert"]], (9 * 1 + 8 * 5) / 17)
})

test_that("reverse-scored instruments flip the right items", {
  # all lowest answers: only the reversed items contribute their maximum
  expect_equal(score_all("sias", 0)[["total"]], 3 * 4)
  expect_equal(score_all("pss_10", 0)[["total"]], 4 * 4)
  expect_equal(score_all("rses", 0)[["total"]], 5 * 3)
})

test_that("subscales have the published sizes", {
  expect_equal(unname(score_all("dass_21", 3)), c(21, 21, 21))
  expect_equal(unname(score_all("pcl_5", 4)), c(20, 8, 28, 24, 80))
  expect_equal(unname(score_all("pid_5_bf", 3)), c(rep(15, 5), 75))
  expect_equal(unname(score_all("ptq", 4)), c(36, 12, 12, 60))
  expect_equal(unname(score_all("isr", 4)), rep(4, 5))
})

test_that("INSTRUMENTS.md is up to date", {
  path <- test_path("..", "..", "INSTRUMENTS.md")
  skip_if_not(file.exists(path))

  expect_equal(readLines(path, encoding = "UTF-8"), enc2utf8(.instrument_overview()))
})
