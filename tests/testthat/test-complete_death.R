# Data Setup ===================================================================
test <- mapped_data$Mapped_Death

# Testing ======================================================================
test_that("Death workflow uses explicit death and progression responses (#170)", {
  workflows <- workr::MakeWorkflowList(
    strNames = "Death",
    strPath = file.path(
      system.file(package = "gsm.mapping"),
      "workflow",
      "1_mappings"
    )
  )
  params <- workflows[[1]]$steps[[2]]$params
  expect_identical(params$chrDeathResponse, "DEATH")
  expect_identical(params$chrPDResponse, "Progressive Disease")

  source_data <- list(
    Raw_Death = data.frame(
      studyid = character(),
      subjid = character(),
      death_dt = as.Date(character()),
      deathcls = character()
    ),
    Mapped_STUDCOMP = data.frame(
      studyid = "STUDY001",
      subjid = c("DEATH_MATCH", "DEATH_DEFAULT"),
      compreas = c("DEATH", "Death")
    ),
    Mapped_OverallResponse = data.frame(
      studyid = "STUDY001",
      subjid = c("PD_MATCH", "PD_MATCH", "PD_DEFAULT"),
      ovrlresp = c("Progressive Disease", "Progressive Disease", "PD"),
      rs_dt = as.Date(c("2023-06-15", "2023-05-10", "2023-04-01"))
    ),
    Mapped_Randomization = data.frame(
      studyid = "STUDY001",
      subjid = c("DEATH_MATCH", "DEATH_DEFAULT", "PD_MATCH", "PD_DEFAULT"),
      rgmn_dt = as.Date("2023-01-01")
    ),
    Mapped_SUBJ = data.frame(
      studyid = "STUDY001",
      subjid = c("DEATH_MATCH", "DEATH_DEFAULT", "PD_MATCH", "PD_DEFAULT")
    )
  )

  result <- workr::RunWorkflows(workflows, source_data)$Mapped_Death

  expect_identical(sort(result$subjid), c("DEATH_MATCH", "PD_MATCH"))
  expect_true(result$death[result$subjid == "DEATH_MATCH"])
  expect_equal(
    result$pd_date[result$subjid == "PD_MATCH"],
    as.Date("2023-05-10")
  )
})

death_category_data <- function(subj) {
  list(
    Raw_Death = data.frame(
      studyid = "STUDY001",
      subjid = c("S1", "S2", "S9"),
      death_dt = as.Date(c("2023-01-20", "2023-03-01", "2023-02-01")),
      deathcls = "Adverse Event"
    ),
    Mapped_STUDCOMP = data.frame(studyid = "STUDY001", subjid = "S3", compreas = "Completed"),
    Mapped_OverallResponse = data.frame(
      studyid = "STUDY001", subjid = "S3", ovrlresp = "Stable Disease",
      rs_dt = as.Date("2023-02-01")
    ),
    Mapped_Randomization = data.frame(
      studyid = "STUDY001",
      subjid = c("S1", "S2", "S3", "S9"),
      rgmn_dt = as.Date("2023-01-01")
    ),
    Mapped_SUBJ = subj
  )
}

run_death <- function(lData) {
  workflows <- workr::MakeWorkflowList(
    strNames = I("Death"),
    strPath = file.path(system.file(package = "gsm.mapping"), "workflow", "1_mappings")
  )
  workr::RunWorkflows(workflows, lData)$Mapped_Death
}

test_that("Mapped_Death carries each participant's premature death categories from Mapped_SUBJ (gsm.roadmap#617)", {
  subj <- data.frame(
    studyid = "STUDY001",
    subjid = c("S1", "S2", "S3"),
    invid = "I1",
    drv_premature_death_status = c(
      "Premature Death (1-30 days)", "Premature Death (31-90 days)",
      "Non-Death Study Completion <= 90 Days"
    ),
    drv_eligibility_status = c("Ineligible", "Eligible", "Eligible"),
    drv_treatment_related_death = c("Y", "No related fatal AE recorded", "No related fatal AE recorded")
  )
  result <- run_death(death_category_data(subj))
  result <- result[order(result$subjid), ]

  # One row per death; S9 is not in Mapped_SUBJ, so its categories are NA.
  expect_equal(result$subjid, c("S1", "S2", "S9"))
  expect_equal(
    result$drv_premature_death_status,
    c("Premature Death (1-30 days)", "Premature Death (31-90 days)", NA)
  )
  expect_equal(result$drv_eligibility_status, c("Ineligible", "Eligible", NA))
  expect_equal(
    result$drv_treatment_related_death,
    c("Y", "No related fatal AE recorded", NA)
  )
  expect_equal(result$death_dy, c(19, 59, 31))
  expect_false("invid" %in% names(result))
})

test_that("Death still maps when Mapped_SUBJ lacks the premature death categories (gsm.roadmap#617)", {
  subj <- data.frame(studyid = "STUDY001", subjid = c("S1", "S2", "S3"))
  result <- run_death(death_category_data(subj))

  expect_equal(nrow(result), 3)
  expect_false(any(grepl("^drv_", names(result))))
})

testthat::test_that("verify complete_death() internal study_comp filter is working properly (#47)", {
  original_code <- mapped_data$Mapped_STUDCOMP %>%
    filter(.data$compreas == "Death") %>%
    full_join(lSource$Raw_Death, by = "subjid") %>%
    mutate("death" = TRUE)

  double_code <- c(
    mapped_data$Mapped_STUDCOMP %>%
      filter(compreas == "Death") %>%
      pull(subjid),
    lSource$Raw_Death$subjid
  ) %>%
    unique()

  expect_identical(sort(original_code$subjid), sort(double_code))
})

testthat::test_that("verify complete_death() internal response filter is working properly", {
  original_code <- mapped_data$Mapped_OverallResponse %>%
    filter(
      .data$ovrlresp == "PD",
      !is.na(.data$rs_dt)
    ) %>%
    group_by(.data$subjid) %>%
    slice(which.min(.data$rs_dt)) %>%
    rename("pd_date" = "rs_dt") %>%
    ungroup() %>%
    arrange(subjid)

  double_code <- mapped_data$Mapped_OverallResponse %>%
    filter(ovrlresp == "PD") %>%
    group_by(subjid) %>%
    reframe(first_pd = min(rs_dt)) %>%
    arrange(subjid)

  expect_identical(original_code$subjid, double_code$subjid)
  expect_identical(original_code$pd_date, double_code$first_pd)
})

testthat::test_that("verify complete_death() output is valid for data.frame input (#47, #134)", {
  # Double programming rather than a snapshot, so the check holds for whichever
  # test data the run uses (the PR bundle or the published release).
  key <- c("studyid", "subjid")
  raw_death <- lData$Raw_Death %>%
    filter(!is.na(subjid), !is.na(death_dt)) %>%
    transmute(studyid, subjid, death_dt = as.Date(death_dt), deathcls)

  died <- mapped_data$Mapped_STUDCOMP %>%
    filter(compreas == "Death") %>%
    select(all_of(key)) %>%
    bind_rows(select(raw_death, all_of(key))) %>%
    distinct() %>%
    left_join(raw_death, by = key) %>%
    left_join(
      select(mapped_data$Mapped_Randomization, all_of(key), rgmn_dt),
      by = key
    ) %>%
    mutate(death_dy = as.numeric(death_dt - rgmn_dt), death = TRUE)

  pd <- mapped_data$Mapped_OverallResponse %>%
    filter(ovrlresp == "PD", !is.na(rs_dt)) %>%
    group_by(studyid, subjid) %>%
    summarise(pd_date = min(rs_dt), .groups = "drop")

  subj_cols <- intersect(
    names(mapped_data$Mapped_SUBJ),
    c("drv_premature_death_status", "drv_eligibility_status", "drv_treatment_related_death")
  )
  expected <- full_join(died, pd, by = key) %>%
    select(studyid, subjid, death_dt, death_dy, death, deathcls, pd_date) %>%
    left_join(
      select(mapped_data$Mapped_SUBJ, all_of(c(key, subj_cols))),
      by = key
    ) %>%
    arrange(studyid, subjid)

  # The data must exercise deaths with and without dates, and PD-only subjects.
  expect_true(any(expected$death %in% TRUE & !is.na(expected$death_dt)))
  expect_true(any(expected$death %in% TRUE & is.na(expected$death_dt)))
  expect_true(any(is.na(expected$death) & !is.na(expected$pd_date)))

  expect_named(test, names(expected))
  expect_equal(
    as.data.frame(arrange(test, studyid, subjid)),
    as.data.frame(expected),
    ignore_attr = TRUE
  )
})


test_that("complete_death calculates death_dy correctly", {
  # Create test data with known dates for verification
  dfDeath <- data.frame(
    studyid = c("STUDY001", "STUDY001"),
    subjid = c("SUBJ001", "SUBJ002"),
    death_dt = as.Date(c("2023-06-15", "2023-07-20")),
    deathcls = c("Adverse Event", "Disease Progression")
  )

  dfStudyCompletion <- data.frame(
    studyid = c("STUDY001", "STUDY001"),
    subjid = c("SUBJ001", "SUBJ002"),
    compreas = c("Death", "Death")
  )

  dfOverallResponse <- data.frame(
    studyid = c("STUDY001"),
    subjid = c("SUBJ003"),
    ovrlresp = c("PD"),
    rs_dt = as.Date("2023-05-10")
  )

  dfRandomization <- data.frame(
    studyid = c("STUDY001", "STUDY001", "STUDY001"),
    subjid = c("SUBJ001", "SUBJ002", "SUBJ003"),
    rgmn_dt = as.Date(c("2023-01-01", "2023-02-15", "2023-01-15"))
  )

  # Run the function
  result <- complete_death(
    dfDeath = dfDeath,
    dfStudyCompletion = dfStudyCompletion,
    dfOverallResponse = dfOverallResponse,
    dfRandomization = dfRandomization
  )

  # Expected death_dy calculations:
  # SUBJ001: 2023-06-15 - 2023-01-01 = 165 days
  # SUBJ002: 2023-07-20 - 2023-02-15 = 155 days

  # Test that death_dy is calculated correctly
  subj001_result <- result[result$subjid == "SUBJ001", ]
  subj002_result <- result[result$subjid == "SUBJ002", ]

  expect_equal(subj001_result$death_dy, 165)
  expect_equal(subj002_result$death_dy, 155)

  # Test that death status is set correctly
  expect_true(subj001_result$death)
  expect_true(subj002_result$death)

  # Test that death_dt is preserved
  expect_equal(subj001_result$death_dt, as.Date("2023-06-15"))
  expect_equal(subj002_result$death_dt, as.Date("2023-07-20"))
})

test_that("complete_death handles missing randomization dates gracefully (#134)", {
  # Test data with missing randomization date
  dfDeath <- data.frame(
    studyid = "STUDY001",
    subjid = "SUBJ001",
    death_dt = as.Date("2023-06-15"),
    deathcls = "Adverse Event"
  )

  dfStudyCompletion <- data.frame(
    studyid = "STUDY001",
    subjid = "SUBJ001",
    compreas = "Death"
  )

  dfOverallResponse <- data.frame(
    studyid = character(0),
    subjid = character(0),
    ovrlresp = character(0),
    rs_dt = as.Date(character(0))
  )

  dfRandomization <- data.frame(
    studyid = "STUDY001",
    subjid = "SUBJ002", # Different subject - no match
    rgmn_dt = as.Date("2023-01-01")
  )

  # Run the function
  result <- complete_death(
    dfDeath = dfDeath,
    dfStudyCompletion = dfStudyCompletion,
    dfOverallResponse = dfOverallResponse,
    dfRandomization = dfRandomization
  )

  # Test that death_dy is NA when randomization date is missing
  expect_true(is.na(result$death_dy))

  # Test that other fields are still populated correctly
  expect_true(result$death)
  expect_equal(result$death_dt, as.Date("2023-06-15"))
})
