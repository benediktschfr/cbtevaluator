# A tiny stand-in for the LimeSurvey API: records every call and answers from
# the state it holds
local_fake_server <- function(
  groups = list(c("1", "BDI-II", ""), c("2", "BAI", "0")),
  invitation = "<p>Liebe Frau {LASTNAME},</p>",
  surveys = c("100" = "therapie-evaluation"),
  add_errors = NULL,
  ignore_access_mode = FALSE,
  env = parent.frame()
) {
  server <- new.env()
  server$calls <- list()
  server$groups <- lapply(seq_along(groups), \(i) {
    g <- groups[[i]]
    list(gid = g[[1]], group_name = g[[2]], grelevance = g[[3]], group_order = i)
  })
  server$invitation <- invitation
  server$access_mode <- "O"

  answer <- function(method, ...) {
    args <- list(...)
    server$calls <- c(server$calls, list(c(list(method = method), args)))
    switch(
      method,
      list_groups = server$groups,
      set_group_properties = {
        i <- which(vapply(server$groups, \(g) g$gid == args$iGroupID, logical(1)))
        server$groups[[i]]$grelevance <- args$aGroupData$grelevance
        list(grelevance = TRUE)
      },
      get_survey_properties = list(active = "N", access_mode = server$access_mode),
      set_survey_properties = {
        if (!ignore_access_mode) {
          server$access_mode <- args$aSurveyData$access_mode
        }
        list(access_mode = TRUE)
      },
      list_questions = list(
        list(parent_qid = 0, gid = "1", title = "bdi1"),
        list(parent_qid = 0, gid = "2", title = "bai")
      ),
      import_group = {
        gid <- as.character(length(server$groups) + 1)
        server$groups <- c(server$groups, list(list(
          gid = gid,
          group_name = "neu",
          grelevance = "",
          group_order = length(server$groups) + 1
        )))
        as.integer(gid)
      },
      get_language_properties = list(surveyls_email_invite = server$invitation),
      set_language_properties = {
        server$invitation <- args$aSurveyLocaleData$surveyls_email_invite
        list(status = "OK")
      },
      copy_survey = list(status = "OK", newsid = 200L),
      activate_survey = list(status = "OK"),
      activate_tokens = list(status = "OK"),
      add_participants = list(c(
        args$aParticipantData[[1]],
        list(token = "abc", errors = add_errors)
      )),
      stop("unexpected call: ", method)
    )
  }

  testthat::local_mocked_bindings(
    .with_session = \(f) f(),
    .lime = answer,
    lime_list_surveys = \() tibble::tibble(
      survey_id = names(surveys),
      title = unname(surveys)
    ),
    .env = env
  )
  server
}

methods_of <- function(server) vapply(server$calls, \(a) a$method, character(1))

write_group_file <- function(dir, name, code) {
  rows <- function(...) paste0("<rows><row>", ..., "</row></rows>")
  writeLines(
    paste0(
      "<document><group_l10ns>",
      rows("<group_name><![CDATA[", name, "]]></group_name>"),
      "</group_l10ns><questions>",
      rows(
        "<parent_qid><![CDATA[0]]></parent_qid>",
        "<title><![CDATA[", code, "]]></title>"
      ),
      "</questions></document>"
    ),
    file.path(dir, paste0(code, ".lsg"))
  )
}


test_that("survey_groups() reports which questionnaires are shown", {
  local_fake_server()

  groups <- survey_groups(1)

  expect_equal(groups$name, c("BDI-II", "BAI"))
  expect_equal(groups$active, c(TRUE, FALSE))
})

test_that("questionnaires are sorted into areas by their question codes", {
  expect_equal(.code_category(c("bdi1", "bdi2")), "Depression")
  expect_equal(.code_category("gad7"), "Angst")
  expect_equal(.code_category("therapieerfolg"), "Therapieverlauf")
  expect_equal(.code_category("eigene1"), "Sonstige")

  local_fake_server()
  groups <- survey_groups(1)
  expect_equal(groups$category, c("Depression", "Angst"))
  groups$category <- c("Sonstige", "Angst")
  expect_equal(.sort_by_category(groups)$name, c("BAI", "BDI-II"))
})

test_that("set_survey_groups() only writes what changes", {
  server <- local_fake_server()

  result <- set_survey_groups(1, c("BDI-II", "BAI"))

  expect_equal(result$active, c(TRUE, TRUE))
  expect_equal(sum(methods_of(server) == "set_group_properties"), 1)
  expect_equal(server$groups[[2]]$grelevance, "1")
})

test_that("set_survey_groups() refuses unknown names and an empty choice", {
  server <- local_fake_server()

  expect_error(set_survey_groups(1, "PHQ-9"), "Unbekannte")
  expect_error(set_survey_groups(1, character()), "Mindestens")
  expect_false("set_group_properties" %in% methods_of(server))
})

test_that("set_survey_groups() keeps hand-written conditions", {
  server <- local_fake_server(list(c("1", "BDI-II", ""), c("2", "BAI", "x.NAOK == 1")))

  expect_error(set_survey_groups(1, "BDI-II"), "eigene Bedingung")
  expect_false("set_group_properties" %in% methods_of(server))
})

test_that("create_patient() copies, activates and adds the participant", {
  server <- local_fake_server(invitation = "<p>{ATTRIBUTE_1},</p>")

  result <- create_patient(
    "Muster", "Max", "max@example.org", "Lieber Herr Muster, ",
    groups = "BAI"
  )

  expect_equal(result$survey_id, "200")
  expect_equal(result$title, "Muster, Max")
  expect_equal(result$groups, "BAI")
  expect_false(result$invited)
  expect_equal(
    setdiff(methods_of(server), c("list_groups", "set_group_properties", "get_language_properties")),
    c(
      "copy_survey", "set_survey_properties", "activate_survey",
      "activate_tokens", "add_participants", "get_survey_properties"
    )
  )
  expect_equal(server$access_mode, "C")

  added <- server$calls[[which(methods_of(server) == "add_participants")]]
  participant <- added$aParticipantData[[1]]
  expect_equal(participant$attribute_1, "Lieber Herr Muster")
  expect_equal(participant$usesleft, 100)

  activated <- server$calls[[which(methods_of(server) == "activate_survey")]]
  expect_equal(activated$userActivationSettings$datestamp, "Y")
})

test_that("create_patient() stops before copying if something is wrong", {
  server <- local_fake_server(
    surveys = c("100" = "therapie-evaluation", "101" = "Muster, Max")
  )
  create <- \(...) create_patient("Muster", ..., salutation = "Hallo")

  expect_error(create("Max", "max@example.org"), "bereits")
  expect_error(create("Mia", "mia(at)example.org"), "keine gültige")
  expect_error(create(" ", "mia@example.org"), "Vorname fehlt")
  expect_error(create("Mia", "mia@example.org", groups = "PHQ-9"), "Unbekannte")
  expect_false("copy_survey" %in% methods_of(server))
})

test_that("create_patient() names the survey it left behind", {
  local_fake_server(
    invitation = "{ATTRIBUTE_1}",
    add_errors = list(email = "ungültig")
  )

  expect_error(
    create_patient("Muster", "Max", "max@example.org", "Hallo Max"),
    "200"
  )
})

test_that("create_patient() fails if the survey stays open", {
  local_fake_server(invitation = "{ATTRIBUTE_1}", ignore_access_mode = TRUE)

  expect_error(
    create_patient("Muster", "Max", "max@example.org", "Hallo Max"),
    "200"
  )
})

test_that("create_patient() warns if the template has no placeholder", {
  local_fake_server()

  expect_warning(
    create_patient("Muster", "Max", "max@example.org", "Hallo Max"),
    "ATTRIBUTE_1"
  )
})

test_that("update_template() imports what is missing, switched off", {
  server <- local_fake_server()
  dir <- withr::local_tempdir()
  write_group_file(dir, "BDI-II", "bdi1")
  write_group_file(dir, "GAD-7", "gad7")

  preview <- update_template(dir, dry_run = TRUE)
  expect_equal(preview$files$status, c("present", "import"))
  expect_false(any(c("import_group", "set_language_properties") %in% methods_of(server)))

  result <- update_template(dir)

  expect_equal(result$files$status, c("present", "imported"))
  expect_equal(server$groups[[3]]$grelevance, "0")
  expect_true(result$salutation)
  expect_equal(server$invitation, "<p>{ATTRIBUTE_1},</p>")
})

test_that("new backend methods are registered", {
  expect_contains(
    names(.backend_methods()),
    c("groups", "set_groups", "template", "update_template", "create_patient")
  )
})
