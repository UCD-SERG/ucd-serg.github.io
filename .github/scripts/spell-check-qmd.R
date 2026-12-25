#!/usr/bin/env Rscript
# Spell-check the website's .qmd pages against inst/WORDLIST.
# Run from the repository root.
#
# aiemjoy-cv.qmd is skipped: it is a CV whose publication list is mostly
# author and journal names.

skipped <- "aiemjoy-cv.qmd"

stopifnot(file.exists("inst/WORDLIST"))
files <- list.files(".", pattern = "\\.qmd$", recursive = TRUE,
                    full.names = TRUE)
files <- files[!basename(files) %in% skipped]
stopifnot(length(files) > 0)

results <- spelling::spell_check_files(
  files,
  ignore = readLines("inst/WORDLIST"),
  lang = "en-US"
)
if (nrow(results) > 0) {
  print(results)
  stop("Spelling errors found. Fix them, or add real words to inst/WORDLIST.")
}
message("No spelling errors in ", length(files), " .qmd files.")
