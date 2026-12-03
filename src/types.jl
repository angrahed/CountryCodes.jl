# What is known about converting from one scheme to another. It is worked out once
# per pair of schemes, on first use, and kept inside the dictionary.
struct _Conversion
    # The column of name patterns for the origin, if it has one. The origin is then
    # matched by pattern unless the caller says otherwise.
    regex_column::Union{Symbol, Nothing}
    # The origin column is numeric, so a text input is an error.
    numeric::Bool
    # Text keys of `table` are upper-cased and trimmed; inputs get the same treatment.
    fold::Bool
    # origin value => destination value, for exact matching.
    table::Dict{Any, Any}
end

"""
    Codelist

Column-oriented dictionary of country codes. Columns are addressed by `Symbol`.

```julia
cl[:iso3c]           # Vector
propertynames(cl)    # all column symbols
cl.iso3c             # same as cl[:iso3c]
```

Fields are intentionally exposed read-only after construction; downstream
lookup caches assume the dictionary never mutates.

`Codelist(columns, valid_origins, regex_columns)` builds one by hand. The two
remaining fields hold lookups derived from the columns. They are filled on
demand and kept inside the dictionary they describe, so they are freed with it
and can never be mistaken for another dictionary's.
"""
struct Codelist
    columns::Dict{Symbol, Vector}
    valid_origins::Set{Symbol}
    regex_columns::Set{Symbol}
    # (origin, destination) => how to convert between them. Guarded by `_CACHE_LOCK`.
    lookups::Dict{Tuple{Symbol, Symbol}, _Conversion}
    # regex column => input text => indices of the rows whose pattern matches it.
    # Guarded by `_CACHE_LOCK`.
    name_matches::Dict{Symbol, Dict{String, Vector{Int}}}
end

function Codelist(columns, valid_origins, regex_columns)
    return Codelist(columns, valid_origins, regex_columns,
                    Dict{Tuple{Symbol, Symbol}, _Conversion}(),
                    Dict{Symbol, Dict{String, Vector{Int}}}())
end

Base.getindex(c::Codelist, s::Symbol) = c.columns[s]
Base.haskey(c::Codelist, s::Symbol) = haskey(c.columns, s)
Base.propertynames(c::Codelist) = Tuple(sort!(collect(keys(c.columns))))

function Base.getproperty(c::Codelist, s::Symbol)
    return s in fieldnames(Codelist) ? getfield(c, s) : c.columns[s]
end

Base.length(c::Codelist) = length(first(values(c.columns)))

function Base.show(io::IO, c::Codelist)
    return print(io, "Codelist($(length(c.columns)) schemes, $(length(c)) rows)")
end
