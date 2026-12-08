# RunWorkflows() passes Mapped_SUBJ whole, so Death must project it before joining.
test_that("Death takes only its own Mapped_SUBJ columns in a combined run (#195)", {
  lMapped <- run_mappings(
    c(
      "IE", "PD", "SUBJ", "STUDCOMP",
      "OverallResponse", "Randomization", "Death"
    ),
    gsm.core::lSource
  )
  death <- lMapped$Mapped_Death

  expect_false(any(grepl("\\.(x|y)$", names(death))))
  expect_true(all(
    c(
      "drv_premature_death_status", "drv_eligibility_status",
      "drv_treatment_related_death"
    ) %in% names(death)
  ))
  expect_false("enrollyn" %in% names(death))
})

test_that("Mapped_SUBJ always carries the fields gsm.kri distributions select (gsm.kri#396)", {
  raw <- ptd_raw()
  res <- run_from_raw_subj(raw)$Mapped_SUBJ

  expect_true(all(
    c(
      "drv_premature_death_status", "drv_treatment_related_death",
      "drv_study_disposition"
    ) %in% names(res)
  ))
  # Not delivered, so NA rather than the G4 "No related fatal AE recorded" label.
  expect_true(all(is.na(res$drv_treatment_related_death)))
})
