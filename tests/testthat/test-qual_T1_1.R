# A workflow's result is its last step's output; earlier steps are intermediates.
final_output <- function(wf) {
  wf$steps[[length(wf$steps)]]$output
}

# Priority 1 mappings
# These upstream columns may be absent from older source snapshots.
disp_source_fields <- c(
  "drv_study_disposition",
  "drv_last_contact_dt",
  "drv_withdrawn_dt",
  "drv_death_dt",
  "drv_ae_death_dt",
  "rbqm_flags",
  "drv_days_lapsed_enrl_death",
  "drv_premature_death_status",
  "drv_treatment_related_death",
  "drv_ae_medra_coded_terms",
  "drv_time_on_study",
  "drv_time_on_treatment",
  "drv_sae_exposure_period"
)
ae_source_fields <- "drv_sae_late_flag" # absent before gsm.datasim#228's bundle

test_that("Qual: mappings now done by individual domain, test that inputs and outputs of priority 1 mappings are completed as expected (#97, #114, #128, #129, #169, #201)", {
  priority1 <- c(
    "AE.yaml",
    "LB.yaml",
    "PD.yaml",
    "SDRGCOMP.yaml",
    "STUDCOMP.yaml",
    "OverallResponse.yaml",
    "Randomization.yaml"
  )

  mapped_p1_yaml <- map(
    priority1,
    ~ read_yaml(
      file.path(
        system.file(package = "gsm.mapping"),
        "workflow",
        "1_mappings",
        .x
      )
    )
  )

  # Required raw data is in data source
  iwalk(mapped_p1_yaml, ~ expect_true(all(names(.x$spec) %in% names(lData))))

  # Output from yaml is in the mapped data object
  iwalk(
    mapped_p1_yaml,
    ~ expect_true(final_output(.x) %in% names(mapped_data))
  )

  # Needed columns of each raw domain are actually in that raw data
  iwalk(
    mapped_p1_yaml,
    ~ iwalk(.x$spec, function(cols, domain) {
      expect_true(all(
        setdiff(names(cols), ae_source_fields) %in% names(lData[[domain]])
      ))
    })
  )
  # Columns of the primary (first) domain are retained in final data.
  iwalk(
    mapped_p1_yaml,
    ~ expect_true(all(
      setdiff(names(.x$spec[[1]]), ae_source_fields) %in%
        names(mapped_data[[final_output(.x)]])
    ))
  )
})


# Priority 2 Mappings: read the I/E rules from Mapped_IE and Mapped_PD

test_that("Qual: mappings now done by individual domain, test that inputs and outputs of priority 2 mappings are completed as expected (#97, #114, #128, #129, #169, #195)", {
  priority2 <- c("ENROLL.yaml", "SUBJ.yaml")

  mapped_p2_yaml <- map(
    priority2,
    ~ read_yaml(
      file.path(
        system.file(package = "gsm.mapping"),
        "workflow",
        "1_mappings",
        .x
      )
    )
  )

  iwalk(
    mapped_p2_yaml,
    ~ expect_true(all(
      names(.x$spec) %in% c(names(lData), "Mapped_IE", "Mapped_PD")
    ))
  )

  iwalk(
    mapped_p2_yaml,
    ~ expect_true(final_output(.x) %in% names(mapped_data))
  )

  # Needed columns of each input domain are in that raw or mapped data
  iwalk(
    mapped_p2_yaml,
    ~ iwalk(.x$spec, function(cols, domain) {
      input <- if (startsWith(domain, "Raw_")) lData else mapped_data
      expect_true(all(
        setdiff(names(cols), disp_source_fields) %in% names(input[[domain]])
      ))
    })
  )

  # Columns of the primary (first) domain are retained in final data; the
  # other domains only feed derivations.
  iwalk(
    mapped_p2_yaml,
    ~ expect_true(all(
      setdiff(names(.x$spec[[1]]), disp_source_fields) %in%
        names(mapped_data[[final_output(.x)]])
    ))
  )
})

# Priority 3 Mappings: read Mapped_SUBJ

test_that("Qual: mappings now done by individual domain, test that inputs and outputs of priority 3 mappings reading Mapped_SUBJ are completed as expected (#97, #114, #166, #196)", {
  priority3_subj <- c(
    "DATACHG.yaml",
    "DATAENT.yaml",
    "QUERY.yaml",
    "Death.yaml",
    "VS.yaml",
    "IPNS.yaml"
  )

  mapped_p3_subj_yaml <- map(
    priority3_subj,
    ~ read_yaml(
      file.path(
        system.file(package = "gsm.mapping"),
        "workflow",
        "1_mappings",
        .x
      )
    )
  )

  iwalk(
    mapped_p3_subj_yaml,
    ~ expect_true(all(
      names(.x$spec) %in%
        c(
          names(lData),
          "Mapped_SUBJ",
          "Mapped_Randomization",
          "Mapped_OverallResponse",
          "Mapped_STUDCOMP"
        )
    ))
  )

  iwalk(
    mapped_p3_subj_yaml,
    ~ expect_true(
      final_output(.x) %in%
        c(names(mapped_data), "Temp_SubjectLookup", "Temp_Death", "Temp_VS")
    )
  )

  iwalk(
    mapped_p3_subj_yaml,
    ~ expect_true(all(
      names(flatten(.x$spec)) %in%
        c(
          names(lData[names(.x$spec)][[1]]),
          names(lData["Raw_SUBJ"][[1]]),
          names(mapped_data$Mapped_SUBJ),
          names(lData["Raw_Randomization"][[1]]),
          names(lData["Raw_OverallResponse"][[1]]),
          names(lData["Raw_STUDCOMP"][[1]])
        )
    ))
  )
})

# Priority 3 Mappings: site, country and study

test_that("Qual: mappings now done by individual domain, test that inputs and outputs of priority 3 mappings are completed as expected (#97)", {
  priority3 <- c("COUNTRY.yaml", "SITE.yaml", "STUDY.yaml")

  mapped_p3_yaml <- map(
    priority3,
    ~ read_yaml(
      file.path(
        system.file(package = "gsm.mapping"),
        "workflow",
        "1_mappings",
        .x
      )
    )
  )

  iwalk(
    mapped_p3_yaml,
    ~ expect_true(all(names(.x$spec) %in% c(names(lData), "Mapped_SUBJ")))
  )

  temp_objs <- c(
    "Temp_CountryCountsWide",
    "Temp_CTMSSiteWide",
    "Temp_CTMSSite",
    "Temp_SiteCountsWide",
    "Temp_SiteCounts",
    "Temp_CTMSStudyWide",
    "Temp_CTMSStudy",
    "Temp_StudyCountsWide",
    "Temp_StudyCounts"
  )

  iwalk(
    mapped_p3_yaml,
    ~ expect_true(
      flatten(.x$steps)$output %in% c(names(mapped_data), temp_objs)
    )
  )

  iwalk(
    mapped_p3_yaml,
    ~ expect_true(all(
      names(flatten(.x$spec)) %in%
        c(names(lData[names(.x$spec)][[1]]), names(lData["Raw_SUBJ"][[1]]))
    ))
  )
})
