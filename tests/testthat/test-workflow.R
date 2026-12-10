oci_data <- function(rows = 3) {
  data <- fake_items("ocir", 18, values = 0:4, rows = rows)
  cbind(
    tibble::tibble(id = seq_len(rows), date = as.Date("2026-01-01") + 30 * seq_len(rows)),
    data
  ) |>
    tibble::as_tibble()
}

local_fake_lime <- function(data, env = parent.frame()) {
  testthat::local_mocked_bindings(
    .with_session = \(f) f(),
    .export_clean = \(survey_id) data,
    .env = env
  )
}

test_that("evaluate_patient writes data, scores and figures", {
  local_fake_lime(oci_data())
  out <- withr::local_tempdir()

  result <- evaluate_patient(1, "Muster, Max", out_dir = out)

  expect_equal(result$status, "ok")
  expect_equal(result$measurements, 3)
  expect_true(file.exists(file.path(out, "Muster, Max", "01-rohdaten", "rohdaten.csv")))
  expect_true(file.exists(file.path(out, "Muster, Max", "02-abbildungen", "oci_r.png")))
  expect_equal(result$summary[[1]]$instrument, "oci_r")
  expect_equal(result$summary[[1]]$n, 3)
})

test_that("a single measurement gives no figures", {
  local_fake_lime(oci_data(rows = 1))
  out <- withr::local_tempdir()

  result <- evaluate_patient(1, "Muster, Max", out_dir = out)

  expect_length(list.files(file.path(out, "Muster, Max", "02-abbildungen")), 0)
  expect_null(result$summary[[1]]$previous)
})

test_that("patients without responses are reported, not an error", {
  local_fake_lime(NULL)

  expect_equal(evaluate_patient(1, "Neu, Nina", out_dir = withr::local_tempdir())$status, "no_data")
})

test_that("columns without a known instrument are reported", {
  data <- oci_data()
  data$bdi_1 <- 1
  data$bdi_2 <- 2
  local_fake_lime(data)

  result <- evaluate_patient(1, "Muster, Max", out_dir = withr::local_tempdir())
  expect_equal(unclaimed <- as.character(result$unrecognised), "bdi")
})

test_that("backend methods for patients are registered", {
  expect_contains(names(.backend_methods()), c("patients", "evaluate_patient", "invite_patient"))
})

test_that("every instrument produces a figure", {
  registry <- instrument_registry()
  data <- dplyr::bind_cols(lapply(registry, \(a) {
    out <- synthetic(a, rows = 4)
    out
  }))
  data <- dplyr::bind_cols(
    tibble::tibble(id = 1:4, date = as.Date("2026-01-01") + 30 * (0:3)),
    data
  )
  local_fake_lime(data)
  out <- withr::local_tempdir()

  result <- evaluate_patient(1, "Muster, Max", out_dir = out)
  figures <- list.files(file.path(out, "Muster, Max", "02-abbildungen"))

  expect_setequal(sub("\\.png$", "", figures), names(registry))
  expect_length(result$unrecognised, 0)
})

test_that("score ranges follow from item count and response values", {
  registry <- instrument_registry()
  range_of <- \(id, scale = "total") registry[[id]]$plot$y_range[[scale]]

  expect_equal(range_of("gad_7"), c(0, 21))
  expect_equal(range_of("who_5"), c(0, 100))
  expect_equal(range_of("pswq_d"), c(16, 80))
  expect_equal(range_of("lsas", "avoidance"), c(0, 72))
  expect_equal(range_of("lsas"), c(0, 144))
  expect_equal(range_of("ies_r", "intrusion"), c(0, 35))
  expect_equal(range_of("wai_sr", "bond"), c(4, 20))
})
