devtools::load_all()

library(rcrossref)
library(dplyr)


dois_df <- read.csv("papers/DOIs.csv")
dois <- dois_df |> dplyr::pull(DOI)

# Identify preprints based on nickname
is_preprint <- grepl("preprint", dois_df$nickname, ignore.case = TRUE)
categories <- ifelse(is_preprint, "preprint", "")

# Accepted papers retain their preprint links until a journal DOI is available.
in_press <- read.csv("papers/in-press.csv")
doi_ids <- normalize_publication_doi(dois)
in_press_index <- match(tolower(doi_ids), tolower(in_press$DOI))
categories[!is.na(in_press_index)] <- "in-press"

bibtex_entries <-
  cr_cn(doi_ids, format = "bibtex") |>
  unlist() |>
  stringr::str_trim(side = "left") |>
  normalize_bibtex_months()

# Preserve journal corrections when registration metadata names the publisher.
journal_overrides <- read.csv("papers/journal-overrides.csv")
journal_index <- match(tolower(doi_ids), tolower(journal_overrides$DOI))
for (i in which(!is.na(journal_index))) {
  bibtex_entries[[i]] <- set_publication_journal(
    bibtex_entries[[i]], journal_overrides$journal[[journal_index[[i]]]]
  )
}

for (i in which(!is.na(in_press_index))) {
  bibtex_entries[[i]] <- mark_in_press(
    bibtex_entries[[i]], in_press$journal[[in_press_index[[i]]]]
  )
}

# Optional PubMed identifiers preserve links without another metadata service.
pmids <- if ("PMID" %in% names(dois_df)) {
  setNames(as.character(dois_df$PMID), doi_ids)
} else {
  character()
}

bibtex_entries |>
  cat(file = "publications.bib")

bibtex_entries |> create_pub_listing(categories = categories,
                                     pmids = pmids)
