source_file <- file.path("R", "create_pub_listing.R")
if (!file.exists(source_file)) {
  source_file <- file.path("..", "R", "create_pub_listing.R")
}
source(source_file)

preprint <- paste0(
  "@article{Shrestha_2026, title={Dengue seroincidence}, ",
  "author={Shrestha, Aastha}, DOI={10.64898/2026.07.14.26357903}, ",
  "publisher={openRxiv}, year={2026}, month=jul}"
)
accepted <- mark_in_press(preprint, "BMC Infectious Diseases")

# A refresh must retain the preprint link without claiming it was published
# on the preprint's date or by the preprint server.
stopifnot(
  grepl("10.64898/2026.07.14.26357903", accepted, fixed = TRUE),
  !grepl("year=|month=|publisher=", accepted),
  grepl("journal={BMC Infectious Diseases}", accepted, fixed = TRUE),
  grepl("pubstate={inpress}", accepted, fixed = TRUE)
)

# Both single-entry and equal-length batches must produce one category per
# paper, rather than interleaving categories throughout the YAML fields.
for (count in 1:2) {
  bib_file <- tempfile(fileext = ".bib")
  create_pub_listing(
    bib = rep(accepted, count), bib_file = bib_file,
    highlight = rep(FALSE, count), categories = rep("in-press", count)
  )
  yaml_file <- sub("\\.bib$", ".yml", bib_file)
  listing <- readLines(yaml_file)
  stopifnot(
    sum(listing == "- author:") == count,
    sum(listing == "  categories: [in-press]") == count,
    sum(listing == "  status: in press") == count,
    sum(listing == "  journal-title: '*BMC Infectious Diseases* (in press)'") ==
      count,
    !any(grepl("^  (issued|date):", listing))
  )
  unlink(yaml_file)
}
