instrument_oci_r <- function() {
  new_instrument(
    id = "oci_r",
    label = "OCI-R",
    category = "Zwang und Trauma",
    prefix = "ocir",
    dims = 18,
    values = 0:4,
    score = score_sum()
  )
}
