using Tables

"""
    add_country_codes(table, source_column => destinations; kwargs...)

Add one or more derived country-code columns to any Tables.jl-compatible
input (`DataFrame`, `DuckDB.DBInterface` query result, `CSV.File`,
`Arrow.Table`, named tuple of vectors, etc.). Returns a `Tables.columntable`
— a `NamedTuple` of `Vector`s — which round-trips back to the original
table type via `T(result)` for any `T` accepting a column-table.

Per derived column, supply a destination scheme:

  * `:cown` — single destination, default column name `:cown`.
  * `[:cown, :iso3c]` — multi-destination fallback, default column name `:cown`.
  * `(:cown_code => :cown)` — explicit output column name on the left, scheme on the right.
  * `(:cown_code => [:cown, :p4_ccode])` — explicit name + multi-destination fallback.

The `source_column` is a `Symbol` naming the column in `table` that holds the
origin values; `origin_scheme` defaults to that symbol. Override with the
keyword `origin_scheme = :iso3c` when the column name doesn't match a scheme.

# Performance

The function evaluates each destination once per unique value in the source
column (not once per row). Backed by the same lookup-cache as scalar
`countrycode`. For 10k+ row tables this is typically 10–100× faster than
broadcasting `countrycode.(...)` row-wise.

# Examples

```julia
using DataFrames, CountryCodes
df = DataFrame(iso3c = ["USA", "DZA", "FRA"])

add_country_codes(df, :iso3c => :cown)
# (iso3c = ["USA", "DZA", "FRA"], cown = [2, 615, 220])

add_country_codes(df, :iso3c => [(:cow_code => :cown),
                                  (:name     => :country_name_en)])

# Round-trip back to DataFrame:
DataFrame(add_country_codes(df, :iso3c => :cown))
```

The mutating sibling `add_country_codes!(df, ...)` works on inputs that
support `DataFrames.insertcols!` / column assignment.
"""
function add_country_codes end

"""
    add_country_codes!(table, source_column => destinations; kwargs...)

In-place variant for `DataFrame` and any input supporting
`Base.setindex!(table, col, name)` for column insertion. Returns `table`.
"""
function add_country_codes! end

# ----- Spec parsing ----------------------------------------------------------

struct _DestSpec
    output_name::Symbol
    schemes::Vector{Symbol}   # length 1 = single, >1 = multi-destination fallback
end

# Single scheme, e.g. :cown
_parse_dest(s::Symbol) = _DestSpec(s, [s])

# Multi-destination fallback, e.g. [:cown, :p4_ccode]
_parse_dest(v::AbstractVector{Symbol}) = _DestSpec(first(v), collect(v))

# Named single, e.g. :cow_code => :cown
function _parse_dest(p::Pair{Symbol, Symbol})
    return _DestSpec(first(p), [last(p)])
end

# Named multi, e.g. :cow_code => [:cown, :p4_ccode]
function _parse_dest(p::Pair{Symbol, <:AbstractVector{Symbol}})
    return _DestSpec(first(p), collect(last(p)))
end

_parse_dests(spec::Symbol) = [_parse_dest(spec)]
_parse_dests(spec::Pair) = [_parse_dest(spec)]
_parse_dests(spec::AbstractVector) = [_parse_dest(s) for s in spec]

# ----- Core ------------------------------------------------------------------

function _columntable(table)
    Tables.istable(table) ||
        throw(ArgumentError("add_country_codes: input is not Tables.jl-compatible (got $(typeof(table)))"))
    return Tables.columntable(table)
end

function add_country_codes(table, p::Pair;
                           origin_scheme::Union{Symbol, Nothing} = nothing,
                           kwargs...)
    src = first(p)
    dest_specs = _parse_dests(last(p))
    cols = _columntable(table)
    haskey(cols, src) ||
        throw(ArgumentError("add_country_codes: source column :$src not found in table. Available: $(propertynames(cols))"))
    origin = origin_scheme === nothing ? src : origin_scheme

    source_vec = cols[src]
    out_pairs = Pair{Symbol, AbstractVector}[]
    for spec in dest_specs
        dest = length(spec.schemes) == 1 ? spec.schemes[1] : spec.schemes
        new_col = countrycode(source_vec, origin => dest; kwargs...)
        push!(out_pairs, spec.output_name => new_col)
    end

    base = NamedTuple(cols)
    additions = NamedTuple{Tuple(first.(out_pairs))}(Tuple(last.(out_pairs)))
    return merge(base, additions)
end

function add_country_codes!(table, p::Pair;
                            origin_scheme::Union{Symbol, Nothing} = nothing,
                            kwargs...)
    src = first(p)
    dest_specs = _parse_dests(last(p))
    src_vec = Tables.getcolumn(table, src)
    origin = origin_scheme === nothing ? src : origin_scheme

    for spec in dest_specs
        dest = length(spec.schemes) == 1 ? spec.schemes[1] : spec.schemes
        new_col = countrycode(src_vec, origin => dest; kwargs...)
        try
            table[!, spec.output_name] = new_col       # DataFrame fast path
        catch
            try
                setproperty!(table, spec.output_name, new_col)
            catch
                table[spec.output_name] = new_col       # Dict-like
            end
        end
    end
    return table
end
