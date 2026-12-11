premature_death_raw <- function() {
  data.frame(
    studyid = "S",
    invid = "I1",
    country = "US",
    subjid = paste0("S", 1:5),
    enrollyn = "Y",
    drv_days_lapsed_enrl_death = c(12L, 45L, NA, NA, 120L),
    drv_premature_death_status = c(
      "Premature Death (1-30 days)",
      "Premature Death (31-90 days)",
      "Ongoing",
      "Non-Death Study Completion <= 90 Days",
      "Alive at 90 Days"
    ),
    drv_treatment_related_death = c("Y", NA, NA, NA, NA),
    drv_ae_medra_coded_terms = c("Cardiac arrest, Sepsis", NA, NA, NA, NA),
    stringsAsFactors = FALSE
  )
}

test_that("SUBJ passes the four premature death fields to Mapped_SUBJ with their spec types (#193)", {
  raw <- premature_death_raw()
  res <- run_from_raw_subj(raw)$Mapped_SUBJ

  expect_type(res$drv_days_lapsed_enrl_death, "integer")
  expect_identical(res$drv_days_lapsed_enrl_death, raw$drv_days_lapsed_enrl_death)
  expect_identical(res$drv_premature_death_status, raw$drv_premature_death_status)
  expect_identical(res$drv_treatment_related_death[1], "Y")
})

test_that("comma-joined MedDRA terms reach Mapped_SUBJ unsplit (#193)", {
  res <- run_from_raw_subj(premature_death_raw())$Mapped_SUBJ

  expect_equal(nrow(res), 5)
  expect_identical(
    res$drv_ae_medra_coded_terms,
    c("Cardiac arrest, Sepsis", NA, NA, NA, NA)
  )
})

test_that("a study delivering none of the premature death fields still maps SUBJ (#193)", {
  res <- run_from_raw_subj(premature_death_raw()[c(
    "studyid",
    "invid",
    "country",
    "subjid",
    "enrollyn"
  )])$Mapped_SUBJ

  expect_equal(nrow(res), 5)
  # gsm.kri#396 selects these two, so SUBJ always outputs them (NA here).
  always <- c("drv_premature_death_status", "drv_treatment_related_death")
  expect_true(all(is.na(unlist(res[always]))))
  expect_false(any(grepl("death|medra", setdiff(names(res), always))))
})

test_that("a null drv_treatment_related_death maps to 'No related fatal AE recorded' (#193, gsm.roadmap#121 G4)", {
  res <- run_from_raw_subj(premature_death_raw())$Mapped_SUBJ

  expect_identical(
    res$drv_treatment_related_death,
    c("Y", rep("No related fatal AE recorded", 4))
  )
  # G5 and G7 are unchanged: the other death fields keep their nulls.
  expect_identical(res$drv_days_lapsed_enrl_death, c(12L, 45L, NA, NA, 120L))
  expect_identical(
    res$drv_ae_medra_coded_terms,
    c("Cardiac arrest, Sepsis", NA, NA, NA, NA)
  )
})
