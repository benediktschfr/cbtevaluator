new_scores <- function(data, id) {
  scores <- score_instruments(data)
  scores <- scores[scores$instrument == id, ]
  split(scores$score, scores$scale)
}

# legacy evaluator, legacy column -> new scale
parity <- list(
  gad_7 = list(fun = lime_eval_gad_7, cols = c(total = "gad7_total")),
  mom_di = list(fun = lime_eval_mom_di, cols = c(total = "momdi_total")),
  mom_ai = list(fun = lime_eval_mom_ai, cols = c(total = "momai_total")),
  who_5 = list(fun = lime_eval_who_5, cols = c(total = "who5_total")),
  oci_r = list(fun = lime_eval_oci_r, cols = c(total = "ocir_total")),
  bsl_23 = list(fun = lime_eval_bsl_23, cols = c(total = "bsl23_total")),
  bai = list(fun = lime_eval_bai, cols = c(total = "bai_total")),
  wi_d = list(fun = lime_eval_wi_d, cols = c(total = "wid_total")),
  mk_hai = list(fun = lime_eval_mk_hai, cols = c(total = "mkhai_total")),
  bdi_v = list(fun = lime_eval_bdi_v, cols = c(total = "bdiv_total")),
  ies_r = list(
    fun = lime_eval_ies_r,
    cols = c(
      intrusion = "iesr_intrusion",
      vermeidung = "iesr_vermeidung",
      hyperarousal = "iesr_hyperarousal"
    )
  ),
  wai_sr = list(
    fun = lime_eval_wai_sr,
    cols = c(bond = "waisr_bond", tasks = "waisr_tasks", goals = "waisr_goals")
  ),
  lsas = list(
    fun = lime_eval_lsas,
    cols = c(
      fear_anxiety = "lsas_fear_anxiety",
      avoidance = "lsas_avoidance",
      total = "lsas_total"
    )
  ),
  therapieerfolg = list(
    fun = lime_eval_therapieerfolg,
    cols = c(
      therapieerfolg = "therapieerfolg",
      belastung_arbeitausbildung = "belastung_arbeitausbildung",
      belastung_freizeitsozialleben = "belastung_freizeitsozialleben",
      belastung_familienleben = "belastung_familienleben"
    )
  )
)

test_that("new scores equal the old evaluators", {
  registry <- instrument_registry()

  for (id in names(parity)) {
    data <- synthetic(registry[[id]])
    old <- parity[[id]]$fun(data)
    new <- new_scores(data, id)

    for (scale in names(parity[[id]]$cols)) {
      expect_equal(
        new[[scale]],
        as.numeric(old[[parity[[id]]$cols[[scale]]]]),
        label = paste(id, scale)
      )
    }
  }
})

test_that("BDI-II matches the old evaluator, including a/b answer codes", {
  data <- synthetic(instrument_bdi_ii())
  names(data) <- sub("bdi_", "bdi", names(data))
  data$bdi16 <- c("0", "1a", "1b", "2a", "3b")
  data$bdi18 <- c("0", "1a", "2b", "3a", "3b")
  data <- tibble::as_tibble(lapply(data, as.character))

  old <- lime_eval_bdi_ii(data)$bdi_ii_total
  new <- new_scores(data, "bdi_ii")$total

  expect_equal(new, old)
  expect_equal(detect_instruments(data)$status[detect_instruments(data)$instrument == "bdi_ii"], "complete")
})

test_that("every instrument is detected as itself and not confused with others", {
  registry <- instrument_registry()

  for (id in names(registry)) {
    detected <- detect_instruments(synthetic(registry[[id]]))
    status <- stats::setNames(detected$status, detected$instrument)

    expect_equal(status[[id]], "complete", label = id)
    expect_equal(unname(status[names(status) != id]), rep("absent", length(status) - 1), label = id)
  }
})

test_that("BDI-II and BDI-V are kept apart", {
  data <- dplyr::bind_cols(
    synthetic(instrument_bdi_ii()),
    synthetic(instrument_bdi_v())
  )
  status <- detect_instruments(data)
  status <- stats::setNames(status$status, status$instrument)

  expect_equal(status[["bdi_ii"]], "complete")
  expect_equal(status[["bdi_v"]], "complete")
})

test_that("IES-R rejects the 0-4 coding", {
  data <- synthetic(instrument_ies_r())
  data$iesr_1 <- 4

  status <- detect_instruments(data)
  expect_equal(status$status[status$instrument == "ies_r"], "values_out_of_range")
})

test_that("PSWQ-d reverse-scores items 1, 3, 8, 10 and 11", {
  data <- tibble::as_tibble(stats::setNames(rep(list(c(1, 5)), 16), paste0("pswqd_", 1:16)))
  total <- new_scores(data, "pswq_d")$total

  # all ones: the 5 reversed items count 5 each, the 11 others 1 each
  expect_equal(total, c(5 * 5 + 11 * 1, 5 * 1 + 11 * 5))
})

test_that("PSWQ-d total spans 16 to 80", {
  low <- tibble::as_tibble(stats::setNames(
    lapply(1:16, \(i) if (i %in% c(1, 3, 8, 10, 11)) 5 else 1), paste0("pswqd_", 1:16)
  ))
  high <- tibble::as_tibble(stats::setNames(
    lapply(1:16, \(i) if (i %in% c(1, 3, 8, 10, 11)) 1 else 5), paste0("pswqd_", 1:16)
  ))

  expect_equal(new_scores(low, "pswq_d")$total, 16)
  expect_equal(new_scores(high, "pswq_d")$total, 80)
})

test_that("ASRS screener counts shaded answers with item-specific thresholds", {
  asrs <- \(...) tibble::as_tibble(stats::setNames(
    c(list(...), rep(list(0), 12)), paste0("asrs_", 1:18)
  ))

  # items 1-3 count from 2, items 4-6 only from 3
  expect_equal(new_scores(asrs(2, 2, 2, 2, 2, 2), "asrs")$screener, 3)
  expect_equal(new_scores(asrs(2, 2, 2, 3, 3, 3), "asrs")$screener, 6)
  expect_equal(new_scores(asrs(1, 1, 1, 2, 2, 2), "asrs")$screener, 0)
  expect_equal(new_scores(asrs(4, 4, 4, 4, 0, 0), "asrs")$screener, 4)
})

test_that("part B answers do not change the ASRS screener", {
  base <- tibble::as_tibble(stats::setNames(
    c(rep(list(3), 6), rep(list(0), 12)), paste0("asrs_", 1:18)
  ))
  noisy <- base
  noisy[paste0("asrs_", 7:18)] <- 4

  expect_equal(new_scores(base, "asrs")$screener, new_scores(noisy, "asrs")$screener)
})
