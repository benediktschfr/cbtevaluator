request <- \(method, params = list()) {
  jsonlite::fromJSON(
    .handle_line(jsonlite::toJSON(
      list(id = 1, method = method, params = params),
      auto_unbox = TRUE
    )),
    simplifyVector = FALSE
  )
}

write_fixture <- function(path, sep = ",") {
  data <- fake_items("gad7", 7, values = 0:3)
  data$pid <- "a"
  data$when <- as.character(as.Date("2026-01-01") + 0:2)
  if (sep == ";") readr::write_csv2(data, path) else readr::write_csv(data, path)
}

test_that("ping and instruments answer", {
  expect_true(request("ping")$ok)

  instruments <- request("instruments")$result
  expect_contains(vapply(instruments, \(a) a$id, character(1)), "gad_7")
})

test_that("invalid and unknown requests give errors, not crashes", {
  expect_false(jsonlite::fromJSON(.handle_line("not json"))$ok)
  expect_match(request("nope")$error, "Unbekannte Methode")
})

test_that("check_file detects instruments in comma and semicolon files", {
  for (sep in c(",", ";")) {
    path <- withr::local_tempfile(fileext = ".csv")
    write_fixture(path, sep)

    result <- request("check_file", list(path = path))$result
    gad <- Filter(\(a) a$instrument == "gad_7", result$instruments)[[1]]

    expect_equal(result$rows, 3)
    expect_equal(gad$status, "complete")
  }
})

test_that("score_file returns a preview and writes the output", {
  path <- withr::local_tempfile(fileext = ".csv")
  out <- withr::local_tempfile(fileext = ".csv")
  write_fixture(path)

  result <- request(
    "score_file",
    list(path = path, id = "pid", date = "when", out = out)
  )$result

  expect_equal(result$scores, 3)
  expect_true(file.exists(out))
})

test_that("errors are returned as messages", {
  response <- request("check_file", list(path = "missing.csv"))
  expect_false(response$ok)
  expect_match(response$error, "Datei nicht gefunden")
})
