# Get started with gsm.mapping

gsm.mapping turns raw clinical data into the **mapped** data that the
gsm metric workflows (in gsm.kri, gsm.qtl and others) use. It ships one
mapping workflow per domain in `inst/workflow/1_mappings/`, plus a few
functions used by those workflows.

This page maps the simulated raw data in
[`gsm.core::lSource`](https://gilead-public.github.io/gsm.core/reference/lSource.html).
Mapping your own data works the same way, as long as it has the tables
and columns the mapping specs ask for.

``` r

library(gsm.mapping)
```

## 1. Load the mapping workflows

Each domain has a YAML workflow with three parts: `meta` (its ID and
`Priority`), `spec` (the input tables and columns it needs) and `steps`
(how to build the mapped table). Load the ones you need with
[`workr::MakeWorkflowList()`](https://gilead-public.github.io/workr/reference/MakeWorkflowList.html):

``` r

domains <- c("AE", "SITE", "STUDY", "SUBJ")
lMappings <- workr::MakeWorkflowList(
  strNames = domains,
  strPath = "workflow/1_mappings",
  strPackage = "gsm.mapping",
  bExact = TRUE
)
names(lMappings)
#> [1] "AE"    "SUBJ"  "SITE"  "STUDY"
```

`bExact = TRUE` matches names exactly. Without it, `"SITE"` would also
match any workflow whose name contains `SITE`.

## 2. Ingest the raw data

[`CombineSpecs()`](https://gilead-public.github.io/gsm.mapping/dev/reference/CombineSpecs.md)
merges the specs of every workflow into one, and
[`Ingest()`](https://gilead-public.github.io/gsm.mapping/dev/reference/Ingest.md)
uses it to select, rename and type the columns of each raw table:

``` r

lSpec <- CombineSpecs(lMappings)
lRaw <- Ingest(gsm.core::lSource, lSpec)
names(lRaw)
#> [1] "Raw_AE"    "Raw_SUBJ"  "Raw_SITE"  "Raw_SUBJ"  "Raw_STUDY"
str(lRaw$Raw_AE[, 1:5])
#> 'data.frame':    3005 obs. of  5 variables:
#>  $ studyid: chr  "AA-AA-000-0000" "AA-AA-000-0000" "AA-AA-000-0000" "AA-AA-000-0000" ...
#>  $ subjid : chr  "S27733" "S70956" "S71352" "S77274" ...
#>  $ aeser  : chr  "Y" "Y" "N" "N" ...
#>  $ aest_dt: Date, format: "2012-02-16" "2012-02-22" ...
#>  $ aeen_dt: Date, format: "2012-02-19" "2012-02-23" ...
```

Columns that aren’t in the spec are dropped, and each column is
converted to the type the spec declares.

## 3. Run the mapping workflows

[`workr::MakeWorkflowList()`](https://gilead-public.github.io/workr/reference/MakeWorkflowList.html)
sorts the workflows by `Priority`, and
[`workr::RunWorkflows()`](https://gilead-public.github.io/workr/reference/RunWorkflows.html)
runs them in that order, adding each output to the data. A workflow can
therefore use the output of one with a lower priority: for example,
`COUNTRY` counts participants from `Mapped_SUBJ`.

``` r

lMapped <- workr::RunWorkflows(lMappings, lRaw)
names(lMapped)
#> [1] "Mapped_AE"    "Mapped_SUBJ"  "Mapped_SITE"  "Mapped_STUDY"
head(lMapped$Mapped_SITE)
#> # A tibble: 6 × 4
#>   GroupID Param                 Value          GroupLevel
#>   <chr>   <chr>                 <chr>          <chr>     
#> 1 0X5551  studyid               AA-AA-000-0000 Site      
#> 2 0X5551  invid                 0X5551         Site      
#> 3 0X5551  InvestigatorFirstName John           Site      
#> 4 0X5551  InvestigatorLastName  Deer           Site      
#> 5 0X5551  site_status           Active         Site      
#> 6 0X5551  City                  Kumamoto       Site
```

The `Mapped_*` tables are the inputs to the metric workflows in gsm.kri
and gsm.qtl.

## Next steps

- [Mapping
  Specifications](https://gilead-public.github.io/gsm.mapping/dev/articles/mapping_spec.md):
  the spec format, how
  [`Ingest()`](https://gilead-public.github.io/gsm.mapping/dev/reference/Ingest.md),
  [`ApplySpec()`](https://gilead-public.github.io/gsm.mapping/dev/reference/ApplySpec.md)
  and
  [`CombineSpecs()`](https://gilead-public.github.io/gsm.mapping/dev/reference/CombineSpecs.md)
  use it, and the full list of mapped columns for every domain.
- [Adding Domains or
  Variables](https://gilead-public.github.io/gsm.mapping/dev/articles/add_new_domain_var.md):
  how to request or add a domain or variable, with a worked example.
- The [gsm.core data
  model](https://gilead-public.github.io/gsm.core/articles/DataModel.html)
  explains where mapped data fits in the full pipeline.
