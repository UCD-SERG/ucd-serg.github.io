source_file <- file.path("R", "create_pub_listing.R")
if (!file.exists(source_file)) {
  source_file <- file.path("..", "R", "create_pub_listing.R")
}
source(source_file)

stopifnot(
  normalize_publication_doi(" HTTPS://DOI.ORG/10.1234/EXAMPLE ") ==
    "10.1234/example",
  normalize_publication_doi("https://dx.doi.org/10.1234/EXAMPLE") ==
    "10.1234/example",
  normalize_publication_doi("https://doixorg/10.1234/example") ==
    "https://doixorg/10.1234/example"
)

bib <- paste0(
  "@article{example, author={Example, Anne-Marie B.}, title={A study}, ",
  "journal={Example Journal}, year={2026}, month=nov, ",
  "doi={10.1234/example}}"
)
bib_file <- tempfile(fileext = ".bib")
listing_file <- sub("\\.bib$", ".yml", bib_file)
pmids <- c("10.1234/example" = "12345", "10.1234/unrelated" = "99999")
create_pub_listing(bib = bib, bib_file = bib_file, highlight = FALSE,
                   pmids = pmids)
listing <- yaml::read_yaml(listing_file)[[1]]
stopifnot(
  as.character(listing$pmid) == "12345",
  listing[["citation-title"]] == "A Study",
  identical(unlist(listing[["citation-authors"]], use.names = FALSE),
            "Example AMB")
)

# A supplied identifier must not override one already present in BibTeX.
with_pmid <- sub("}}$", "}, pmid={67890}}", bib)
create_pub_listing(bib = with_pmid, bib_file = bib_file, highlight = FALSE,
                   pmids = pmids)
stopifnot(as.character(yaml::read_yaml(listing_file)[[1]]$pmid) == "67890")

# Missing, unrelated, and invalid identifiers must not produce PubMed links.
for (identifiers in list(character(), pmids[2], c("10.1234/example" = "bad"))) {
  create_pub_listing(bib = bib, bib_file = bib_file, highlight = FALSE,
                     pmids = identifiers)
  stopifnot(is.null(yaml::read_yaml(listing_file)[[1]]$pmid))
}
unlink(listing_file)
