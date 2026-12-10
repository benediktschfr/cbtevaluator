# Adult ADHD Self-Report Scale v1.1 symptom checklist, 18 items coded 0-4
# (Nie, Selten, Manchmal, Oft, Sehr oft).
# Only the Part A screener (items 1-6) is scored: the number of answers in the
# shaded boxes, items 1-3 from "Manchmal" (2) on, items 4-6 from "Oft" (3) on.
# Four or more marks are highly consistent with ADHD. Part B (items 7-18) has
# no total score by design and is not computed.
instrument_asrs <- function() {
  new_instrument(
    id = "asrs",
    label = "ASRS v1.1 (Screener)",
    category = "Schlaf und ADHS",
    prefix = "asrs",
    dims = 18,
    values = 0:4,
    score = \(items) {
      marks <- cbind(
        items$asrs_1 >= 2,
        items$asrs_2 >= 2,
        items$asrs_3 >= 2,
        items$asrs_4 >= 3,
        items$asrs_5 >= 3,
        items$asrs_6 >= 3
      )
      list(screener = rowSums(marks))
    },
    plot = list(
      y_range = c(0, 6),
      hlines = 4,
      scale_labels = c(screener = "Screener (Teil A)")
    )
  )
}
