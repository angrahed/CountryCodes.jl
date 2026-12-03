# Migrating from R `countrycode`

If you've used Vincent Arel-Bundock's R package, the data and matching
behavior here are the same. Only the API surface is rephrased to be
idiomatic Julia.

## Cheat sheet

| R                                                                   | Julia                                                                                  |
|---------------------------------------------------------------------|----------------------------------------------------------------------------------------|
| `countrycode("USA", "iso3c", "cown")`                               | `countrycode("USA", :iso3c => :cown)`                                                  |
| `countrycode(x, "country.name", "iso3c")`                           | `countrycode(x, :country_name_en => :iso3c)`                                           |
| `countrycode(x, "iso3c", "cown", custom_match = c("USA" = 999))`    | `countrycode(x, :iso3c => :cown; custom_match = Dict("USA" => 999))`                   |
| `countrycode(x, "iso3c", "cown", nomatch = NA)`                     | `countrycode(x, :iso3c => :cown)` (default `nomatch = missing`)                        |
| `countrycode(x, "iso3c", "cown", nomatch = NULL)`                   | `countrycode(x, :iso3c => :cown; nomatch = :input)`                                    |
| `countryname(x)`                                                    | `standardize_name(x)`                                                                  |
| `countryname(x, destination = "iso3c")`                             | `standardize_name(x; destination = :iso3c)`                                            |
| `guess_field(x)`                                                    | `guess_field(x)`                                                                       |
| `codelist`                                                          | `codelist()`                                                                           |
| `codelist_panel`                                                    | `codelist_panel()` (returns a `NamedTuple`; `DataFrame(codelist_panel())` for a table) |

## Naming conventions

R's column names like `country.name.en` become the Julia symbol
`:country_name_en` (dots → underscores). Coding-scheme arguments take
`Symbol`s (e.g., `:iso3c`) rather than strings.

## Sentinels

  - R's `NA` becomes Julia's `missing`.
  - The R idiom `nomatch = NULL` (return original) maps to
    `nomatch = :input`.

## Behavioural notes

  - Regexes are PCRE2 (compatible with R's `perl = TRUE`) and shipped
    pre-compiled with `ignore.case = TRUE`. You should not see any
    differences on canonical name inputs.
  - On vector inputs, both packages process unique values only and
    scatter back.
  - Ambiguous regex matches return `missing` plus an `@warn` — same
    semantics as R.

## What's not yet ported

  - String-distance fuzzy matching beyond `standardize_name` and
    `guess_field`.
  - The custom dictionaries shipped under R's
    `inst/dictionary/custom/` (e.g. `us_states`). At the upstream
    version we sync against (1.7.0), that directory is not present in
    the installed package.
