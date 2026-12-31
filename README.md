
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

The script retrieves citation metadata from Crossref and builds the publication
listings. The page combines all papers in one continuous list with preprint and
in-press labels, title-case headings, and Read article/Read preprint links.
The optional `PMID` column in `papers/DOIs.csv` supplies PubMed links; adding a DOI
alone is sufficient for a new publication. Existing PubMed identifiers have been
preserved in that column. Journal corrections in `papers/journal-overrides.csv`
are reapplied by the same DOI update script.

The lint workflow also runs every `tests/test-*.R` script, including regression
checks for publication formatting, accepted papers, and PubMed links.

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
The current gallery uses the existing smaller images for enlargement too,
avoiding downloads of the large original photographs. Original photos and PDFs
are preserved locally under `.original-media/`, using their original directory
structure and filenames. This archive is ignored by Git and excluded from R
package builds; it is not included in new clones or the website. Its local
`manifest.json` records file sizes and checksums. Keep a separate backup of these
originals, and add only website-sized images to Git. Moving originals out of the
tracked files does not remove their existing Git history.
New web images should use descriptive filenames with hyphens instead of spaces.

Typography, colors, and spacing are shared across the site in `styles.css`.
The shared styles cover page titles, section headings, cards, publication lists,
and profiles, including dark mode and smaller screens.

## How to republish this website

1. Author a PR on this repo
2. Merge changes to main (once all CI checks pass and one of the maintainers approves the PR)
3. ssh into the lab server
4. run ./updateHomepage 
