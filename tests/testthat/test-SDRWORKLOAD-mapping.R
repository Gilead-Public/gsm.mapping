sdrworkload_raw <- function() {
  list(
    Raw_SITE = data.frame(
      protocol = "S",
      pi_number = c("I1", "I2", "I3", "I4", "I5"),
      site_status = "Active",
      stringsAsFactors = FALSE
    ),
    # Participant-visit grain: site-level fields repeat on every visit row.
    # I1 has three visit rows; I3 has no row; I5 only has a row under another
    # study; I9 is not a study site.
    Raw_SDRWORKLOAD = data.frame(
      study_id = c("S", "S", "S", "S", "S", "T", "S"),
      site_id = c("I1", "I1", "I1", "I2", "I4", "I5", "I9"),
      participant_id = c("P1", "P1", "P2", "P3", NA, "P4", "P5"),
      pending_sdr_visit_count = c(18, 18, 18, 25, 0, 30, 40),
      upcoming_imv_flag = c("No", "No", "No", "Yes", "No", "No", "No"),
      next_imv_start_date = as.Date(c(NA, NA, NA, "2026-12-20", NA, NA, NA)),
      as_of_date = as.Date("2026-12-11"),
      stringsAsFactors = FALSE
    )
  )
}

run_sdrworkload <- function(lRaw) {
  wf <- mapping_workflows("SDRWORKLOAD")
  lData <- gsm.mapping::Ingest(lRaw, gsm.mapping::CombineSpecs(wf))
  workr::RunWorkflows(wf, lData)$Mapped_SDRWORKLOAD
}

test_that("SDRWORKLOAD has one row per study site with its SDR workload (#202)", {
  lRaw <- sdrworkload_raw()
  res <- run_sdrworkload(lRaw)
  res <- res[order(res$invid), ]
  rownames(res) <- NULL

  # Double programming: base R lookup on study + site, not SQL/dplyr.
  sdr <- unique(lRaw$Raw_SDRWORKLOAD[, c(
    "study_id", "site_id", "pending_sdr_visit_count", "upcoming_imv_flag",
    "next_imv_start_date", "as_of_date"
  )])
  idx <- match(
    paste(lRaw$Raw_SITE$protocol, lRaw$Raw_SITE$pi_number),
    paste(sdr$study_id, sdr$site_id)
  )
  expected <- data.frame(
    studyid = lRaw$Raw_SITE$protocol,
    invid = lRaw$Raw_SITE$pi_number,
    pending_sdr_visit_count = as.integer(sdr$pending_sdr_visit_count[idx]),
    upcoming_imv_flag = sdr$upcoming_imv_flag[idx],
    next_imv_start_date = sdr$next_imv_start_date[idx],
    as_of_date = sdr$as_of_date[idx],
    stringsAsFactors = FALSE
  )

  expect_equal(as.data.frame(res), expected)
  expect_type(res$pending_sdr_visit_count, "integer")
  expect_type(res$upcoming_imv_flag, "character")
  expect_s3_class(res$next_imv_start_date, "Date")
  expect_s3_class(res$as_of_date, "Date")
})

test_that("participant-visit rows do not inflate the site count (#202)", {
  res <- run_sdrworkload(sdrworkload_raw())
  expect_equal(nrow(res), 5)
  expect_equal(anyDuplicated(res$invid), 0)
  expect_equal(res$pending_sdr_visit_count[res$invid == "I1"], 18L)
})

test_that("sites without SDR coverage get NA, not 0 or 'No' (#202)", {
  res <- run_sdrworkload(sdrworkload_raw())
  expect_true(is.na(res$pending_sdr_visit_count[res$invid == "I3"]))
  expect_true(is.na(res$upcoming_imv_flag[res$invid == "I3"]))
  expect_equal(res$pending_sdr_visit_count[res$invid == "I4"], 0L)
  expect_equal(res$upcoming_imv_flag[res$invid == "I4"], "No")
  expect_false("I9" %in% res$invid)
})

test_that("SDRWORKLOAD joins on study and site, not site alone (#202)", {
  res <- run_sdrworkload(sdrworkload_raw())
  expect_true(is.na(res$pending_sdr_visit_count[res$invid == "I5"]))
  expect_true(is.na(res$upcoming_imv_flag[res$invid == "I5"]))
})

test_that("conflicting site-level values for one study site error instead of inflating rows (#202)", {
  lRaw <- sdrworkload_raw()
  lRaw$Raw_SDRWORKLOAD$pending_sdr_visit_count[3] <- 19
  expect_error(run_sdrworkload(lRaw), "at most 1 row")
})

test_that("selecting SITE or SDRGCOMP does not pull in the SDRWORKLOAD mapping (#202)", {
  expect_named(mapping_workflows("SITE"), "SITE")
  expect_named(mapping_workflows("SDRGCOMP"), "SDRGCOMP")
})
