<p align="center">
  <img src="docs/src/assets/logo.svg" width="160" alt="CountryCodes.jl logo: country names of different lengths linked to three-letter codes, with two spellings of one country meeting at one code">
</p>

# CountryCodes.jl

<!-- TODO: replace angrahed with the GitHub owner once the repo is published -->
<!--
[![CI](https://github.com/angrahed/CountryCodes.jl/actions/workflows/CI.yml/badge.svg)](https://github.com/angrahed/CountryCodes.jl/actions/workflows/CI.yml)
[![Docs](https://img.shields.io/badge/docs-dev-blue.svg)](https://angrahed.github.io/CountryCodes.jl/dev)
[![codecov](https://codecov.io/gh/angrahed/CountryCodes.jl/branch/main/graph/badge.svg)](https://codecov.io/gh/angrahed/CountryCodes.jl)
-->

A Julia port of the R [`countrycode`](https://github.com/vincentarelbundock/countrycode)
package. Convert between country coding schemes (ISO, CoW, Polity, IMF, WB,
V-Dem, Eurostat, …) and standardize multilingual country names.

> **Status**: pre-release. API may change.

## Quick start

```julia
using Pkg
Pkg.add(url="https://github.com/angrahed/CountryCodes.jl")  # TODO: update once registered

using CountryCodes

countrycode("USA", :iso3c => :cown)                    # -> 2
countrycode(["USA", "DZA"], :iso3c => :cown)           # -> [2, 615]
countrycode("Albania", :country_name_en => :iso3c)     # -> "ALB"
countrycode("Congo-Kinshasa", :country_name_en => :iso3c)  # -> "COD"
standardize_name("Deutschland")                        # -> "Germany"
guess_field(["USA", "CAN", "MEX"])                     # -> :iso3c
```

## Tables.jl integration

Works with any `Tables.jl`-compatible input — `DataFrame`, `DuckDB.DBInterface`
results, `CSV.File`, `Arrow.Table`, named tuples of vectors, … Lookup runs
once per unique source value, not once per row.

```julia
using DataFrames, CountryCodes

df = DataFrame(iso3c = ["USA", "DZA", "FRA"])

# Out-of-place: returns a column-table that round-trips to your input type.
DataFrame(add_country_codes(df, :iso3c => :cown))
# 3×2 DataFrame  iso3c=[USA,DZA,FRA]  cown=[2,615,220]

# In-place on a DataFrame:
add_country_codes!(df, :iso3c => [(:cow_code => :cown),
                                   (:name     => :country_name_en)])
```

10,000-row ISO3 → CoW conversion completes in well under 1ms after warmup.

## Why GPL-3?

The upstream R `countrycode` package is GPL-3 licensed and we redistribute its
data verbatim, so this port is also GPL-3. If you need a permissive-licensed
package that only covers ISO codes, see [Countries.jl](https://github.com/JuliaInterop/Countries.jl).

## Comparison

| Package         | Schemes        | License | Name regex matching | Panel data |
|-----------------|----------------|---------|---------------------|------------|
| CountryCodes.jl | 40+ (ISO, CoW, Polity, IMF, …) | GPL-3.0 | Yes | Yes |
| Countries.jl    | ISO only       | MIT     | No                  | No         |

## Documentation

See [`docs/src/`](docs/src/) for now. Hosted docs land in Phase 11.

## License

GPL-3.0-or-later. See [`LICENSE`](LICENSE).
