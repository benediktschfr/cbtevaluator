test_that("invitations count as sent for any number of participants", {
  for (status in c("-1 left to send", "-3 left to send", "0 left to send")) {
    expect_equal(.check_invitation(list(`1` = list(status = "OK"), status = status)), status)
  }
})

test_that("LimeSurvey errors and failed recipients are reported", {
  expect_error(.check_invitation(list(status = "Error: No candidate tokens")), "candidate")
  expect_error(.check_invitation(NULL), "unbekannte Antwort")
  expect_error(
    .check_invitation(list(
      `1` = list(status = "OK"),
      `2` = list(status = "fail", email = "b@example.org"),
      status = "-2 left to send"
    )),
    "b@example.org"
  )
})
