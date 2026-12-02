subj_all_raw <- function() {
  eligibility_subj <- data.frame(
    studyid = "S",
    invid = "I1",
    country = "US",
    subjid = paste0("S", 1:4),
    enrollyn = c("Y", "Y", "N", "N"),
    drv_study_disposition = c(
      "Ongoing",
      "Completed",
      "Screen Failure",
      "Screen Failure"
    ),
    drv_treatment_related_death = NA_character_,
    stringsAsFactors = FALSE
  )
  eligibility_subj
}

subj_all_ie <- function() {
  data.frame(
    studyid = "S",
    subjid = c("S2", "S3"),
    ietestcd = c("EXC01", "INC01"),
    ieorres = c("Yes", "No"),
    stringsAsFactors = FALSE
  )
}

read_mapping_yaml <- function(strName) {
  yaml::read_yaml(system.file(
    "workflow",
    "1_mappings",
    paste0(strName, ".yaml"),
    package = "gsm.mapping"
  ))
}

test_that("SUBJ_ALL keeps screened participants that SUBJ drops (#197)", {
  mapped <- run_from_raw_subj(
    subj_all_raw(),
    c("SUBJ", "SUBJ_ALL"),
    raw_ie = subj_all_ie()
  )
  all_subj <- mapped$Mapped_SUBJ_ALL

  expect_equal(nrow(all_subj), nrow(subj_all_raw()))
  expect_setequal(all_subj$subjid, paste0("S", 1:4))
  expect_equal(nrow(mapped$Mapped_SUBJ), 2)
  expect_equal(
    all_subj$drv_study_disposition[order(all_subj$subjid)],
    c("Ongoing", "Completed", "Screen Failure", "Screen Failure")
  )
  expect_equal(
    all_subj$drv_eligibility_status[order(all_subj$subjid)],
    c("Eligible", "Ineligible", "Ineligible", "Eligible")
  )
})

test_that("the enrolled rows of Mapped_SUBJ_ALL equal Mapped_SUBJ (#197)", {
  mapped <- run_from_raw_subj(
    subj_all_raw(),
    c("SUBJ", "SUBJ_ALL"),
    raw_ie = subj_all_ie()
  )
  enrolled <- mapped$Mapped_SUBJ_ALL %>%
    dplyr::filter(enrollyn == "Y") %>%
    dplyr::arrange(subjid)
  subj <- mapped$Mapped_SUBJ %>% dplyr::arrange(subjid)

  expect_equal(enrolled, subj[names(enrolled)], ignore_attr = TRUE)
  expect_setequal(names(subj), names(enrolled))
})

test_that("SUBJ_ALL declares every SUBJ spec column and runs the same steps without the enrollment filter (#197)", {
  subj <- read_mapping_yaml("SUBJ")
  subj_all <- read_mapping_yaml("SUBJ_ALL")

  expect_equal(subj_all$meta$ID, "SUBJ_ALL")
  expect_equal(subj_all$meta$Priority, subj$meta$Priority)
  expect_setequal(names(subj_all$spec), names(subj$spec))
  for (domain in names(subj$spec)) {
    expect_equal(
      subj_all$spec[[domain]][names(subj$spec[[domain]])],
      subj$spec[[domain]],
      label = paste0("SUBJ_ALL spec for ", domain)
    )
  }
  expect_true("drv_study_disposition" %in% names(subj_all$spec$Raw_SUBJ))

  n <- length(subj$steps)
  expect_equal(length(subj_all$steps), n)
  expect_equal(subj_all$steps[-n], subj$steps[-n])
  expect_match(subj$steps[[n]]$params$strQuery, "enrollyn == 'Y'", fixed = TRUE)
  expect_no_match(subj_all$steps[[n]]$params$strQuery, "enrollyn", fixed = TRUE)
  expect_equal(subj_all$steps[[n]]$output, "Mapped_SUBJ_ALL")
})

test_that("Mapped_SUBJ_ALL covers every lSource participant (#197)", {
  lSource <- gsm.core::lSource
  skip_if_not(all(c("Raw_SUBJ", "Raw_IE", "Raw_PD") %in% names(lSource)))

  wf <- mapping_workflows(I(c("SUBJ", "SUBJ_ALL")))
  mapped <- workr::RunWorkflows(
    wf,
    gsm.mapping::Ingest(lSource, gsm.mapping::CombineSpecs(wf))
  )

  expect_equal(nrow(mapped$Mapped_SUBJ_ALL), nrow(lSource$Raw_SUBJ))
  expect_false(anyNA(mapped$Mapped_SUBJ_ALL$drv_eligibility_status))
  expect_equal(
    sum(mapped$Mapped_SUBJ_ALL$enrollyn == "Y", na.rm = TRUE),
    nrow(mapped$Mapped_SUBJ)
  )
})
