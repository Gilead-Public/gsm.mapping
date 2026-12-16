disp_raw <- function() {
  data.frame(
    studyid = "S",
    invid = c("I1", "I1", "I2"),
    country = c("US", "US", "CA"),
    subjid = c("S1", "S2", "S3"),
    enrollyn = "Y",
    drv_study_disposition = c(
      "upstream-status-1",
      "upstream-status-2",
      "unrecognized-upstream-status"
    ),
    drv_last_contact_dt = c("2025-01-10", "2025-02-10", NA),
    drv_withdrawn_dt = c(NA, "2025-02-01", NA),
    drv_death_dt = c(NA, NA, "2025-03-01"),
    drv_ae_death_dt = c(NA, NA, "2025-03-01"),
    rbqm_flags = c("flag-1", NA, "flag-3"),
    stringsAsFactors = FALSE
  )
}

test_that("SUBJ passes the six study disposition fields to Mapped_SUBJ unchanged (#169)", {
  raw <- disp_raw()
  res <- run_from_raw_subj(raw)$Mapped_SUBJ
  res <- res[match(raw$subjid, res$subjid), ]

  expect_equal(nrow(res), nrow(raw))
  expect_equal(res$drv_study_disposition, raw$drv_study_disposition)
  expect_equal(res$rbqm_flags, raw$rbqm_flags)
  for (col in c(
    "drv_last_contact_dt",
    "drv_withdrawn_dt",
    "drv_death_dt",
    "drv_ae_death_dt"
  )) {
    expect_s3_class(res[[col]], "Date")
    expect_equal(res[[col]], as.Date(raw[[col]]))
  }
})

test_that("SUBJ passes drv_sae_exposure_period to Mapped_SUBJ unchanged (#201)", {
  raw <- disp_raw()
  raw$drv_sae_exposure_period <- c(120L, 45L, NA_integer_)

  res <- run_from_raw_subj(raw)$Mapped_SUBJ

  expect_type(res$drv_sae_exposure_period, "integer")
  expect_identical(
    res$drv_sae_exposure_period,
    raw$drv_sae_exposure_period
  )
})

test_that("a study delivering none of the disposition fields still maps SUBJ (#169)", {
  res <- run_from_raw_subj(disp_raw()[c(
    "studyid",
    "invid",
    "country",
    "subjid",
    "enrollyn"
  )])$Mapped_SUBJ

  expect_equal(nrow(res), 3)
  # gsm.kri#396 selects drv_study_disposition, so SUBJ always outputs it (NA here).
  expect_true(all(is.na(res$drv_study_disposition)))
  expect_false(any(names(res) %in% names(disp_raw())[7:11]))
})
