eligibility_raw_subj <- function() {
  data.frame(
    studyid = "S",
    invid = "I1",
    country = "US",
    subjid = paste0("S", 1:7),
    enrollyn = c(rep("Y", 6), "N"),
    stringsAsFactors = FALSE
  )
}

eligibility_raw_ie <- function() {
  data.frame(
    studyid = c("S", "S", "S", "S", "S", "OTHER", "S"),
    subjid = c("S1", "S2", "S3", "S3", "S6", "S3", NA),
    ietestcd = c("EXC01", "INC02", "INC01", "EXC01", "EXC03", "EXC01", "EXC01"),
    ieorres = c("Yes", "No", "Yes", "No", "Yes", "Yes", "Yes"),
    stringsAsFactors = FALSE
  )
}

eligibility_raw_pd <- function() {
  data.frame(
    studyid = "S",
    subjectenrollmentnumber = c("S4", "S5", "S6", "S6", "S7"),
    crocategory = c(
      "Inclusion Criteria",
      "Study Procedures",
      "Exclusion Criteria",
      "Exclusion Criteria",
      "Inclusion Criteria"
    ),
    deemedimportant = c("No", "Yes", "Yes", "No", "Yes"),
    stringsAsFactors = FALSE
  )
}

run_eligibility <- function(strNames = "SUBJ") {
  run_from_raw_subj(
    eligibility_raw_subj(),
    strNames,
    raw_ie = eligibility_raw_ie(),
    raw_pd = eligibility_raw_pd()
  )
}

test_that("an I/E violation or an I/E protocol deviation makes a participant Ineligible (#195)", {
  res <- run_eligibility()$Mapped_SUBJ
  res <- res[order(res$subjid), ]

  expect_equal(res$subjid, paste0("S", 1:6))
  expect_equal(
    res$drv_eligibility_status,
    c(
      "Ineligible", # failed exclusion criterion
      "Ineligible", # failed inclusion criterion
      "Eligible", # criteria met; the violation belongs to another study
      "Ineligible", # I/E protocol deviation, not deemed important
      "Eligible", # non-I/E protocol deviation only
      "Ineligible" # both sources, duplicate PD rows
    )
  )
})

test_that("every enrolled participant gets one eligibility row and a non-null status (#195)", {
  res <- run_eligibility()$Mapped_SUBJ

  expect_equal(nrow(res), 6)
  expect_false(anyDuplicated(res$subjid) > 0)
  expect_false(anyNA(res$drv_eligibility_status))
  expect_setequal(unique(res$drv_eligibility_status), c("Eligible", "Ineligible"))
})

test_that("a study without I/E or PD records leaves everyone Eligible (#195)", {
  res <- run_from_raw_subj(eligibility_raw_subj())$Mapped_SUBJ

  expect_equal(nrow(res), 6)
  expect_equal(res$drv_eligibility_status, rep("Eligible", 6))
})

test_that("drv_eligibility_status agrees with Mapped_EXCLUSION.Source != 'Neither' (#195)", {
  raw_subj <- eligibility_raw_subj()
  lRaw <- list(
    Raw_SUBJ = raw_subj,
    Raw_IE = eligibility_raw_ie(),
    Raw_PD = eligibility_raw_pd() %>%
      dplyr::mutate(description = "x", deviationdate = "2025-01-01"),
    Raw_ENROLL = raw_subj[c("studyid", "invid", "country", "subjid", "enrollyn")] %>%
      dplyr::mutate(subjectid = subjid)
  )
  wf <- mapping_workflows(c("SUBJ", "IE", "PD", "ENROLL", "EXCLUSION"))
  bRawOnly <- purrr::map_lgl(wf, ~ all(startsWith(names(.x$spec), "Raw_")))
  mapped <- workr::RunWorkflows(
    wf,
    gsm.mapping::Ingest(lRaw, gsm.mapping::CombineSpecs(wf[bRawOnly]))
  )

  excl <- mapped$Mapped_EXCLUSION
  ineligible_excl <- unique(excl$subjid[excl$Source != "Neither"])
  subj <- mapped$Mapped_SUBJ
  expect_setequal(
    subj$subjid[subj$drv_eligibility_status == "Ineligible"],
    ineligible_excl
  )
})

test_that("drv_eligibility_status reconciles with Mapped_EXCLUSION on lSource (#195)", {
  lSource <- gsm.core::lSource
  skip_if_not(all(c("Raw_SUBJ", "Raw_IE", "Raw_PD", "Raw_ENROLL") %in% names(lSource)))

  wf <- mapping_workflows(c("SUBJ", "IE", "PD", "ENROLL", "EXCLUSION"))
  bRawOnly <- purrr::map_lgl(wf, ~ all(startsWith(names(.x$spec), "Raw_")))
  mapped <- workr::RunWorkflows(
    wf,
    gsm.mapping::Ingest(lSource, gsm.mapping::CombineSpecs(wf[bRawOnly]))
  )

  subj <- mapped$Mapped_SUBJ
  excl <- mapped$Mapped_EXCLUSION
  expect_false(anyNA(subj$drv_eligibility_status))
  expect_equal(nrow(subj), sum(lSource$Raw_SUBJ$enrollyn == "Y", na.rm = TRUE))
  expect_setequal(
    subj$subjid[subj$drv_eligibility_status == "Ineligible"],
    unique(excl$subjid[excl$Source != "Neither"])
  )
})
