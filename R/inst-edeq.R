# Eating Disorder Examination-Questionnaire (EDE-Q), 28 items.
# Rules (German manual): subscale mean = sum of items / number of items, only
# if at most half of the subscale's items are missing; global = mean of the four
# subscale means, only if at most one subscale mean is missing; items 13-18
# (core behaviours) are interpreted on item level.
# Item-to-subscale assignment follows the standard EDE-Q scoring sheet; item 8
# counts towards both Weight and Shape Concern. Verify against the
# Auswertungsbogen of the version you use.
instrument_ede_q <- function() {
  subscales <- list(
    restraint = 1:5,
    eating_concern = c(7, 9, 19, 20, 21),
    weight_concern = c(8, 12, 22, 24, 25),
    shape_concern = c(6, 8, 10, 11, 23, 26, 27, 28)
  )
  behaviour_items <- 13:18

  new_instrument(
    id = "ede_q",
    label = "Eating Disorder Examination-Questionnaire",
    prefix = "edeq",
    dims = 28,
    values = 0:6,
    value_items = paste0("edeq_", setdiff(1:28, behaviour_items)),
    block = TRUE,
    score = function(items) {
      means <- lapply(subscales, \(i) {
        .score_rows(items[paste0("edeq_", i)], fun = "mean", max_missing = 0.5)
      })
      matrix_means <- do.call(cbind, means)

      global <- .score_rows(
        tibble::as_tibble(matrix_means, .name_repair = "minimal"),
        fun = "mean",
        max_missing = 0.25
      )

      behaviour <- lapply(behaviour_items, \(i) items[[paste0("edeq_", i)]])
      names(behaviour) <- paste0("item_", behaviour_items)

      c(means, list(global = global), behaviour)
    }
  )
}
