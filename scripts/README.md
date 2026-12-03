# scripts/

Build and maintenance scripts. None of this runs inside the shipped package.

## Order of operations

1. `Rscript scripts/sync_upstream.R` — installs the R `countrycode` package
   if needed and dumps its internal data objects into `scripts/upstream_csv/`.
2. `julia --project=scripts scripts/build_data.jl` — parses those CSVs and
   writes plain-text `.tsv` tables into `src/data/` (one line per column;
   the format is described at the top of the script). The tables do not
   depend on the Julia version that built them. Every regex pattern is
   compiled once here, so a pattern PCRE2 rejects stops the build.
3. `julia --project=scripts scripts/validate_regexes.jl` — walks every
   shipped `.tsv` and flushes PCRE2 compilation of every `Regex` value.
   Must pass before any commit that touches `src/data/`.
4. Update `src/data/PROVENANCE.md` with the upstream commit hash, R package
   version, and sync date.
