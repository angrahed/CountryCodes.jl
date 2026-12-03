"""
    codelist() -> Codelist

Return the shipped cross-sectional codelist.
"""
codelist() = _CODELIST

"""
    codelist_panel() -> NamedTuple

Return the shipped country-year panel as a `NamedTuple` of columns. Intended
for users who want to left-join on `(cown, year)` or similar keys manually.
Do not use `countrycode()` for panel data.

The panel is read from disk on the first call and kept for the session.
"""
codelist_panel() = _panel()

"""
    list_schemes() -> Vector{Symbol}

Every coding scheme available in the built-in codelist.

    list_schemes(:origin) -> Vector{Symbol}

Only the schemes that can be used as an origin (columns that are either a
regex column, have a sibling regex column, or have all-unique non-missing
values).

    list_schemes(:destination) -> Vector{Symbol}

Every scheme is valid as a destination, so this is equivalent to
`list_schemes()`.
"""
list_schemes() = sort!(collect(keys(codelist().columns)))

function list_schemes(kind::Symbol)
    cl = codelist()
    if kind === :origin
        return sort!(collect(cl.valid_origins))
    elseif kind === :destination
        return sort!(collect(keys(cl.columns)))
    else
        throw(ArgumentError("list_schemes: unknown kind :$kind. Use :origin or :destination."))
    end
end

"""
    is_valid_origin(s::Symbol) -> Bool

Whether `s` can be used on the left of the `origin => destination` pair.
"""
is_valid_origin(s::Symbol) = s in codelist().valid_origins

"""
    is_valid_destination(s::Symbol) -> Bool

Whether `s` can be used on the right of the `origin => destination` pair.
Every column is a valid destination.
"""
is_valid_destination(s::Symbol) = haskey(codelist().columns, s)
