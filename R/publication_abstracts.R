normalize_publication_doi <- function(doi) {
  tolower(sub("^https?://(dx\\.)?doi\\.org/", "", trimws(doi),
              ignore.case = TRUE))
}

publication_json <- function(url) {
  handle <- curl::new_handle(
    timeout = 20,
    useragent = paste0(
      "UCD-SeRG website ",
      "(https://github.com/UCD-SERG/ucd-serg.github.io)"
    )
  )
  response <- curl::curl_fetch_memory(url, handle = handle)
  if (response$status_code == 404L) {
    return(NULL)
  }
  if (response$status_code >= 400L) {
    stop("Metadata service returned HTTP ", response$status_code)
  }
  jsonlite::fromJSON(rawToChar(response$content), simplifyVector = FALSE)
}

publication_abstract_record <- function(text, source, license = character(),
                                        pmid = NULL) {
  if (is.null(text) || !nzchar(trimws(text))) {
    return(NULL)
  }
  text <- gsub("</[^>]+>", " ", text)
  text <- xml2::xml_text(xml2::read_html(
    paste0("<div>", text, "</div>"), encoding = "UTF-8",
    options = c("RECOVER", "NOERROR", "NOWARNING", "NONET")
  ))
  text <- trimws(gsub("\\s+", " ", text))
  if (!nzchar(text)) {
    return(NULL)
  }
  # Full locally supplied abstracts are imported separately. For API results,
  # retain full text with an explicit CC BY/CC0 license, otherwise a preview.
  open_license <- license[grepl(
    "creativecommons.org/(licenses/by/|publicdomain/zero/)|^cc[ -]by$|^cc0$",
    license, ignore.case = TRUE
  )]
  full <- length(open_license) > 0L
  words <- strsplit(text, "\\s+")[[1]]
  if (!full && length(words) > 20L) {
    text <- paste0(paste(head(words, 20L), collapse = " "), "…")
  }
  record <- list(abstract = text)
  record[["abstract-source"]] <- source
  record[["abstract-kind"]] <- if (full) "full" else "preview"
  if (full) {
    license_url <- open_license[[1]]
    if (!grepl("^https?://", license_url)) {
      license_url <- if (tolower(license_url) == "cc0") {
        "https://creativecommons.org/publicdomain/zero/1.0/"
      } else {
        "https://creativecommons.org/licenses/by/4.0/"
      }
    }
    record[["abstract-license"]] <- license_url
  }
  if (!is.null(pmid) && grepl("^[0-9]+$", as.character(pmid))) {
    record$pmid <- as.character(pmid)
  }
  record
}

fetch_publication_abstract <- function(doi, request = publication_json) {
  doi <- normalize_publication_doi(doi)
  source <- paste0("https://doi.org/", doi)
  errors <- character()
  query <- utils::URLencode(paste0('DOI:"', doi, '"'), reserved = TRUE)
  europe_pmc <- tryCatch(
    request(paste0(
      "https://www.ebi.ac.uk/europepmc/webservices/rest/search?query=", query,
      "&format=json&resultType=core&pageSize=10"
    )),
    error = function(e) {
      errors <<- c(errors, conditionMessage(e))
      NULL
    }
  )
  records <- europe_pmc$resultList$result
  for (record in records) {
    if (!is.null(record$doi) &&
          identical(normalize_publication_doi(record$doi), doi)) {
      abstract <- publication_abstract_record(
        record$abstractText, source, record$license, record$pmid
      )
      if (!is.null(abstract)) {
        return(abstract)
      }
    }
  }
  crossref <- tryCatch(
    request(paste0("https://api.crossref.org/works/",
                   utils::URLencode(doi, reserved = TRUE))),
    error = function(e) {
      errors <<- c(errors, conditionMessage(e))
      NULL
    }
  )
  record <- crossref$message
  if (!is.null(record$DOI) &&
        identical(normalize_publication_doi(record$DOI), doi)) {
    license <- vapply(record$license, function(x) x$URL, character(1))
    abstract <- publication_abstract_record(record$abstract, source, license)
    if (!is.null(abstract)) {
      return(abstract)
    }
  }
  if (length(errors) == 2L) {
    stop(paste(unique(errors), collapse = "; "))
  }
  NULL
}

update_publication_abstracts <- function(dois,
                                         file = "papers/abstracts.yml",
                                         fetch = fetch_publication_abstract) {
  abstracts <- if (file.exists(file)) yaml::read_yaml(file) else list()
  if (is.null(abstracts)) {
    abstracts <- list()
  }
  for (doi in unique(normalize_publication_doi(dois))) {
    if (!is.null(abstracts[[doi]]$abstract)) {
      next
    }
    message("Looking up abstract: ", doi)
    record <- tryCatch(fetch(doi), error = function(e) {
      message("Abstract lookup unavailable for ", doi, ": ",
              conditionMessage(e))
      NULL
    })
    if (!is.null(record)) {
      abstracts[[doi]] <- record
      yaml::write_yaml(abstracts, file)
    }
  }
  abstracts
}
