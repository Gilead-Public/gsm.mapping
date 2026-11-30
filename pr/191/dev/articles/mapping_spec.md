# Mapping Specifications

This article is the reference for gsm.mapping’s mapping workflows: the
format of a mapping workflow and its `spec`, how the package functions
use the spec, and (at the end) the columns of every domain, generated
from the workflows in `inst/workflow/1_mappings/`.

## Mapping workflow format

Each file in `inst/workflow/1_mappings/` is a workr workflow that builds
one mapped table:

``` yaml
meta:
  Type: Mapped
  ID: COUNTRY
  Description: Country Data Mapping
  Priority: 3
spec:
  Mapped_SUBJ:
    studyid:
      type: character
    country:
      type: character
    invid:
      type: character
    subjid:
      type: character
steps:
  - output: Temp_CountryCountsWide
    name: workr::RunQuery
    params:
      df: Mapped_SUBJ
      strQuery: "SELECT country as GroupID, COUNT(DISTINCT subjid) as ParticipantCount, COUNT(DISTINCT invid) as SiteCount FROM df GROUP BY country"
  - output: Mapped_COUNTRY
    name: gsm.mapping::MakeLongMeta
    params:
      data: Temp_CountryCountsWide
      strGroupLevel: "Country"
```

### `meta`

| Field | Meaning |
|----|----|
| `Type` | Always `Mapped` for mapping workflows. |
| `ID` | The domain name. It matches the file name and the `Mapped_<ID>` output. |
| `Description` | Shown in the table at the end of this article. |
| `Priority` | Run order. [`workr::MakeWorkflowList()`](https://gilead-public.github.io/workr/reference/MakeWorkflowList.html) sorts workflows by `Priority`, so a workflow that reads another mapped table (here `Mapped_SUBJ`, priority 1) needs a higher number. |

### `spec`

`spec` lists the input tables the workflow reads and, for each one, the
columns it needs. Table names are either raw tables (`Raw_<DOMAIN>`) or
mapped tables built by earlier workflows (`Mapped_<DOMAIN>`).

Each column can have these fields:

| Field | Meaning |
|----|----|
| `type` | The type to convert the column to: `character`, `integer`, `numeric`, `logical`, `Date` or `timestamp`. |
| `source_col` | The column’s name in the source data, if it differs. The column is renamed to the spec name. |

Every column in the shipped workflows declares a `type`.

`Date` and `timestamp` values that aren’t already dates are parsed.
Values that can’t be parsed become `NA`, with a warning that gives the
count.

### `steps`

`steps` build the mapped table from the inputs. Each step calls a
function (`name`) with `params` and stores the result as `output`. Later
steps and later workflows can use earlier outputs. Most mappings use one
of these patterns:

| Pattern | Step function | Example |
|----|----|----|
| Pass the raw table through | `=` | `AE` |
| Filter or derive columns with SQL | [`workr::RunQuery`](https://gilead-public.github.io/workr/reference/RunQuery.html) | `SUBJ` keeps enrolled participants |
| Join tables | [`dplyr::left_join`](https://dplyr.tidyverse.org/reference/mutate-joins.html) | `QUERY` |
| Build long-format group metadata | [`gsm.mapping::MakeLongMeta`](https://gilead-public.github.io/gsm.mapping/dev/reference/MakeLongMeta.md) | `COUNTRY`, `SITE`, `STUDY` |
| Derive a percentage | [`gsm.mapping::CalculatePercentage`](https://gilead-public.github.io/gsm.mapping/dev/reference/CalculatePercentage.md) | `STUDY` |
| Domain-specific derivation | [`gsm.mapping::complete_death`](https://gilead-public.github.io/gsm.mapping/dev/reference/complete_death.md) | `Death` |

Derived columns are created by steps, not by the spec: the spec only
describes the inputs.

## How the functions use the spec

``` r

library(gsm.mapping)

dfSource <- data.frame(
  SUBJECT = c("P1", "P2"),
  aest_dt = c("2024-01-05", "not a date"),
  extra = 1:2
)
columnSpecs <- list(
  subjid = list(type = "character", source_col = "SUBJECT"),
  aest_dt = list(type = "Date")
)
ApplySpec(dfSource, columnSpecs, "AE")
```

    ##   subjid    aest_dt
    ## 1     P1 2024-01-05
    ## 2     P2       <NA>

- **[`ApplySpec()`](https://gilead-public.github.io/gsm.mapping/dev/reference/ApplySpec.md)**
  applies one table’s spec to one data frame: it selects the spec’s
  columns, renames `source_col` columns and converts types. In the
  example, `extra` is dropped, `SUBJECT` becomes `subjid` and the
  unparsable date becomes `NA`. Spec columns that aren’t in the data are
  skipped, so a source that lacks an optional column still maps.
- **[`Ingest()`](https://gilead-public.github.io/gsm.mapping/dev/reference/Ingest.md)**
  applies a whole spec to a list of source tables. It calls
  [`ApplySpec()`](https://gilead-public.github.io/gsm.mapping/dev/reference/ApplySpec.md)
  for each table in the spec and names the results `Raw_<DOMAIN>`. It
  errors if a table in the spec is missing from the source.
- **[`CombineSpecs()`](https://gilead-public.github.io/gsm.mapping/dev/reference/CombineSpecs.md)**
  merges the specs of several workflows into one, so
  [`Ingest()`](https://gilead-public.github.io/gsm.mapping/dev/reference/Ingest.md)
  runs once for all of them. A column requested by more than one
  workflow appears once. If two workflows give it different types, the
  first type is used, with a warning.
- **[`workr::RunWorkflows()`](https://gilead-public.github.io/workr/reference/RunWorkflows.html)**
  checks each workflow’s `spec` before running its steps, and errors if
  a table named in the spec isn’t in the data.

The usual sequence is:

``` r

lMappings <- workr::MakeWorkflowList(
  strPath = "workflow/1_mappings",
  strPackage = "gsm.mapping"
)
lRaw <- Ingest(lSourceData, CombineSpecs(lMappings))
lMapped <- workr::RunWorkflows(lMappings, lRaw)
```

See [Get
started](https://gilead-public.github.io/gsm.mapping/dev/articles/gsm.mapping.md)
for a full run on simulated data.

## Mapping Workflows

Currently, there exist **25 domains** that have mapping specifications
for transforming raw/source data into standardized formats for GSM
workflows. Each mapping specification defines the required variables,
their data types, and transformation rules needed to create consistent,
analysis-ready datasets.

The table below shows all available domain mappings with their
specifications. Use the domain dropdown filter to select specific
domains, or use the search and filter functionality to find specific
variable types. Hover over truncated descriptions and dataset names to
see the full text.

#### All Domain Mappings
