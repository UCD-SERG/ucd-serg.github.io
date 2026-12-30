
# ucd-serg.github.io

<!-- badges: start -->
<!-- badges: end -->

The goal of ucd-serg.github.io is to build a website for the UC Davis 
Seroepidemiology Research Group (UCD-SeRG).

References and examples:

- https://quarto.org/docs/websites/
- https://dfolio.fr/posts/2023/2023-08-17_publications
- https://drganghe.github.io/quarto-academic-site-examples.html


## How to update publications

1. add new paper to `papers/DOIs.csv`
2. re-run `data-raw/papers.R` script

The same script retrieves available abstracts by DOI from Europe PMC, falling
back to Crossref, and saves them in `papers/abstracts.yml`. Existing cached
abstracts are reused if a service is unavailable. The initial cache also includes
abstracts from the supplied MEDLINE export. API results without an explicit
CC BY or CC0 license show a short preview and a link to the full abstract.
Abstract metadata is retained but is not displayed on the publications page.
The page combines all papers in one continuous list with preprint/in-press
labels, title-case headings, and Read article/Read preprint and PubMed links.
Journal corrections in `papers/journal-overrides.csv` are reapplied by the
same DOI update script.

For papers accepted without a journal DOI, add their preprint DOI and accepted
journal to `papers/in-press.csv`. They appear in Publications with an "in press"
note, a link to the preprint, and no publication date. Once published, replace
the DOI in `papers/DOIs.csv`, remove "preprint" from its nickname, and remove its row from
`papers/in-press.csv` before regenerating the listings.

## How to update the homepage

The homepage shows the four most recent published papers from `publications.yml`.
Preprints are listed on the full publications page.
Accepted papers without publication dates remain on the full publications page.
Add photos and captions to `photos.yml`; the `order` field controls their position.
The first nine photos appear in the grid, with the rest available under View all.
Change `visible-count` in the homepage listing to adjust the number shown.
Use a smaller `image` for the grid and an optional `full-image` for enlargement.

Typography, colors, and spacing are shared across the site in `styles.css`.
The shared styles cover page titles, section headings, cards, publication lists,
and profiles, including dark mode and smaller screens.

## How to republish this website

1. Author a PR on this repo
2. Merge changes to main (once all CI checks pass and one of the maintainers approves the PR)
3. ssh into the lab server
4. run ./updateHomepage 
