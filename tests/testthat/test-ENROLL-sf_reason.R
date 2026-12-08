test_that("ENROLL maps raw sfreas to sf_reason, keeping every row (#179)", {
  res <- run_enroll(enroll_raw())

  expect_equal(nrow(res), 3)
  expect_type(res$sf_reason, "character")
  expect_identical(
    res$sf_reason,
    c(NA, "Inclusion/Exclusion criteria not met", "Withdrawal by subject")
  )
  expect_false(any(c("sfreas", "ie_ineligible") %in% names(res)))
})

test_that("ENROLL derives the I/E reason only for screen failures with a blank sfreas and a violation (#179)", {
  raw_ie <- enroll_raw_ie()
  # A met inclusion criterion is not a violation.
  raw_ie$ieorres[raw_ie$subjid == "S2"] <- c("Yes", "No")
  res <- run_enroll(enroll_raw(), raw_ie = raw_ie)
  expect_equal(res$sf_reason, c(NA, NA, "Withdrawal by subject"))

  res <- run_enroll(enroll_raw(), raw_ie = empty_raw_ie())
  expect_equal(res$sf_reason, c(NA, NA, "Withdrawal by subject"))
})

test_that("ENROLL still maps a study that does not deliver sfreas (#179)", {
  raw <- enroll_raw()
  raw$sfreas <- NULL
  res <- run_enroll(raw)

  expect_equal(nrow(res), 3)
  expect_equal(res$subjid, paste0("S", 1:3))
  expect_equal(
    res$sf_reason,
    c(NA, "Inclusion/Exclusion criteria not met", "Inclusion/Exclusion criteria not met")
  )
})

test_that("ENROLL treats a blank sfreas as missing (#179)", {
  raw <- enroll_raw()
  raw$sfreas <- c(NA, "", "  ")
  raw_ie <- enroll_raw_ie()
  # S3 has no violation, so its blank reason stays NA.
  raw_ie <- raw_ie[raw_ie$subjid != "S3", ]
  res <- run_enroll(raw, raw_ie = raw_ie)

  expect_identical(
    res$sf_reason,
    c(NA, "Inclusion/Exclusion criteria not met", NA)
  )
})

test_that("ENROLL leaves sf_reason NA for enrolled participants (#179)", {
  raw <- enroll_raw()
  raw$sfreas[1] <- "Withdrawal by subject"
  res <- run_enroll(raw)

  expect_true(is.na(res$sf_reason[res$enrollyn == "Y"]))
})

test_that("lSource screen failure reasons reach Mapped_ENROLL (#179)", {
  lSource <- gsm.core::lSource
  skip_if_not("sfreas" %in% names(lSource$Raw_ENROLL))

  res <- run_enroll(lSource$Raw_ENROLL, lSource$Raw_SUBJ, lSource$Raw_IE)

  ie <- lSource$Raw_IE
  violated <- unique(ie$subjid[
    (grepl("EXC", ie$ietestcd, ignore.case = TRUE) & ie$ieorres %in% "Yes") |
      (grepl("INC", ie$ietestcd, ignore.case = TRUE) & ie$ieorres %in% "No")
  ])
  raw <- lSource$Raw_ENROLL
  expected <- trimws(as.character(raw$sfreas))
  expected[expected %in% ""] <- NA
  derive <- raw$enrollyn %in% "N" & is.na(expected) & raw$subjid %in% violated
  expected[derive] <- "Inclusion/Exclusion criteria not met"
  expected[raw$enrollyn %in% "Y"] <- NA

  expect_equal(nrow(res), nrow(raw))
  expect_identical(res$sf_reason, expected)
})
