# Patient Health Questionnaire, depression module. The extra item on impairment is not scored.
instrument_phq_9 <- function() {
  new_instrument(
    id = "phq_9",
    label = "PHQ-9",
    category = "Depression",
    prefix = c("phq9", "phq_9"),
    dims = 9,
    values = 0:3,
    score = score_sum()
  )
}
