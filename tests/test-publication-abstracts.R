prefix <- if (file.exists("R/publication_abstracts.R")) "." else ".."
source(file.path(prefix, "R", "publication_abstracts.R"))
source(file.path(prefix, "R", "create_pub_listing.R"))

stopifnot(identical(
  publication_title_markup("Responses to \\<i\\>Shigella\\</i\\> infection"),
  "Responses to <i>Shigella</i> Infection"
))

stopifnot(identical(
  normalize_publication_doi(" HTTPS://DOI.ORG/10.1234/EXAMPLE "),
  "10.1234/example"
))

# DOI matching must reject an unrelated search result, even if it comes first.
request <- function(url) {
  list(resultList = list(result = list(
    list(doi = "10.1234/unrelated", abstractText = "Unrelated abstract."),
    list(doi = "10.1234/example", abstractText = "<p>A study abstract.</p>",
         license = "cc by", pmid = "12345")
  )))
}
record <- fetch_publication_abstract("10.1234/example", request)
stopifnot(
  record$abstract == "A study abstract.", record$pmid == "12345",
  record[["abstract-kind"]] == "full",
  record[["abstract-source"]] == "https://doi.org/10.1234/example"
)

# Fall back to Crossref when the biomedical index has no matching record.
request <- function(url) {
  if (grepl("europepmc", url)) {
    return(list(resultList = list(result = list())))
  }
  list(message = list(
    DOI = "10.1234/example",
    abstract = paste(rep("Example", 30), collapse = " ")
  ))
}
preview <- fetch_publication_abstract("10.1234/example", request)
stopifnot(
  preview[["abstract-kind"]] == "preview",
  length(strsplit(preview$abstract, "\\s+")[[1]]) == 20L
)

# Cached abstracts must survive outages and must not be fetched again.
cache_file <- tempfile(fileext = ".yml")
yaml::write_yaml(list("10.1234/example" = record), cache_file)
fetch_state <- new.env(parent = emptyenv())
fetch_state$calls <- 0L
failed_fetch <- function(doi) {
  fetch_state$calls <- fetch_state$calls + 1L
  stop("Service unavailable")
}
cached <- update_publication_abstracts(
  c("10.1234/example", "10.1234/missing"), cache_file, failed_fetch
)
stopifnot(
  fetch_state$calls == 1L,
  identical(cached[["10.1234/example"]], record)
)
unlink(cache_file)

# The existing BibTeX-to-listing step must retain abstracts, author initials,
# and an existing PMID, rather than replacing it with cached metadata.
bib <- paste0(
  "@article{example, author={Example, Anne-Marie B.}, title={A study}, ",
  "journal={Example Journal}, year={2026}, month=nov, ",
  "doi={10.1234/example}, pmid={67890}}"
)
bib_file <- tempfile(fileext = ".bib")
create_pub_listing(
  bib = bib, bib_file = bib_file, highlight = FALSE,
  abstracts = list("10.1234/example" = record)
)
listing_file <- sub("\\.bib$", ".yml", bib_file)
listing <- yaml::read_yaml(listing_file)[[1]]
stopifnot(
  listing$abstract == record$abstract,
  listing[["abstract-kind"]] == "full",
  listing[["citation-title"]] == "A Study",
  identical(listing[["citation-authors"]], "Example AMB"),
  as.character(listing$pmid) == "67890"
)
unlink(listing_file)
