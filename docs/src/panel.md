# Panel data

`countrycode()` is intentionally cross-sectional. For country-year work
(CoW, Polity, Gleditsch-Ward, V-Dem with year-varying codes), use
`codelist_panel()` and join your data on `(cown, year)` or whichever pair
you need.

```julia
using CountryCodes

panel = codelist_panel()                # NamedTuple of columns
keys(panel)                             # available variables
length(panel.cown) == length(panel.year)
```

## Joining your data manually

```julia
using CountryCodes

panel = codelist_panel()
# Index the panel by (year, country_name) for O(1) lookups.
key = Dict((panel.year[i], panel.country_name_en[i]) => i for i in eachindex(panel.year))

mydata = [("Germany", 1990), ("Germany", 1991), ("USSR", 1989)]
cow = [haskey(key, (yr, name)) ? panel.cown[key[(yr, name)]] : missing
       for (name, yr) in mydata]
```

## With DataFrames

```julia
using CountryCodes, DataFrames

panel_df = DataFrame(codelist_panel())   # extension method
leftjoin(my_df, panel_df,
         on = [:year, :country_name => :country_name_en])
```
