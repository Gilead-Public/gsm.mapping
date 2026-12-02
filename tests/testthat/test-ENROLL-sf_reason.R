enroll_raw <- function() {
  data.frame(
    studyid = "S",
    invid = "I1",
    country = "US",
    subjid = paste0("S", 1:3),
    subjectid = paste0("0001-", 1:3),
    enrollyn = c("Y", "N", "N"),
    enroll_dt = c("2025-01-01", NA, NA),
    sfreas = c(NA, "Inclusion/Exclusion criteria not met", "Withdrawal by subject"),
    stringsAsFactors = FALSE
  )
}

run_enroll <- function(raw) {
  wf <- mapping_workflows(I("ENROLL"))
  workr::RunWorkflows(
    wf,
    gsm.mapping::Ingest(list(Raw_ENROLL = raw), gsm.mapping::CombineSpecs(wf))
  )$Mapped_ENROLL
}

test_that("ENROLL maps raw sfreas to sf_reason, keeping every row (#179)", {
  res <- run_enroll(enroll_raw())

  expect_equal(nrow(res), 3)
  expect_type(res$sf_reason, "character")
  expect_identical(
    res$sf_reason,
    c(NA, "Inclusion/Exclusion criteria not met", "Withdrawal by subject")
  )
  expect_false("sfreas" %in% names(res))
})

test_that("ENROLL still maps a study that does not deliver sfreas (#179)", {
  raw <- enroll_raw()
  raw$sfreas <- NULL
  res <- run_enroll(raw)

  expect_equal(nrow(res), 3)
  expect_equal(res$subjid, paste0("S", 1:3))
})

test_that("lSource screen failure reasons reach Mapped_ENROLL (#179)", {
  lSource <- gsm.core::lSource
  skip_if_not("sfreas" %in% names(lSource$Raw_ENROLL))

  res <- run_enroll(lSource$Raw_ENROLL)

  expect_equal(nrow(res), nrow(lSource$Raw_ENROLL))
  expect_identical(res$sf_reason, as.character(lSource$Raw_ENROLL$sfreas))
})
