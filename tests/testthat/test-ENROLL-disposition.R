test_that("ENROLL adds drv_study_disposition for every screened participant (#197)", {
  res <- run_enroll(enroll_raw())

  expect_equal(nrow(res), nrow(enroll_raw()))
  expect_equal(res$subjid, paste0("S", 1:3))
  expect_type(res$drv_study_disposition, "character")
  expect_equal(
    res$drv_study_disposition,
    c("Ongoing", "Screen Failure", "In Screening")
  )
  # The numerator (sf_reason, #179) and denominator share one row and subjectid.
  expect_equal(res$subjectid, enroll_raw()$subjectid)
  expect_equal(
    res$sf_reason[res$enrollyn == "N"],
    c("Inclusion/Exclusion criteria not met", "Withdrawal by subject")
  )
})

test_that("ENROLL takes only drv_study_disposition from Raw_SUBJ (#197)", {
  raw_subj <- enroll_raw_subj()
  raw_subj$invid <- "OTHER"
  raw_subj$country <- "OTHER"
  raw_subj$enrollyn <- "Y"
  res <- run_enroll(enroll_raw(), raw_subj)

  expect_setequal(
    names(res),
    c(
      "studyid",
      "invid",
      "country",
      "subjid",
      "subjectid",
      "enrollyn",
      "enroll_dt",
      "sf_reason",
      "drv_study_disposition"
    )
  )
  expect_equal(res$invid, enroll_raw()$invid)
  expect_equal(res$country, enroll_raw()$country)
  expect_equal(res$enrollyn, enroll_raw()$enrollyn)
})

test_that("ENROLL keeps every Raw_ENROLL row when Raw_SUBJ lacks a participant (#197)", {
  res <- run_enroll(enroll_raw(), enroll_raw_subj()[1:2, ])

  expect_equal(nrow(res), 3)
  expect_equal(res$drv_study_disposition, c("Ongoing", "Screen Failure", NA))
})

test_that("ENROLL still maps a study whose Raw_SUBJ lacks drv_study_disposition (#197)", {
  raw_subj <- enroll_raw_subj()
  raw_subj$drv_study_disposition <- NULL
  res <- run_enroll(enroll_raw(), raw_subj)

  expect_equal(nrow(res), 3)
  expect_false("drv_study_disposition" %in% names(res))
  expect_equal(res$subjectid, enroll_raw()$subjectid)
})

test_that("ENROLL adds only drv_study_disposition when run alongside SUBJ (#197)", {
  # CombineSpecs() widens Raw_SUBJ to the SUBJ spec; ENROLL must not pick it up.
  lRaw <- list(
    Raw_ENROLL = enroll_raw(),
    Raw_SUBJ = enroll_raw_subj(),
    Raw_IE = empty_raw_ie(),
    Raw_PD = empty_raw_pd()
  )
  wf <- mapping_workflows(I(c("IE", "PD", "SUBJ", "ENROLL")))
  mapped <- workr::RunWorkflows(
    wf,
    gsm.mapping::Ingest(lRaw, gsm.mapping::CombineSpecs(wf))
  )

  expect_equal(
    names(mapped$Mapped_ENROLL),
    names(run_enroll(enroll_raw()))
  )
  expect_equal(nrow(mapped$Mapped_SUBJ), 1)
})

test_that("Mapped_ENROLL covers every lSource participant with Raw_SUBJ's disposition (#197)", {
  lSource <- gsm.core::lSource
  skip_if_not("drv_study_disposition" %in% names(lSource$Raw_SUBJ))

  wf <- mapping_workflows(I(c("IE", "PD", "SUBJ", "ENROLL")))
  mapped <- workr::RunWorkflows(
    wf,
    gsm.mapping::Ingest(lSource, gsm.mapping::CombineSpecs(wf))
  )
  enroll <- mapped$Mapped_ENROLL
  expected <- dplyr::left_join(
    lSource$Raw_ENROLL[c("studyid", "subjid")],
    lSource$Raw_SUBJ[c("studyid", "subjid", "drv_study_disposition")],
    by = c("studyid", "subjid")
  )

  expect_equal(nrow(enroll), nrow(lSource$Raw_ENROLL))
  expect_equal(
    enroll$drv_study_disposition[order(enroll$subjid)],
    expected$drv_study_disposition[order(expected$subjid)]
  )

  # The enrolled rows carry the same disposition as Mapped_SUBJ.
  enrolled <- enroll[enroll$enrollyn == "Y", c("subjid", "drv_study_disposition")]
  subj <- mapped$Mapped_SUBJ[c("subjid", "drv_study_disposition")]
  expect_equal(
    enrolled[order(enrolled$subjid), ],
    subj[order(subj$subjid), ],
    ignore_attr = TRUE
  )
})
