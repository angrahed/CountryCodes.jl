# scripts/sync_upstream.R
# Usage: Rscript sync_upstream.R [output_dir]
#
# Pulls the internal data objects from the installed `countrycode` R package
# and writes them as CSVs. Also copies the custom dictionaries shipped under
# inst/dictionary/custom/. Run manually whenever the upstream dictionary is
# updated. See CLAUDE.md §5.1.

args <- commandArgs(trailingOnly = TRUE)
out_dir <- if (length(args) >= 1) args[1] else "scripts/upstream_csv"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

if (!requireNamespace("countrycode", quietly = TRUE)) {
  install.packages("countrycode", repos = "https://cloud.r-project.org")
}
library(countrycode)

write.csv(codelist,          file.path(out_dir, "codelist.csv"),          row.names = FALSE, fileEncoding = "UTF-8", na = "")
write.csv(codelist_panel,    file.path(out_dir, "codelist_panel.csv"),    row.names = FALSE, fileEncoding = "UTF-8", na = "")
write.csv(countryname_dict,  file.path(out_dir, "countryname_dict.csv"),  row.names = FALSE, fileEncoding = "UTF-8", na = "")

# cldr_examples is internal in some versions; try, but don't fail if absent.
if (exists("cldr_examples")) {
  write.csv(cldr_examples, file.path(out_dir, "cldr_examples.csv"), row.names = FALSE, fileEncoding = "UTF-8", na = "")
}

# Custom dictionaries live in inst/dictionary/custom/ in the installed package.
custom_dir <- system.file("dictionary", "custom", package = "countrycode")
if (nzchar(custom_dir)) {
  files <- list.files(custom_dir, full.names = TRUE)
  if (length(files)) {
    file.copy(files, file.path(out_dir, basename(files)), overwrite = TRUE)
  }
}

cat("Synced to", out_dir, "\n")
cat("countrycode version:", as.character(packageVersion("countrycode")), "\n")
