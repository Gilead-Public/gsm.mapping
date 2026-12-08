# Mappings read each derivation from the domain that defines it (e.g. SUBJ reads
# Mapped_IE and Mapped_PD), so priority must order every producer before its
# consumers: workr::MakeWorkflowList() runs workflows in Priority order.
test_that("every Mapped_* input is produced by a lower-priority mapping", {
  wf <- mapping_workflows(NULL)
  priority <- purrr::map_dbl(wf, ~ .x$meta$Priority)
  producer <- purrr::map_chr(wf, ~ .x$steps[[length(.x$steps)]]$output)

  for (i in seq_along(wf)) {
    inputs <- grep("^Mapped_", names(wf[[i]]$spec), value = TRUE)
    for (input in inputs) {
      j <- which(producer == input)
      expect_length(j, 1)
      expect_true(
        priority[[j]] < priority[[i]],
        label = sprintf(
          "%s (priority %s) runs after %s (priority %s)",
          wf[[i]]$meta$ID, priority[[i]], wf[[j]]$meta$ID, priority[[j]]
        )
      )
    }
  }
})
