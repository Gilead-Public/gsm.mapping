# Changelog

## gsm.mapping v1.4.0

This minor release expands mapping support for study disposition,
eligibility, premature death, SAE timeliness, exposure denominators, IP
treatment, and site risk assessment.

- `AE` passes the SAE late flag `drv_sae_late_flag` (character) to
  `Mapped_AE` for the SAE Timeliness KRI
  ([\#201](https://github.com/Gilead-Public/gsm.mapping/issues/201),
  Gilead-BioStats/gsm.roadmap#451): `"Y"` when the SAE was entered in
  EDC more than one day after the SAE awareness date, otherwise `"N"`.
  Values pass through unchanged, and `NA` (non-serious AEs, and studies
  that don’t capture the awareness date) is never recoded to `"N"`.
  Custom `Raw_AE` sources must supply `drv_sae_late_flag`; it may be all
  `NA`.
- `SUBJ` passes three upstream AE / SAE exposure denominators to
  `Mapped_SUBJ`: `drv_time_on_study`, `drv_time_on_treatment` and
  `drv_sae_exposure_period`
  ([\#192](https://github.com/Gilead-Public/gsm.mapping/issues/192),
  Gilead-BioStats/gsm.roadmap#481). Studies whose `Raw_SUBJ` does not
  yet carry them still map, without the columns. `timeonstudy` and
  `timeontreatment` are unchanged.
- Added the `SDRWORKLOAD` mapping, producing `Mapped_SDRWORKLOAD` with
  each study site’s pending source data review visit count
  (`pending_sdr_visit_count`), upcoming interim monitoring visit flag
  (`upcoming_imv_flag`), `next_imv_start_date` and `as_of_date` from the
  Redshift SDR Workload product, for the SDR Workload KRI. The product
  is joined on study and site and reduced to one row per study site, so
  participant-visit rows do not inflate the site count. Sites without a
  product row get `NA`, not 0 or `No`, and conflicting values for one
  study site raise an error
  ([\#202](https://github.com/Gilead-Public/gsm.mapping/issues/202),
  Gilead-BioStats/gsm.roadmap#451).
- `Mapped_EXCLUSION` gains `iecat_concat`, the inclusion/exclusion
  category of each code in `ietestcd_concat`
  ([\#188](https://github.com/Gilead-Public/gsm.mapping/issues/188)).
- `SUBJ` passes four premature death fields to `Mapped_SUBJ`:
  `drv_days_lapsed_enrl_death`, `drv_premature_death_status`,
  `drv_treatment_related_death` and `drv_ae_medra_coded_terms`
  ([\#193](https://github.com/Gilead-Public/gsm.mapping/issues/193),
  Gilead-BioStats/gsm.roadmap#121).
- `SUBJ` adds `drv_eligibility_status` (“Eligible” / “Ineligible”) to
  `Mapped_SUBJ`. A participant is Ineligible with an I/E violation or
  any I/E protocol deviation, the same rule as `Mapped_EXCLUSION`.
  `SUBJ` reads the violations in `Mapped_IE` and the I/E deviations
  flagged in `Mapped_PD`
  ([\#195](https://github.com/Gilead-Public/gsm.mapping/issues/195)).
- `PD` adds `ie_deviation` to `Mapped_PD`: “Y” for an inclusion or
  exclusion criteria deviation, whatever `deemedimportant` says. `SUBJ`
  and `EXCLUSION` read it rather than repeat the rule
  ([\#195](https://github.com/Gilead-Public/gsm.mapping/issues/195)).
- `SUBJ` maps a null `drv_treatment_related_death` to “No related fatal
  AE recorded” (Gilead-BioStats/gsm.roadmap#121 G4).
- `IPNS` adds `ip_treatment_status`, combining
  `drv_ip_nonstarter_status` with `drv_drg_completion` into the IP
  Monitoring report statuses, and its stack order
  `ip_treatment_status_ord`. `IPNS` now requires `drv_drg_completion`
  ([\#196](https://github.com/Gilead-Public/gsm.mapping/issues/196)).
- `ENROLL` adds `drv_study_disposition` from `Raw_SUBJ`, so every
  screened participant, enrolled or not, carries a study disposition
  (kri0012 denominator). `ENROLL` now reads the `Raw_SUBJ` domain; a
  study that does not deliver the column still maps without it
  ([\#197](https://github.com/Gilead-Public/gsm.mapping/issues/197)).
- `ENROLL` maps the screen failure reason `sfreas` to `sf_reason`
  ([\#179](https://github.com/Gilead-Public/gsm.mapping/issues/179)).
  raw+ leaves `sfreas` blank for I/E failures, so a screen failure with
  a blank `sfreas` and an I/E violation in `Mapped_IE` gets
  “Inclusion/Exclusion criteria not met”. `ENROLL` now reads
  `Mapped_IE`.
- Mapping priorities follow these dependencies. `SUBJ` and `ENROLL` move
  to priority 2, after `IE` and `PD`. `EXCLUSION` and the `Mapped_SUBJ`
  consumers (`DATACHG`, `DATAENT`, `Death`, `IPNS`, `QUERY`, `VS`) move
  to priority 3. A caller that runs a subset of mappings must include
  `IE` and `PD` with `SUBJ`, and `IE` with `ENROLL`.
- `Death` adds each participant’s `drv_premature_death_status`,
  `drv_eligibility_status` and `drv_treatment_related_death` from
  `Mapped_SUBJ` to `Mapped_Death`, so kri0015’s category breakdown
  counts the same deaths as its numerator
  (Gilead-BioStats/gsm.roadmap#617). `Death` now reads `Mapped_SUBJ`;
  columns the study does not deliver are left out.
- `SUBJ` passes six upstream study disposition fields to `Mapped_SUBJ`:
  `drv_study_disposition`, `drv_last_contact_dt`, `drv_withdrawn_dt`,
  `drv_death_dt`, `drv_ae_death_dt` and `rbqm_flags`
  ([\#169](https://github.com/Gilead-Public/gsm.mapping/issues/169)).
- Added the `BURDEN` mapping, producing `Mapped_BURDEN` with each study
  site’s DQS active-protocol count (`active_protocol_count`) for the
  Site Burden KRI. Sites without a DQS row get `NA`, not 0, and
  conflicting counts for one site raise an error
  ([\#182](https://github.com/Gilead-Public/gsm.mapping/issues/182)).
- `ENROLL`, `SUBJ`, `EXCLUSION` and `STUDY` accept `enrollyn` as `Y`/`N`
  or `Yes`/`No`, matching on the first letter
  ([\#207](https://github.com/Gilead-Public/gsm.mapping/issues/207)).

## gsm.mapping v1.3.0

This minor release adds the fatal adverse event fields needed for the
Premature Deaths report’s Fatal AE Listing.

- `AE` passes three fatal adverse event fields to `Mapped_AE`: `aeout`
  (outcome), `aereldrv` (derived relatedness) and `aesdth` (serious:
  resulted in death)
  ([\#135](https://github.com/Gilead-Public/gsm.mapping/issues/135)).

## gsm.mapping v1.2.0

This minor release adds the mappings needed for the IP Monitoring (IP
non-starters and premature treatment discontinuation) and Repeat
Measurements metrics.

- `LB` adds the `rptresn` (reported numeric result) and `lbtstnam`
  fields
  ([\#129](https://github.com/Gilead-Public/gsm.mapping/issues/129)).
- The `Death` workflow gains `chrDeathResponse` and `chrPDResponse`
  arguments to pass discontinuation reason and overall response values
  explicitly
  ([\#170](https://github.com/Gilead-Public/gsm.mapping/issues/170)).
- Added a Vital Signs mapping (`VS.yaml`), producing `Mapped_VS` with
  participant, site, and country identifiers alongside the vitals
  measurements
  ([\#128](https://github.com/Gilead-Public/gsm.mapping/issues/128),
  [\#164](https://github.com/Gilead-Public/gsm.mapping/issues/164)).
- Added the `IPNS` mapping, recoding `drv_ip_nonstarter_status` to an
  ordinal `ipns_status_ord` (0-3, `NA` for unrecognised statuses)
  ([\#162](https://github.com/Gilead-Public/gsm.mapping/issues/162)).
- `SUBJ` passes `drv_kit_assigned` through to `Mapped_SUBJ`, and `IPNS`
  adds it and a display label, `ipns_status`, to `Mapped_IPNS`
  ([\#166](https://github.com/Gilead-Public/gsm.mapping/issues/166)).
- `SUBJ` passes four premature treatment discontinuation fields to
  `Mapped_SUBJ`: `drv_treatment_discontinuation_dt`,
  `drv_premature_discontinuation_reason`,
  `drv_days_lapsed_enrl_discontinuation` and `drv_drg_completion`
  ([\#160](https://github.com/Gilead-Public/gsm.mapping/issues/160),
  [\#174](https://github.com/Gilead-Public/gsm.mapping/issues/174)).

## gsm.mapping v1.1.6

This patch release removes the log4r package dependency, because the
log4r package was archived on CRAN
([\#143](https://github.com/Gilead-Public/gsm.mapping/issues/143),
[\#113](https://github.com/Gilead-Public/gsm.mapping/issues/113)).

## gsm.mapping 1.1.5

This release migrates query execution and workflow discovery to the new
`workr` package and includes mapping and documentation improvements.

**Changes:** - Migrated `RunQuery()` and `MakeWorkflowList()` calls from
`gsm.core` to the new `workr` package across
[`ApplySpec()`](https://gilead-public.github.io/gsm.mapping/dev/reference/ApplySpec.md),
the R functions, and all mapping workflow specs. - Fixed
[`ApplySpec()`](https://gilead-public.github.io/gsm.mapping/dev/reference/ApplySpec.md)
to quote SQL column identifiers, so source/target columns with special
characters or reserved words map correctly. - Added the `deathcls` field
to the Death mapping (`Death.yaml`). - Converted the Example Mapping
Workflow article from `.R` to `.Rmd` for a richer, rendered walkthrough
on the package site.

## gsm.mapping 1.1.4

This patch release updates the GitHub action workflows to align with the
new federated action framework in `gsm.utils`

## gsm.mapping 1.1.3

This minor update includes new/updated domain mapping specs, improved
mapping documentation, and expanded qualification/unit testing and CI
workflows.

**Changes:** - Added
[`complete_death()`](https://gilead-public.github.io/gsm.mapping/dev/reference/complete_death.md)
to `gsm.mapping` and updated the Death workflow spec to use it
(including calculating `death_dy` with `Randomization` data). -
Refreshed mapping-spec vignette to auto-discover YAML domains and render
a richer, filterable mapping table. - Added qualification/unit tests
(including snapshots) and modernized GitHub Actions workflows (qcthat +
new pkgdown workflow), alongside version bump/remotes update.

## gsm.mapping 1.1.2

This patch release adds `db_lock_dt` to spec of `STUDY.yaml` and makes
wording/phrasing changes for `EXCLUSION.yaml`.

## gsm.mapping 1.1.1

This patch release adds new contributor guidelines and standardized
issue templates.

## gsm.mapping 1.1.0

### Notable Changes:

**New Mapping Workflows:** A new workflow for inclusion/exclusion data
has been added, denoted as ‘IE’. PR
[\#69](https://github.com/Gilead-BioStats/gsm.mapping/pull/69)

**Other Updates:** We have made small modifications to most mappings to
include `studyid` and harmonize across other `gsm` ecosystem packages
like `gsm.datasim`. PR
[\#73](https://github.com/Gilead-BioStats/gsm.mapping/pull/73)

## gsm.mapping 1.0.2

This patch release updates the description file to incorporate min
version for [gsm.core](https://gilead-public.github.io/gsm.core).

## gsm.mapping 1.0.1

This patch release adds a new mapping yaml for PK Compliance data and
updates the mappings for `gsm.endpoints`

## gsm.mapping 1.0.0

We are excited to announce the first major release of the `gsm.mapping`
package, which contains essential mapping-specific functions and
workflows for the GSM (Good Statistical Modeling) pipeline. This release
introduces significant improvements, new features, and bug fixes, all
aimed at improving the ease of use and functionality for users working
with data mapping in the GSM pipeline.

### Notable Changes:

**Namespaces in Function Calls:** We have standardized the function
calls in workflows by adding namespaces to enhance modularity and avoid
potential conflicts. This change helps improve readability and
maintainability. PR
[\#32](https://github.com/Gilead-BioStats/gsm.mapping/pulls/32)

**New Mapping Workflows:** A set of new workflows for handling
gsm.endpoints and PK mapping have been added, streamlining the process
of managing and utilizing endpoints within the pipeline. PR
[\#31](https://github.com/Gilead-BioStats/gsm.mapping/pulls/31)

**Replacing `clindata` with `gsm.datasim`:** Replaced `clindata` with
`gsm.datasim`, improving the data simulation workflow. PR
[\#41](https://github.com/Gilead-BioStats/gsm.mapping/pulls/41)

**`gsm.core` Update:** The package has been updated to use gsm.core
instead of the previously used gsm, ensuring compatibility with the new
modular approach to the gsm pipeline. PR
[\#46](https://github.com/Gilead-BioStats/gsm.mapping/pulls/46)

**Vignette Updates:** Several improvements were made to the
documentation and vignettes, providing users with clearer and more
informative examples for using the mapping workflows, as well as . PR
[\#44](https://github.com/Gilead-BioStats/gsm.mapping/pulls/44)

### Other Updates:

- Minor bug fixes and performance enhancements across various modules of
  the package.
- Improved error handling and logging for better debugging and workflow
  tracking.

For detailed information on the changes, please refer to the individual
pull requests linked above.

## gsm.mapping 0.0.2

This initial release migrates the mapping-specific functions, workflows
and documentation from `{gsm}` to
[gsm.mapping](https://github.com/Gilead-Public/gsm.mapping).
