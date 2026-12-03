# CountryCodes.jl

A Julia port of the R [`countrycode`](https://github.com/vincentarelbundock/countrycode)
package. Convert between country coding schemes (ISO, CoW, Polity, IMF,
World Bank, V-Dem, Eurostat, …) and standardize multilingual country
names.

This documentation covers installation, the core API, and integration
with the Julia data ecosystem (Tables.jl, DataFrames.jl, DuckDB, Arrow,
CSV).

## At a glance

```julia
using CountryCodes

countrycode("USA", :iso3c => :cown)                            # 2
countrycode(["USA", "DZA"], :iso3c => :cown)                   # [2, 615]
countrycode("Albania", :country_name_en => :iso3c)             # "ALB"
countrycode("Congo-Kinshasa", :country_name_en => :iso3c)      # "COD"

standardize_name("Deutschland")                                # "Germany"
standardize_name("Sverige"; destination = :iso3c)              # "SWE"

guess_field(["USA", "CAN", "MEX"])                             # :iso3c
```

```julia
using DataFrames

df = DataFrame(iso3c = ["USA", "DZA", "FRA"])
DataFrame(add_country_codes(df, :iso3c => :cown))
# iso3c=[USA,DZA,FRA]  cown=[2,615,220]
```

## Where to next

  - [Getting started](getting_started.md): installation and the API tour.
  - [API reference](api.md): every exported function with signatures.
  - [Schemes](schemes.md): list of coding schemes shipped with the package.
  - [Tables.jl integration](tables.md): hooking into DataFrames, DuckDB,
    Arrow, CSV, etc., with a single columnar lookup per unique value.
  - [Panel data](panel.md): the recommended workflow for country-year
    code translations (use `codelist_panel`, not `countrycode`).
  - [Migration from R](migration_from_r.md): if you know the R package.

## Why GPL-3.0?

The upstream R `countrycode` package is licensed GPL-3.0 and we
redistribute its data verbatim, so this Julia port is also GPL-3.0. If
you only need ISO codes and want a permissive license, see
[Countries.jl](https://github.com/JuliaInterop/Countries.jl).

## Citing

If you use this package, please cite the upstream R package:

> Vincent Arel-Bundock, Nils Enevoldsen, CJ Yetman (2018).
> countrycode: An R package to convert country names and country codes.
> *Journal of Open Source Software*, **3**(28), 848.
> [doi:10.21105/joss.00848](https://doi.org/10.21105/joss.00848)
