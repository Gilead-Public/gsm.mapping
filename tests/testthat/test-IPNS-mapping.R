test_that("IPNS recodes each status to its ordinal and report label (#162, #166)", {
  mapped <- list(
    Mapped_SUBJ = data.frame(
      studyid = "S",
      subjid = c("S1", "S2", "S3", "S4"),
      invid = "I1",
      country = "US",
      drv_enrollment_dt = as.Date("2025-01-01"),
      drv_ip_dosed = c("Y", "N", "N", "N"),
      drv_ip_first_dose_dt = as.Date(c("2025-01-05", NA, NA, NA)),
      drv_enrl_first_dose_days = c(5L, NA, NA, NA),
      drv_days_lapsed_since_enrl = c(NA, 10L, 60L, 60L),
      drv_ip_nonstarter_status = c(
        "Dosed",
        "Potential Non-Starter within window",
        "Potential Non-Starter outside window",
        "Confirmed Non-Starter"
      ),
      drv_kit_assigned = c("Y", "N", "Y", NA),
      drv_drg_completion = NA_character_,
      stringsAsFactors = FALSE
    )
  )

  res <- workr::RunWorkflows(mapping_workflows("IPNS"), mapped)$Mapped_IPNS

  expect_equal(nrow(res), 4)
  expect_equal(res$ipns_status_ord, c(0, 1, 2, 3))
  expect_equal(
    res$ipns_status,
    c(
      "Dosed",
      "Potential IP non-starter - within window",
      "Potential IP non-starter - outside window",
      "Confirmed IP non-starter"
    )
  )
  expect_equal(res$drv_kit_assigned, c("Y", "N", "Y", NA))
})

test_that("an unrecognised status yields NA, keeping the subject in the denominator (#162, #166)", {
  mapped <- list(
    Mapped_SUBJ = data.frame(
      studyid = "S",
      subjid = "S9",
      invid = "I1",
      country = "US",
      drv_enrollment_dt = as.Date("2025-01-01"),
      drv_ip_dosed = "N",
      drv_ip_first_dose_dt = as.Date(NA),
      drv_enrl_first_dose_days = NA_integer_,
      drv_days_lapsed_since_enrl = 60L,
      drv_ip_nonstarter_status = "Something Else",
      drv_kit_assigned = "N",
      drv_drg_completion = NA_character_,
      stringsAsFactors = FALSE
    )
  )

  res <- workr::RunWorkflows(mapping_workflows("IPNS"), mapped)$Mapped_IPNS

  expect_equal(nrow(res), 1)
  expect_true(is.na(res$ipns_status_ord))
  expect_true(is.na(res$ipns_status))
})

test_that("drv_kit_assigned reaches Mapped_SUBJ and Mapped_IPNS unchanged (#166)", {
  raw <- data.frame(
    studyid = "S",
    invid = "I1",
    country = "US",
    subjid = c("S1", "S2", "S3", "S4"),
    enrollyn = c("Y", "Y", "Y", "N"),
    drv_enrollment_dt = as.Date(c(
      "2025-01-01",
      "2025-01-01",
      "2025-01-01",
      NA
    )),
    drv_ip_dosed = c("Y", "N", "N", NA),
    drv_ip_first_dose_dt = as.Date(c("2025-01-05", NA, NA, NA)),
    drv_enrl_first_dose_days = c(5L, NA, NA, NA),
    drv_days_lapsed_since_enrl = c(NA, 60L, 60L, NA),
    drv_ip_nonstarter_status = c(
      "Dosed",
      "Confirmed Non-Starter",
      "Potential Non-Starter outside window",
      NA
    ),
    drv_kit_assigned = c("Y", "N", NA, NA),
    drv_drg_completion = NA_character_,
    stringsAsFactors = FALSE
  )
  mapped <- run_from_raw_subj(raw, c("SUBJ", "IPNS"))

  expect_equal(mapped$Mapped_SUBJ$drv_kit_assigned, c("Y", "N", NA))
  expect_equal(mapped$Mapped_IPNS$drv_kit_assigned, c("Y", "N", NA))
})

ip_treatment_subj <- function() {
  cases <- data.frame(
    drv_ip_dosed = c(
      "Y", "Y", "Y", "Y", "Y", " y ",
      "N", "N", "N",
      "Y", NA, "N", "N", "X"
    ),
    drv_drg_completion = c(
      NA, "", "N", "Potential No", "Y", "Y",
      NA, NA, NA,
      "y", NA, NA, NA, NA
    ),
    drv_ip_nonstarter_status = c(
      rep("Dosed", 6),
      "Potential Non-Starter within window",
      "Potential Non-Starter outside window",
      "Confirmed Non-Starter",
      "Dosed", "Dosed", "Dosed", "Something Else", "Dosed"
    ),
    stringsAsFactors = FALSE
  )
  data.frame(
    studyid = "S",
    subjid = paste0("S", seq_len(nrow(cases))),
    invid = "I1",
    country = "US",
    drv_enrollment_dt = as.Date("2025-01-01"),
    cases,
    drv_ip_first_dose_dt = as.Date(NA),
    drv_enrl_first_dose_days = NA_integer_,
    drv_days_lapsed_since_enrl = 60L,
    drv_kit_assigned = "Y",
    stringsAsFactors = FALSE
  )
}

test_that("ip_treatment_status combines non-starter status with drv_drg_completion like gsm.kri ipm_ClassifyParticipants() (#196)", {
  res <- workr::RunWorkflows(
    mapping_workflows("IPNS"),
    list(Mapped_SUBJ = ip_treatment_subj())
  )$Mapped_IPNS

  expect_equal(
    res$ip_treatment_status,
    c(
      "Treatment ongoing", # null completion
      "Treatment ongoing", # empty completion
      "Premature treatment discontinuation",
      "Potential premature treatment discontinuation",
      "Treatment complete per protocol",
      "Treatment complete per protocol", # dosed flag is trimmed and upper-cased
      "Potential IP non-starter - within window",
      "Potential IP non-starter - outside window",
      "Confirmed IP non-starter",
      "Unrecognized status", # completion values are case-sensitive
      "Unrecognized status", # dosed flag missing
      "Unrecognized status", # not dosed but status Dosed
      "Unrecognized status", # unknown non-starter status
      "Unrecognized status" # dosed flag neither Y nor N
    )
  )
})

test_that("ip_treatment_status_ord follows the IP Monitoring stack order (#196)", {
  res <- workr::RunWorkflows(
    mapping_workflows("IPNS"),
    list(Mapped_SUBJ = ip_treatment_subj())
  )$Mapped_IPNS

  expect_equal(
    res$ip_treatment_status_ord,
    c(7, 7, 4, 5, 8, 8, 1, 2, 3, 6, 6, 6, 6, 6)
  )
  # One ordinal per label.
  expect_equal(
    nrow(unique(res[c("ip_treatment_status", "ip_treatment_status_ord")])),
    length(unique(res$ip_treatment_status))
  )
})

test_that("every lSource participant gets a recognised ip_treatment_status (#196)", {
  lSource <- gsm.core::lSource
  skip_if_not("drv_drg_completion" %in% names(lSource$Raw_SUBJ))

  wf <- mapping_workflows(c("SUBJ", "IPNS"))
  bRawOnly <- purrr::map_lgl(wf, ~ all(startsWith(names(.x$spec), "Raw_")))
  mapped <- workr::RunWorkflows(
    wf,
    gsm.mapping::Ingest(lSource, gsm.mapping::CombineSpecs(wf[bRawOnly]))
  )
  res <- mapped$Mapped_IPNS

  expect_equal(nrow(res), nrow(mapped$Mapped_SUBJ))
  expect_length(res$ip_treatment_status, nrow(res))
  expect_false(anyNA(res$ip_treatment_status))
  expect_false(anyNA(res$ip_treatment_status_ord))
  expect_true(all(
    res$ip_treatment_status[res$drv_ip_dosed == "Y"] %in% c(
      "Treatment ongoing",
      "Premature treatment discontinuation",
      "Potential premature treatment discontinuation",
      "Treatment complete per protocol"
    )
  ))
})
