test_that("node status distinguishes missing, old and fine", {
  expect_equal(.node_status(node = "", npm = "npm")$state, "missing")
  expect_equal(.node_status(node = "node", npm = "", version = "v22.1.0")$state, "missing")
  expect_equal(.node_status(node = "node", npm = "npm", version = "v18.19.0")$state, "old")
  expect_equal(.node_status(node = "node", npm = "npm", version = "v20.0.0")$state, "ok")
  expect_equal(.node_status(node = "node", npm = "npm", version = "garbage")$state, "missing")
})

test_that("missing and outdated Node.js give install instructions", {
  expect_snapshot(.abort_node(list(state = "missing")), error = TRUE)
  expect_snapshot(.abort_node(list(state = "old", version = "v18.19.0")), error = TRUE)
})

test_that("install_cbt stops early without Node.js", {
  testthat::local_mocked_bindings(
    .node_status = \(...) list(state = "missing")
  )
  expect_snapshot(install_cbt(), error = TRUE)
})
