source_file <- file.path("R", "create_pub_listing.R")
if (!file.exists(source_file)) {
  source_file <- file.path("..", "R", "create_pub_listing.R")
}
source(source_file)

stopifnot(
  publication_title_markup(
    "Use of \\<i\\>salmonella enterica\\</i\\> and IgA in south asia"
  ) == "Use of <i>Salmonella enterica</i> and IgA in South Asia",
  publication_title_markup("serocalculator, an r package") ==
    "Serocalculator, an R Package",
  publication_title_markup("Impact of the COVID-19 pandemic") ==
    "Impact of the COVID-19 Pandemic",
  publication_title_markup("*salmonella enterica* infection") ==
    "<i>Salmonella enterica</i> Infection"
)

parts <- publication_title_parts(publication_title_markup(
  "Use of \\<i\\>salmonella enterica\\</i\\> in south asia"
))
stopifnot(
  length(parts) == 3L,
  identical(parts[[2]], list(text = "Salmonella enterica", italic = TRUE)),
  paste0(vapply(parts, function(x) x$text, character(1)), collapse = "") ==
    "Use of Salmonella enterica in South Asia"
)

# Corrections must work whether the DOI metadata omits or supplies a journal,
# and applying a correction twice must not add duplicate fields.
for (entry in c(
  "@article{key, title={A study}, publisher={openRxiv}}",
  "@article{key, title={A study}, journal={Other Journal}}"
)) {
  updated <- set_publication_journal(entry, "medRxiv")
  stopifnot(
    grepl("journal={medRxiv}", updated, fixed = TRUE),
    identical(set_publication_journal(updated, "medRxiv"), updated)
  )
}
