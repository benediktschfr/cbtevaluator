local_fake_participants <- function(result, env = parent.frame()) {
  testthat::local_mocked_bindings(
    .with_session = \(f) f(),
    lime_call_api = \(...) NULL,
    .get_results = \(response) result,
    .env = env
  )
}

test_that("list_participants reports who was written to and when", {
  local_fake_participants(list(list(
    participant_info = list(firstname = "Max", lastname = "Muster", email = "max@example.org"),
    sent = "2026-06-03 13:54",
    remindersent = "N",
    remindercount = "0",
    emailstatus = "OK"
  )))

  result <- list_participants(1)

  expect_equal(result$name, "Max Muster")
  expect_equal(result$invited, "2026-06-03 13:54")
  expect_true(is.na(result$reminded))
  expect_true(result$email_ok)
})

test_that("a survey without participants gives no rows", {
  local_fake_participants(list(status = "No survey participants found."))
  expect_equal(nrow(list_participants(1)), 0)
})

test_that("other status messages are errors", {
  local_fake_participants(list(status = "No permission"))
  expect_error(list_participants(1), "No permission")
})
