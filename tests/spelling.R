if (requireNamespace("spelling", quietly = TRUE)) {
  # error = FALSE: the vignette/.Rmd check reports spelling problems but does
  # not fail the test run.
  # The website's .qmd pages are checked separately, in CI, by
  # .github/scripts/spell-check-qmd.R: this file runs under R CMD check,
  # where the pages are not present. To check them locally, run
  # `Rscript .github/scripts/spell-check-qmd.R` from the repository root.
  spelling::spell_check_test(vignettes = TRUE, error = FALSE,
                             skip_on_cran = TRUE)
}
