# Getting started

## Installation

`CountryCodes.jl` targets Julia 1.10 or later.

```julia
using Pkg
Pkg.add("CountryCodes")          # once registered
# or directly from GitHub during the pre-release:
# Pkg.add(url = "https://github.com/angrahed/CountryCodes.jl")
```

## The core call

```@example tour
using CountryCodes

countrycode("USA", :iso3c => :cown)
```

The arguments are:

  - The value(s) to convert (scalar or `AbstractVector`).
  - A `Pair{Symbol, Symbol}` of `origin => destination`.

```@example tour
countrycode(["USA", "DZA", "FRA"], :iso3c => :cown)
```

Vectorized calls process unique values once and scatter back, so passing
a 100k-element vector is much faster than broadcasting.

## Country names → codes

The shipped data ships an English-name regex column for every country
(case-insensitive PCRE2). Origin columns ending in `_regex`, or with a
sibling `_regex` column, are auto-routed to the regex matcher.

```@example tour
countrycode("United States",      :country_name_en => :iso3c)
```

```@example tour
countrycode("Congo-Kinshasa",     :country_name_en => :iso3c)
```

```@example tour
countrycode(["U.S.A.", "Korea, Rep.", "Korea, Dem. Rep."],
            :country_name_en => :iso3c)
```

If a name matches multiple regexes (e.g. `"Virgin Islands"` without a
qualifier), `countrycode` emits an `@warn` and returns `missing` for
that input. Suppress the warning with `warn = false`.

## Misspellings and other languages

For free-text names — alternate spellings, foreign-language names, or
country aliases — use [`standardize_name`](@ref). It does a CLDR-backed
exact-match pass first, then falls back to the regex matcher.

```@example tour
standardize_name("Deutschland")
```

```@example tour
standardize_name(["Sverige", "Afaganisitani", "UK"])
```

```@example tour
standardize_name("Sverige"; destination = :iso3c)
```

## Custom matches and fallbacks

```@example tour
countrycode(["United States", "Algeria"], :country_name_en => :iso3c;
            custom_match = Dict("Algeria" => "ALG"))
```

```@example tour
countrycode("Wakanda", :country_name_en => :iso3c;
            nomatch = :input, warn = false)
```

```@example tour
countrycode("USA", :iso3c => [:cown, :iso3c])  # multi-destination fallback
```

## Inspecting available schemes

```@example tour
length(list_schemes())
```

```@example tour
is_valid_origin(:iso3c), is_valid_origin(:continent)
```

See the [Schemes](schemes.md) page for a curated list.

## Where to go next

  - [Tables.jl integration](tables.md) for `DataFrame`, `DuckDB`,
    `Arrow.Table`, `CSV.File`, and friends.
  - [Panel data](panel.md) for country-year work.
  - [API reference](api.md) for every exported function.
