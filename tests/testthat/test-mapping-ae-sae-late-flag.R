# SAE late flag on the AE mapping (gsm.mapping#201). The SAE Timeliness KRI
# (Gilead-BioStats/gsm.roadmap#451) reads drv_sae_late_flag from Mapped_AE:
# "Y"/"N" for SAEs, NA for non-serious AEs and for studies that don't capture
# the SAE awareness date. Routed through the real Ingest -> AE mapping pipeline.

make_sae_late_source <- function() {
  ae <- data.frame(
    studyid = "S",
    subjid = c("S1", "S1", "S2", "S2"),
    aeser = c("Y", "Y", "N", "Y"),
    aest_dt = as.Date(c("2020-01-01", "2020-02-01", "2020-03-01", "2020-04-01")),
    aeen_dt = as.Date(c("2020-01-03", "2020-02-02", "2020-03-02", "2020-04-02")),
    mdrpt_nsv = "Headache",
    mdrsoc_nsv = "Nervous system disorders",
    aetoxgr = c(3L, 2L, 1L, 4L),
    aeongo = "N",
    aerel = "NOT RELATED",
    aeout = "Recovered/Resolved",
    aereldrv = "No",
    aesdth = "No",
    mincreated_dts = as.POSIXct(
      c("2020-01-01", "2020-02-04", "2020-03-01", "2020-04-02"),
      tz = "UTC"
    ),
    drv_sae_late_flag = c("N", "Y", NA, "N"),
    stringsAsFactors = FALSE
  )
  list(Raw_AE = ae)
}

ae_workflow <- function() {
  workr::MakeWorkflowList(
    strNames = "AE",
    strPath = file.path(
      system.file(package = "gsm.mapping"),
      "workflow",
      "1_mappings"
    ),
    bExact = TRUE
  )
}

map_ae <- function(lSourceData) {
  wf <- ae_workflow()
  raw <- gsm.mapping::Ingest(lSourceData, gsm.mapping::CombineSpecs(wf))
  workr::RunWorkflows(wf, raw)$Mapped_AE
}

test_that("AE spec declares drv_sae_late_flag as character (#201)", {
  spec <- gsm.mapping::CombineSpecs(ae_workflow())$Raw_AE

  expect_true("drv_sae_late_flag" %in% names(spec))
  expect_equal(spec$drv_sae_late_flag$type, "character")
  expect_null(spec$drv_sae_late_flag$source_col)
})

test_that("Mapped_AE passes Y, N and NA through without recoding NA (#201)", {
  mapped <- map_ae(make_sae_late_source())

  expect_type(mapped$drv_sae_late_flag, "character")
  expect_identical(mapped$drv_sae_late_flag, c("N", "Y", NA, "N"))
})

test_that("a study without the SAE awareness date maps an all-NA flag as NA (#201)", {
  source <- make_sae_late_source()
  source$Raw_AE$drv_sae_late_flag <- NA
  mapped <- map_ae(source)

  expect_type(mapped$drv_sae_late_flag, "character")
  expect_true(all(is.na(mapped$drv_sae_late_flag)))
  expect_false(any(mapped$drv_sae_late_flag %in% "N"))
})

test_that("the flag leaves the other Mapped_AE columns unchanged (#201)", {
  source <- make_sae_late_source()
  with_flag <- map_ae(source)
  source$Raw_AE$drv_sae_late_flag <- NULL
  without_flag <- suppressWarnings(map_ae(source))

  expect_identical(
    with_flag[setdiff(names(with_flag), "drv_sae_late_flag")],
    without_flag
  )
  expect_equal(nrow(with_flag), 4L)
})
