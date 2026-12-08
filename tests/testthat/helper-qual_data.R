library(yaml)

set.seed(123)

## Declare all the data
lSource <- gsm.core::lSource

# Step 0 - Data Ingestion - standardize tables/columns names
lData <- list(
  Raw_SUBJ = lSource$Raw_SUBJ,
  Raw_AE = lSource$Raw_AE,
  Raw_PD = lSource$Raw_PD %>%
    rename(subjid = subjectenrollmentnumber) %>%
    rename(dvdecod = crocategory) %>%
    rename(dvterm = description) %>%
    rename(dvdtm = deviationdate),
  Raw_LB = lSource$Raw_LB %>%
    mutate(
      lbtstnam = "ALT (SGPT)",
      rptresn = 25
    ),
  Raw_STUDCOMP = lSource$Raw_STUDCOMP,
  Raw_SDRGCOMP = lSource$Raw_SDRGCOMP %>%
    mutate(phase = as.character(phase)),
  Raw_DATACHG = lSource$Raw_DATACHG %>%
    rename(subject_nsv = subjectname),
  Raw_DATAENT = lSource$Raw_DATAENT %>%
    rename(subject_nsv = subjectname),
  Raw_QUERY = lSource$Raw_QUERY %>%
    rename(subject_nsv = subjectname),
  # sfreas (#179) arrives with gsm.datasim#215; until the test data carries it,
  # supply an empty sf_reason as for deathcls below.
  Raw_ENROLL = if ("sfreas" %in% names(lSource$Raw_ENROLL)) {
    lSource$Raw_ENROLL %>% rename(sf_reason = sfreas)
  } else {
    lSource$Raw_ENROLL %>% mutate(sf_reason = NA_character_)
  },
  Raw_SITE = lSource$Raw_SITE %>%
    rename(studyid = protocol) %>%
    rename(invid = pi_number) %>%
    rename(InvestigatorFirstName = pi_first_name) %>%
    rename(InvestigatorLastName = pi_last_name) %>%
    rename(City = city) %>%
    rename(State = state) %>%
    rename(Country = country),
  Raw_STUDY = lSource$Raw_STUDY %>%
    rename(studyid = protocol_number),
  Raw_PK = lSource$Raw_PK %>%
    rename(visit = foldername),
  Raw_IE = lSource$Raw_IE,
  Raw_VISIT = lSource$Raw_VISIT %>%
    rename(visit = foldername),
  Raw_Death = lSource$Raw_Death %>%
    mutate(deathcls = NA_character_),
  Raw_OverallResponse = lSource$Raw_OverallResponse %>%
    rename(response_folder = foldername) %>%
    # gsm.core::lSource supplies rs_dt as a character string; coerce to Date to
    # match the mapping spec (rs_dt: type: Date) and the production Ingest() path.
    mutate(rs_dt = as.Date(rs_dt)),
  Raw_Randomization = lSource$Raw_Randomization,
  # This helper feeds RunWorkflows directly, bypassing Ingest(), so columns use
  # the spec's mapped names rather than the raw source names (project, bsaentry).
  Raw_VS = data.frame(
    studyid = "STUDY01",
    subjid = "SUBJ01",
    visit = "Visit 1",
    vs_dt = as.Date("2024-01-01"),
    vsperf_std = "Y",
    weight = 70,
    height = 170,
    sysbp = 120,
    diabp = 80,
    pulse = 72,
    temp = 37,
    resp = 16,
    bsa = 1.8
  )
)

## Data with missing values (15% NA's)

## specify domains; IPNS derives from Mapped_SUBJ, so it has no raw domain
domains <- c(gsub("Raw_", "", names(lData)), "IPNS")

## Get Mapped data
mappings_wf <- workr::MakeWorkflowList(
  strNames = domains,
  strPath = file.path(
    system.file(package = "gsm.mapping"),
    "workflow",
    "1_mappings"
  )
)

for (workflow_name in names(mappings_wf)) {
  if (identical(mappings_wf[[workflow_name]]$meta$ID, "Death")) {
    mappings_wf[[workflow_name]]$steps[[2]]$params$chrDeathResponse <- "Death"
    mappings_wf[[workflow_name]]$steps[[2]]$params$chrPDResponse <- "PD"
  }
}

gsm.core::SetLogLevel(level = "WARN")
mapped_data <- workr::RunWorkflows(mappings_wf, lData)
gsm.core::SetLogLevel(level = "DEBUG")

mapping_output <- map(mappings_wf, ~ .x$steps[[1]]$output) %>% unlist()
