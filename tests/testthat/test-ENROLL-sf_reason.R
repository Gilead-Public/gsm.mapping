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

  res <- run_enroll(lSource$Raw_ENROLL, lSource$Raw_SUBJ)

  expect_equal(nrow(res), nrow(lSource$Raw_ENROLL))
  expect_identical(res$sf_reason, as.character(lSource$Raw_ENROLL$sfreas))
})
