# Penn State Worry Questionnaire, German. 16 items rated 1-5; items 1, 3, 8, 10
# and 11 are reverse-scored. Total 16-80, higher = more trait worry.
instrument_pswq_d <- function() {
  new_instrument(
    id = "pswq_d",
    label = "Penn State Worry Questionnaire",
    prefix = "pswqd",
    dims = 16,
    values = 1:5,
    score = score_sum(
      reverse = paste0("pswqd_", c(1, 3, 8, 10, 11)),
      range = c(1, 5)
    ),
    plot = list(y_range = c(16, 80))
  )
}
