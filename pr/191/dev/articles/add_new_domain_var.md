# Adding Domains or Variables

There are two ways to get a new domain or variable into gsm.mapping:

- [Request it](#requesting-a-new-domain-or-variable) by opening an
  issue, if you aren’t changing the package yourself.
- [Add it yourself](#adding-a-domain-yourself) in a pull request. The
  worked example below adds a domain from scratch.

The [Mapping
Specifications](https://gilead-public.github.io/gsm.mapping/dev/articles/mapping_spec.md)
article describes the workflow and spec format used here.

## Requesting a new domain or variable

This section explains how to submit a request for a new domain or
variable.

------------------------------------------------------------------------

### 1. **Navigate to the GitHub Issues Page**

1.  Visit the repository’s GitHub
    [page](https://github.com/Gilead-Public/gsm.mapping).
2.  Click on the **Issues** tab located at the top of the repository
    page and click the green **New Issue** button.
3.  Or click
    [here](https://github.com/Gilead-Public/gsm.mapping/issues/new/choose)

### 2. **Open a New Issue**

1.  Select the template labeled **“Request New Domain or Variable”**.

### 3. **Complete the Request Template**

Provide detailed and clear information to ensure the request can be
addressed efficiently. Use the following structure:

#### A. **Request Title**

- Use the format:
  `Request for New Domain/Variable: [Domain Name or Variable Name]`

#### B. **Details Section**

Complete the following fields:

1.  **Domain Name** (if applicable):
    - Provide the name of the domain (e.g., `AE` for Adverse Events,
      `LB` for Laboratory Tests).
    - If this domain has dependencies on other domains, please specify
      them. (e.g. the `COUNTRY` domain depends on `SUBJ` domain.) This
      will help aid the priority/order in which the workflow is run.
2.  **Variable Name(s):**
    - List the variable(s) you need added (e.g., `AESEV` for Adverse
      Event Severity).
    - If this variable has an original source, provide the name of the
      source column.
3.  **Variable Metadata:**
    - Provide detailed metadata for each variable, including:
      - Expected Data Type (e.g., character, numeric, Date, timestamp,
        logical)
4.  **Rationale for Addition:**
    - Explain why this domain or variable is important for your
      monitoring needs. Include specific use cases if possible.
5.  **Example Data:**
    - Provide example data or mock-up rows illustrating how the domain
      or variable should look in the pseudo-SDTM format.
6.  **References (if any):**
    - Include any references to regulatory guidance, protocol
      requirements, or study documentation supporting this request.

#### C. **Additional Context (Optional)**

- Add any additional context, such as:
  - Link to related issues or discussions.
  - Challenges you are facing without this domain or variable.

### 4. **Submit the Issue**

1.  Review your request for completeness and accuracy.
2.  Click the **Submit new issue** button.

### 5. **Follow Up on the Request**

- Monitor your issue for updates or comments from the maintainers.
- Respond promptly to any questions or requests for clarification.
- Collaborate with the team as needed to finalize the implementation.

------------------------------------------------------------------------

## Adding a domain yourself

This example adds a concomitant medications domain, `CM`, that maps
`Raw_CM` to `Mapped_CM`. It keeps medications that started on or after
the first dose and adds each participant’s site from `Mapped_SUBJ`.

### 1. Write the workflow

Create `inst/workflow/1_mappings/CM.yaml`:

``` r

cm_yaml <- '
meta:
  Type: Mapped
  ID: CM
  Description: Concomitant Medication Data Mapping
  Priority: 2
spec:
  Raw_CM:
    subjid:
      type: character
    cmtrt:
      type: character
    cmstdat:
      type: Date
      source_col: cm_start_date
  Mapped_SUBJ:
    subjid:
      type: character
    invid:
      type: character
    firstdosedate:
      type: Date
steps:
  - output: Temp_CM
    name: dplyr::left_join
    params:
      x: Raw_CM
      "y": Mapped_SUBJ
      by: subjid
  - output: Mapped_CM
    name: workr::RunQuery
    params:
      df: Temp_CM
      strQuery: "SELECT subjid, invid, cmtrt, cmstdat FROM df WHERE cmstdat >= firstdosedate"
'
```

Points to check:

- **`ID` and file name.** Both are `CM`, and the final output is
  `Mapped_CM`. Workflows are selected by name with substring matching
  unless `bExact = TRUE`, so don’t choose a name that contains an
  existing one (for example `SITEBURDEN` contains `SITE`).
- **`Priority`.** This workflow reads `Mapped_SUBJ` (priority 1), so it
  needs a higher priority.
- **`spec`.** List every input table and only the columns the steps use,
  with their types. Use `source_col` when the source column has a
  different name (here `cm_start_date`).
- **`steps`.** Derive columns in steps. Intermediate outputs (`Temp_CM`)
  are available to later steps. Quote the `"y"` parameter of
  [`dplyr::left_join`](https://dplyr.tidyverse.org/reference/mutate-joins.html):
  YAML reads a bare `y` as `TRUE`.

### 2. Run it on example data

Before adding tests, run the workflow on a small data set. `Mapped_SUBJ`
comes from the `SUBJ` workflow, which is run first here because it has a
lower priority:

``` r

library(gsm.mapping)

lSource <- list(
  Raw_CM = data.frame(
    subjid = c("P1", "P1", "P2"),
    cmtrt = c("Paracetamol", "Ibuprofen", "Aspirin"),
    cm_start_date = c("2024-01-02", "2024-03-01", "2024-02-10")
  ),
  Raw_SUBJ = data.frame(
    studyid = "S1",
    subjid = c("P1", "P2"),
    invid = c("0001", "0002"),
    enrollyn = "Y",
    firstdosedate = as.Date(c("2024-02-01", "2024-02-01"))
  )
)

lWorkflows <- c(
  workr::MakeWorkflowList(
    strNames = "SUBJ",
    strPath = "workflow/1_mappings",
    strPackage = "gsm.mapping",
    bExact = TRUE
  ),
  list(CM = yaml::yaml.load(cm_yaml))
)

lRaw <- Ingest(lSource, CombineSpecs(lWorkflows))
lMapped <- workr::RunWorkflows(lWorkflows, lRaw)
lMapped$Mapped_CM
#>   subjid invid     cmtrt    cmstdat
#> 1     P1  0001 Ibuprofen 2024-03-01
#> 2     P2  0002   Aspirin 2024-02-10
```

[`Ingest()`](https://gilead-public.github.io/gsm.mapping/dev/reference/Ingest.md)
keeps only the spec columns that exist in the source, so this small
example maps even though `Raw_SUBJ` lacks most of the `SUBJ` spec
columns.

### 3. Add tests

Add `tests/testthat/test-mapping-cm.R`. Test the spec and the mapped
output through the real
[`Ingest()`](https://gilead-public.github.io/gsm.mapping/dev/reference/Ingest.md)
and workflow, as the existing mapping tests do:

``` r

make_cm_source <- function() {
  list(
    Raw_CM = data.frame(
      subjid = c("P1", "P1"),
      cmtrt = c("Paracetamol", "Ibuprofen"),
      cm_start_date = c("2024-01-02", "2024-03-01")
    ),
    Raw_SUBJ = data.frame(
      subjid = "P1", invid = "0001", enrollyn = "Y",
      firstdosedate = as.Date("2024-02-01")
    )
  )
}

run_cm_mapping <- function(lSourceData) {
  wf <- workr::MakeWorkflowList(
    strNames = c("SUBJ", "CM"),
    strPath = file.path(system.file(package = "gsm.mapping"), "workflow", "1_mappings"),
    bExact = TRUE
  )
  raw <- gsm.mapping::Ingest(lSourceData, gsm.mapping::CombineSpecs(wf))
  workr::RunWorkflows(wf, raw)$Mapped_CM
}

test_that("CM spec declares the columns it maps (#NNN)", {
  wf <- workr::MakeWorkflowList(
    strNames = "CM",
    strPath = file.path(system.file(package = "gsm.mapping"), "workflow", "1_mappings"),
    bExact = TRUE
  )
  spec <- gsm.mapping::CombineSpecs(wf)$Raw_CM
  expect_equal(spec$cmstdat$type, "Date")
  expect_equal(spec$cmstdat$source_col, "cm_start_date")
})

test_that("Mapped_CM keeps medications started on or after first dose (#NNN)", {
  mapped <- run_cm_mapping(make_cm_source())
  expect_equal(mapped$cmtrt, "Ibuprofen")
})
```

Add a NEWS bullet describing the new mapped table and its columns.

### 4. Follow-on changes in other packages

A new mapping is usually only the first step:

- **Simulated data (gsm.datasim).** To include the domain in the shared
  test data
  ([`gsm.core::lSource`](https://gilead-public.github.io/gsm.core/reference/lSource.html)),
  gsm.datasim needs a `Raw_CM` generator and an entry in its bundle
  config. **Merge the gsm.mapping workflow first**: the test data build
  runs the installed gsm.mapping workflows, so the bundle entry fails
  without it. See gsm.datasim’s [Test data
  bundles](https://gilead-public.github.io/gsm.datasim/articles/testdata-bundles.html)
  article.
- **Metrics (gsm.kri, gsm.qtl).** A metric workflow that uses the new
  table lists `Mapped_CM` in its own spec.

## Adding a variable to an existing domain

To pass a new source column through an existing mapping:

1.  Add the column, its `type` and any `source_col` to the workflow’s
    `spec`.
2.  If the workflow’s steps select columns explicitly (for example a
    `RunQuery` with a column list, or
    [`dplyr::select`](https://dplyr.tidyverse.org/reference/select.html)),
    add it there too. Workflows that pass the table through (`name: =`)
    or use `SELECT *` need no step change.
3.  Add a test that the spec declares the column and that it reaches the
    mapped table, and a test that the mapping still runs on source data
    without the column, if older extracts may lack it.
    `test-mapping-ae-fatal-cols.R` is an example.
4.  Add a NEWS bullet.
5.  If the column should appear in the shared test data, add it to the
    gsm.datasim generator for that domain.
