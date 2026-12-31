# taken from
# https://github.com/mcanouil/mickael.canouil.fr/blob/main/publications.r # nolint: line_length_linter

normalize_publication_doi <- function(doi) {
  tolower(sub("^https?://(dx\\.)?doi\\.org/", "", trimws(doi),
              ignore.case = TRUE))
}

normalize_bibtex_months <- function(entries) {
  # Crossref can emit full month names (and "Sept"); Pandoc only retains
  # the month when BibTeX uses a standard three-letter month macro.
  month_names <- c(month.name, "Sept")
  month_macros <- c(tolower(month.abb), "sep")

  unname(vapply(
    entries,
    FUN = function(entry) {
      characters <- strsplit(entry, "", fixed = TRUE)[[1]]
      depth <- 0L
      field_start <- FALSE
      in_quotes <- FALSE
      escaped <- FALSE
      index <- 1L

      while (index <= length(characters)) {
        character <- characters[[index]]
        if (in_quotes) {
          if (character == '"' && !escaped) {
            in_quotes <- FALSE
          }
          escaped <- character == "\\" && !escaped
          index <- index + 1L
          next
        }
        if (character == "{") {
          depth <- depth + 1L
        } else if (character == "}") {
          depth <- depth - 1L
        } else if (character == '"') {
          in_quotes <- TRUE
        } else if (depth == 1L && character == ",") {
          field_start <- TRUE
        } else if (depth == 1L && field_start && !grepl("\\s", character)) {
          field_start <- FALSE
          field_end <- index + 4L
          if (field_end <= length(characters)) {
            field_name <- tolower(
              paste0(characters[index:field_end], collapse = "")
            )
          }
          if (field_end <= length(characters) && field_name == "month") {
            value_start <- field_end + 1L
            while (value_start <= length(characters) &&
                   grepl("\\s", characters[[value_start]])) { # nolint: indentation_linter, line_length_linter.
              value_start <- value_start + 1L
            }
            if (value_start <= length(characters) &&
                characters[[value_start]] == "=") { # nolint: indentation_linter, line_length_linter.
              value_start <- value_start + 1L
              while (value_start <= length(characters) &&
                     grepl("\\s", characters[[value_start]])) { # nolint: indentation_linter, line_length_linter.
                value_start <- value_start + 1L
              }
              value_end <- value_start
              if (characters[[value_start]] == "{") {
                value_depth <- 1L
                value_end <- value_end + 1L
                while (value_end <= length(characters) && value_depth > 0L) {
                  value_depth <- value_depth +
                    (characters[[value_end]] == "{") -
                    (characters[[value_end]] == "}")
                  value_end <- value_end + 1L
                }
                value_end <- value_end - 1L
                value <- paste0(
                  characters[(value_start + 1L):(value_end - 1L)],
                  collapse = ""
                )
              } else if (characters[[value_start]] == '"') {
                value_end <- value_end + 1L
                while (value_end <= length(characters) &&
                       characters[[value_end]] != '"') { # nolint: indentation_linter, line_length_linter.
                  value_end <- value_end + 1L
                }
                value <- paste0(
                  characters[(value_start + 1L):(value_end - 1L)],
                  collapse = ""
                )
              } else {
                while (value_end <= length(characters) &&
                       !characters[[value_end]] %in% c(",", "}")) { # nolint: indentation_linter, line_length_linter.
                  value_end <- value_end + 1L
                }
                value_end <- value_end - 1L
                value <- paste0(
                  characters[value_start:value_end],
                  collapse = ""
                )
              }
              month_index <- match(tolower(trimws(value)), tolower(month_names))
              if (!is.na(month_index)) {
                return(paste0(
                  paste0(characters[seq_len(value_start - 1L)], collapse = ""),
                  month_macros[[month_index]],
                  paste0(
                    characters[seq.int(value_end + 1L, length(characters))],
                    collapse = ""
                  )
                ))
              }
            }
          }
        }
        index <- index + 1L
      }
      entry
    },
    FUN.VALUE = character(1)
  ))
}

mark_in_press <- function(entry, journal) {
  # These dates and the publisher describe the preprint, not the accepted paper.
  entry <- gsub(
    paste0(
      ",\\s*(year|month|date|publisher)\\s*=\\s*",
      "(\\{[^{}]*\\}|\"[^\"]*\"|[^,}]+)"
    ),
    "", entry, ignore.case = TRUE, perl = TRUE
  )
  entry <- set_publication_journal(entry, journal)
  sub(
    "\\s*}\\s*$",
    ", note={In press; DOI links to preprint}, pubstate={inpress}}",
    entry
  )
}

publication_author_names <- function(authors) {
  vapply(authors, function(author) {
    if (!is.null(author$literal)) {
      return(author$literal)
    }
    given <- if (is.null(author$given)) "" else author$given
    parts <- strsplit(given, "[[:space:].-]+")[[1]]
    initials <- paste0(substr(parts[nzchar(parts)], 1, 1), collapse = "")
    paste(c(author[["non-dropping-particle"]], author$family, initials),
          collapse = " ") |>
      trimws()
  }, character(1), USE.NAMES = FALSE)
}

publication_title_markup <- function(title) {
  title <- gsub("\\\\+(?=[<>])", "", title, perl = TRUE)
  title <- gsub("\\*([^*]+)\\*", "<i>\\1</i>", title, perl = TRUE)
  matches <- gregexpr("<i>.*?</i>", title, ignore.case = TRUE, perl = TRUE)
  italics <- regmatches(title, matches)[[1]]
  placeholders <- paste0("SERGITALIC", seq_along(italics), "TOKEN")
  if (length(italics) > 0L) {
    regmatches(title, matches) <- list(placeholders)
  }
  title <- tools::toTitleCase(title)
  title <- gsub("\\br Package\\b", "R Package", title)
  title <- gsub("\\b(Hepatitis|Hemolysin) e\\b", "\\1 E", title)
  title <- gsub("\\bParatyphi a\\b", "Paratyphi A", title)
  escape_html <- function(text) {
    text <- gsub("&", "&amp;", text, fixed = TRUE)
    text <- gsub("<", "&lt;", text, fixed = TRUE)
    gsub(">", "&gt;", text, fixed = TRUE)
  }
  title <- escape_html(title)
  for (i in seq_along(italics)) {
    name <- gsub("</?i>", "", italics[[i]], ignore.case = TRUE)
    substr(name, 1, 1) <- toupper(substr(name, 1, 1))
    markup <- paste0("<i>", escape_html(name), "</i>")
    title <- gsub(placeholders[[i]], markup, title, fixed = TRUE)
  }
  title
}

set_publication_journal <- function(entry, journal) {
  field <- paste0(
    ",\\s*journal\\s*=\\s*",
    "(\\{[^{}]*\\}|\"[^\"]*\"|[^,}]+)"
  )
  value <- paste0(", journal={", journal, "}")
  if (grepl(field, entry, ignore.case = TRUE, perl = TRUE)) {
    return(sub(field, value, entry, ignore.case = TRUE, perl = TRUE))
  }
  sub("\\s*}\\s*$", paste0(value, "}"), entry)
}

publication_title_parts <- function(markup) {
  document <- xml2::read_html(
    paste0("<div>", markup, "</div>"), encoding = "UTF-8",
    options = c("RECOVER", "NOERROR", "NOWARNING", "NONET")
  )
  nodes <- xml2::xml_find_all(document, "//body/div/node()")
  lapply(nodes, function(node) {
    list(text = xml2::xml_text(node), italic = xml2::xml_name(node) == "i")
  })
}

create_pub_listing <- function(bib = bibtex::read.bib(bib_file),
                               bib_file = "publications.bib",
                               author = "Canouil",
                               highlight = seq_along(bibtex_entries) < 3, # nolint: line_length_linter
                               categories = NULL,
                               pmids = character()) {
  articles <- lapply(
    X = bib[bib != ""],
    FUN = function(ibib) {
      f <- tempfile()
      on.exit(unlink(f))
      writeLines(ibib, f)
      article <- tail(
        head(
          system(
            command = glue::glue(
              "pandoc {f} --standalone --from=bibtex --to=markdown"
            ),
            intern = TRUE
          ),
          -2
        ),
        -3
      )
      # Quote dates so YAML doesn't interpret year-only values as numbers
      article <- article |>
        stringr::str_replace(
          "^(\\s*issued:\\s*)(\\d{4}(?:-\\d{2}(?:-\\d{2})?)?)\\s*$",
          '\\1"\\2"'
        )
      journal_title <- grep("  container-title:", article, value = TRUE) |>
        stringr::str_replace(
          "  container-title: (.*)",
          "  journal-title: '*\\1*'"
        )
      if ("  status: in press" %in% article) {
        journal_title <- sub("'$", " (in press)'", journal_title)
      }
      article <- c(
        article,
        journal_title,
        grep("  issued:", article, value = TRUE) |>
          stringr::str_replace("  issued: ", "  date: "),
        grep("doi:", article, value = TRUE) |>
          stringr::str_replace("  doi: ", "  path: https://doi.org/")
      )
      data <- yaml::yaml.load(paste(article, collapse = "\n"))[[1]]
      citation <- list()
      parts <- publication_title_parts(publication_title_markup(data$title))
      citation[["citation-title"]] <- paste0(
        vapply(parts, function(x) x$text, character(1)), collapse = ""
      )
      citation[["citation-title-parts"]] <- parts
      if (length(data$author) > 0L) {
        citation[["citation-authors"]] <- as.list(
          publication_author_names(data$author)
        )
      }
      fields <- strsplit(yaml::as.yaml(citation), "\n", fixed = TRUE)[[1]]
      article <- c(article, paste0("  ", fields))
      if (is.null(data$pmid) && !is.null(data$doi)) {
        pmid <- unname(pmids[normalize_publication_doi(data$doi)])
        if (length(pmid) == 1L && !is.na(pmid) && grepl("^[0-9]+$", pmid)) {
          article <- c(article, paste0("  pmid: '", pmid, "'"))
        }
      }
      article
    }
  )
  articles <- mapply(
    FUN = function(x, h) c(x, paste("  highlight:", as.integer(h))),
    articles, highlight, SIMPLIFY = FALSE
  )
  if (!is.null(categories)) {
    articles <- mapply(
      FUN = function(x, cat) {
        if (!is.na(cat) && cat != "") {
          c(x, paste0("  categories: [", cat, "]"))
        } else {
          x
        }
      },
      articles, categories, SIMPLIFY = FALSE
    )
  }
  writeLines(text = unlist(articles),
             con = sub("\\.bib$", ".yml", bib_file))

}
