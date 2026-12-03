# Tables.jl integration

`CountryCodes.jl` accepts any input that implements the
[Tables.jl](https://github.com/JuliaData/Tables.jl) interface. That
includes:

  - `DataFrames.DataFrame`
  - `DuckDB.DBInterface.execute(...) |> DataFrame` (or directly: any
    `DuckDB.QueryResult`)
  - `Arrow.Table`
  - `CSV.File`
  - `NamedTuple` of `Vector`s
  - `TypedTables.Table`, `StructArrays.StructArray`, …

## Why this matters

Vectorized `countrycode` already deduplicates inputs before lookup, but
on a table you also want to *carry the rest of the columns through*.
[`add_country_codes`](@ref) wraps the same fast path and returns a column
table you can construct your input type from:

```julia
using DataFrames, CountryCodes

df = DataFrame(iso3c = ["USA", "DZA", "FRA"], gdp = [21.4, 0.17, 2.6])

DataFrame(add_country_codes(df, :iso3c => :cown))
# 3×3 DataFrame  iso3c=[USA,DZA,FRA]  gdp=[21.4,0.17,2.6]  cown=[2,615,220]
```

## Mutating helper

For `DataFrame` (or anything supporting `tbl[!, name] = vec`),
[`add_country_codes!`](@ref) inserts in place:

```julia
df = DataFrame(iso3c = ["USA", "DZA", "FRA"])
add_country_codes!(df, :iso3c => :cown)
df
```

## Multiple destinations in one call

```julia
add_country_codes(df, :iso3c => [:cown, :country_name_en])
```

Each destination becomes its own column. Use the `Pair` form for an
explicit output column name:

```julia
add_country_codes(df, :iso3c => [(:cow_code => :cown),
                                  (:name     => :country_name_en)])
```

A vector destination keeps `countrycode`'s left-to-right fallback
semantics:

```julia
# Try :cown first, fill missings with the iso3c code as a string.
add_country_codes(df, :iso3c => (:code => [:cown, :iso3c]))
```

## Origin column name vs. scheme name

By default, the column name is also used as the origin scheme. Override
when they differ:

```julia
df = DataFrame(country = ["USA", "DZA"])
add_country_codes(df, :country => :cown; origin_scheme = :iso3c)
```

## Performance

Internally, `add_country_codes` does **one** lookup per *unique* value in
the source column, then scatters back via a `Dict`. For a 10,000-row
ISO3 → CoW conversion, the cost is well under 1 ms after warmup.

The same path drives:

  - DataFrame transformations.
  - DuckDB query results — call `add_country_codes` directly on a
    `DataFrame` materialized from `DBInterface.execute`, or wrap a
    `DuckDB.QueryResult` if it implements `Tables.istable` (modern
    versions do).
  - Arrow data: `Arrow.Table` is a Tables.jl source. The mutating
    `add_country_codes!` does *not* work on `Arrow.Table` (Arrow
    columns are immutable), but the out-of-place form does.

## DuckDB example

```julia
using DuckDB, DataFrames, CountryCodes

con = DBInterface.connect(DuckDB.DB)
DBInterface.execute(con,
    "CREATE TABLE t AS SELECT * FROM (VALUES ('USA'), ('FRA'), ('DZA')) v(iso3c)")
df = DBInterface.execute(con, "SELECT * FROM t") |> DataFrame
DataFrame(add_country_codes(df, :iso3c => :cown))
```
