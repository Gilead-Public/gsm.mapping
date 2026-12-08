# Reads the SOURCE workflow YAML: under load_all, system.file() resolves to the
# source root, so the directory is passed explicitly rather than by strPackage.
mapping_workflows <- function(strNames) {
  workr::MakeWorkflowList(
    strNames = strNames,
    strPath = file.path(
      system.file(package = "gsm.mapping"),
      "workflow",
      "1_mappings"
    )
  )
}

# Ingests only the raw domains. CombineSpecs() also returns the Mapped_* input
# specs, which Ingest() would apply to the raw source of the same domain.
ingest_raw <- function(lRaw, wf) {
  lSpecs <- purrr::map(wf, ~ .x$spec[startsWith(names(.x$spec), "Raw_")])
  gsm.mapping::Ingest(
    lRaw,
    gsm.mapping::CombineSpecs(lSpecs, bIsWorkflow = FALSE)
  )
}

# Routed through Ingest(): RunWorkflows() alone passes columns whatever the spec says.
run_mappings <- function(strNames, lRaw) {
  wf <- mapping_workflows(I(strNames))
  workr::RunWorkflows(wf, ingest_raw(lRaw, wf))
}

# SUBJ derives drv_eligibility_status from Mapped_IE and Mapped_PD, so a SUBJ
# fixture runs the IE and PD mappings too. Empty by default: every participant
# is Eligible.
empty_raw_ie <- function() {
  data.frame(
    studyid = character(),
    subjid = character(),
    ietestcd = character(),
    ieorres = character(),
    stringsAsFactors = FALSE
  )
}

empty_raw_pd <- function() {
  data.frame(
    studyid = character(),
    subjectenrollmentnumber = character(),
    crocategory = character(),
    deemedimportant = character(),
    stringsAsFactors = FALSE
  )
}

run_from_raw_subj <- function(
  raw,
  strNames = "SUBJ",
  raw_ie = empty_raw_ie(),
  raw_pd = empty_raw_pd()
) {
  run_mappings(
    c("IE", "PD", strNames),
    list(Raw_SUBJ = raw, Raw_IE = raw_ie, Raw_PD = raw_pd)
  )
}

ptd_raw <- function() {
  data.frame(
    studyid = "S",
    invid = "I1",
    country = "US",
    subjid = c("S1", "S2", "S3"),
    enrollyn = "Y",
    drv_treatment_discontinuation_dt = c("2025-02-01", "2025-03-01", NA),
    drv_premature_discontinuation_reason = c(
      NA,
      "Adverse Event, Physician Decision",
      NA
    ),
    drv_days_lapsed_enrl_discontinuation = c(32L, 60L, NA),
    stringsAsFactors = FALSE
  )
}
