enroll_raw <- function() {
  data.frame(
    studyid = "S",
    invid = "I1",
    country = "US",
    subjid = paste0("S", 1:3),
    subjectid = paste0("0001-", 1:3),
    enrollyn = c("Y", "N", "N"),
    enroll_dt = c("2025-01-01", NA, NA),
    sfreas = c(NA, "Inclusion/Exclusion criteria not met", "Withdrawal by subject"),
    stringsAsFactors = FALSE
  )
}

# ENROLL takes drv_study_disposition from Raw_SUBJ (#197), so fixtures supply both.
enroll_raw_subj <- function() {
  data.frame(
    studyid = "S",
    invid = "I1",
    country = "US",
    subjid = paste0("S", 1:3),
    enrollyn = c("Y", "N", "N"),
    drv_study_disposition = c("Ongoing", "Screen Failure", "In Screening"),
    stringsAsFactors = FALSE
  )
}

# Routed through Ingest(): RunWorkflows() alone passes columns whatever the spec says.
run_enroll <- function(raw, raw_subj = enroll_raw_subj()) {
  wf <- mapping_workflows(I("ENROLL"))
  workr::RunWorkflows(
    wf,
    gsm.mapping::Ingest(
      list(Raw_ENROLL = raw, Raw_SUBJ = raw_subj),
      gsm.mapping::CombineSpecs(wf)
    )
  )$Mapped_ENROLL
}
