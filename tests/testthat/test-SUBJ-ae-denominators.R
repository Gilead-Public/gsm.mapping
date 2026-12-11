ae_denominator_fields <- c(
  "drv_time_on_study",
  "drv_time_on_treatment",
  "drv_sae_exposure_period"
)

ae_denominator_raw <- function() {
  data.frame(
    studyid = "S",
    invid = c("I1", "I1", "I2", "I2", "I2"),
    country = "US",
    subjid = paste0("S", 1:5),
    enrollyn = c("Y", "Y", "Y", "Y", "N"),
    timeonstudy = c(100L, 200L, 50L, 10L, NA),
    timeontreatment = c(80L, 150L, NA, 5L, NA),
    drv_time_on_study = c(101L, 201L, 51L, 11L, NA),
    drv_time_on_treatment = c(111L, 180L, NA, 6L, NA),
    drv_sae_exposure_period = c(108L, 215L, 58L, 14L, NA),
    stringsAsFactors = FALSE
  )
}

test_that("SUBJ passes the three AE / SAE denominators to Mapped_SUBJ as integers (#192)", {
  raw <- ae_denominator_raw()
  res <- run_from_raw_subj(raw)$Mapped_SUBJ
  enrolled <- raw[raw$enrollyn == "Y", ]

  for (col in ae_denominator_fields) {
    expect_type(res[[col]], "integer")
    expect_identical(res[[col]], enrolled[[col]], label = col)
  }
})

test_that("the denominators keep the enrolled-only filter and leave timeonstudy / timeontreatment unchanged (#192)", {
  raw <- ae_denominator_raw()
  res <- run_from_raw_subj(raw)$Mapped_SUBJ
  enrolled <- raw[raw$enrollyn == "Y", ]

  expect_equal(nrow(res), 4)
  expect_identical(res$subjid, enrolled$subjid)
  expect_identical(res$timeonstudy, enrolled$timeonstudy)
  expect_identical(res$timeontreatment, enrolled$timeontreatment)
})

test_that("an NA Time on Treatment (never dosed) reaches Mapped_SUBJ as NA (#192)", {
  res <- run_from_raw_subj(ae_denominator_raw())$Mapped_SUBJ

  expect_identical(res$drv_time_on_treatment, c(111L, 180L, NA, 6L))
})

test_that("a study delivering none of the denominators still maps SUBJ (#192)", {
  raw <- ae_denominator_raw()
  raw <- raw[setdiff(names(raw), ae_denominator_fields)]
  res <- run_from_raw_subj(raw)$Mapped_SUBJ

  expect_equal(nrow(res), 4)
  expect_false(any(ae_denominator_fields %in% names(res)))
  expect_identical(res$timeonstudy, c(100L, 200L, 50L, 10L))
})
