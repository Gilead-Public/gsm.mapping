# Package index

## Ingesting source data

- [`Ingest()`](https://gilead-public.github.io/gsm.mapping/dev/reference/Ingest.md)
  : Ingests data from a source based on a given specification.
- [`ApplySpec()`](https://gilead-public.github.io/gsm.mapping/dev/reference/ApplySpec.md)
  **\[stable\]** : Apply Data Specification
- [`CombineSpecs()`](https://gilead-public.github.io/gsm.mapping/dev/reference/CombineSpecs.md)
  : Combine Multiple Specifications

## Mapping workflow steps

Functions called by the mapping workflows in inst/workflow/1_mappings.

- [`MakeLongMeta()`](https://gilead-public.github.io/gsm.mapping/dev/reference/MakeLongMeta.md)
  **\[stable\]** : Helper function to compile "long" group metadata
- [`CalculatePercentage()`](https://gilead-public.github.io/gsm.mapping/dev/reference/CalculatePercentage.md)
  : Helper function to compile "long" group metadata
- [`complete_death()`](https://gilead-public.github.io/gsm.mapping/dev/reference/complete_death.md)
  : combines study completion data, overall response data, and death
  data to output a dataframe containing pd date and death status.
