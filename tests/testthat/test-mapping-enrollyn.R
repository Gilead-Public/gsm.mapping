# Source data deliver enrollyn as Y/N or Yes/No, so every consumer matches on
# the first letter (gsm.mapping#207).
test_that("enrollyn as Yes/No maps the same participants as Y/N", {
  domains <- c("IE", "PD", "ENROLL", "SUBJ", "STUDY", "EXCLUSION")
  lYesNo <- gsm.core::lSource
  for (raw in c("Raw_SUBJ", "Raw_ENROLL")) {
    lYesNo[[raw]]$enrollyn <- unname(
      c(Y = "Yes", N = "No")[lYesNo[[raw]]$enrollyn]
    )
  }

  yn <- run_mappings(domains, gsm.core::lSource)
  yes_no <- run_mappings(domains, lYesNo)

  expect_gt(nrow(yn$Mapped_EXCLUSION), 0)
  for (mapped in paste0("Mapped_", c("ENROLL", "SUBJ", "STUDY", "EXCLUSION"))) {
    expect_equal(
      dplyr::select(yes_no[[mapped]], -dplyr::any_of("enrollyn")),
      dplyr::select(yn[[mapped]], -dplyr::any_of("enrollyn")),
      label = mapped
    )
  }
})
