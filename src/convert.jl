"""
    countrycode(x, origin => destination; kwargs...)

Convert `x` from the `origin` coding scheme to the `destination` coding
scheme. Both are `Symbol`s naming columns in the built-in codelist; `origin`
must be a valid origin (see `list_schemes(:origin)`). Codes are matched
ignoring case and surrounding whitespace (`"usa"` is `"USA"`); a string given
for a numeric scheme throws an `ArgumentError`.

# Arguments

  - `x`: scalar (`AbstractString`, `Number`, `Missing`) or `AbstractVector`
    of values in the `origin` scheme.
  - `origin => destination`: a `Pair{Symbol, Symbol}` or
    `Pair{Symbol, <:AbstractVector{Symbol}}`. When the destination is a
    vector, destinations are tried left to right to fill `missing`.

# Keyword arguments

  - `nomatch = missing`: value to use when no match is found. Pass `:input`
    to fall back to the original input.
  - `warn = true`: emit `@warn` listing unmatched or ambiguous inputs
    (inputs covered by `custom_match` are not listed).
  - `custom_match = nothing`: `Dict` of overrides that win over the
    dictionary.
  - `custom_dict = nothing`: a `Codelist` replacing the built-in dictionary.
  - `origin_regex = nothing`: force regex matching (`true`) or exact
    matching (`false`). Default auto-detects: regex when the origin column
    ends in `_regex` or has a sibling `_regex` column.

Scalar input returns a scalar; vector input returns a vector whose eltype
is `Union{T, Missing}` where `T` is the destination column's element type
(or whatever `nomatch` widens it to; with a vector of destinations, the union
of their element types).

# Examples

```julia
countrycode("USA", :iso3c => :cown)                        # 2
countrycode(["USA", "DZA"], :iso3c => :cown)               # [2, 615]
countrycode("Wakanda", :iso3c => :cown; nomatch = :input)  # "Wakanda"
```
"""
function countrycode end

countrycode(::Missing, ::Pair; kwargs...) = missing

function _resolve_dict(custom_dict)
    return custom_dict === nothing ? codelist() : custom_dict
end

_is_builtin(dict::Codelist) = dict === _CODELIST

function _check_scheme(dict::Codelist, origin::Symbol, destination::Symbol)
    haskey(dict.columns, origin) ||
        throw(ArgumentError("Unknown origin :$origin. Use list_schemes(:origin) to see valid options."))
    origin in dict.valid_origins ||
        throw(ArgumentError("Scheme :$origin cannot be used as an origin: its values do not identify a single country. Use list_schemes(:origin) to see valid options."))
    haskey(dict.columns, destination) ||
        throw(ArgumentError("Unknown destination :$destination. Use list_schemes(:destination) to see valid options."))
    return nothing
end

# ----- Conversions -----------------------------------------------------------

# As in R, the built-in dictionary matches codes ignoring case ("usa" is "USA"),
# but not names or the flag emoji. Surrounding whitespace is dropped as well.
_folds_case(origin::Symbol) = !occursin(r"country|unicode_symbol", String(origin))

"""
    _conversion(dict, origin, destination) -> _Conversion

Everything needed to convert `origin` values to `destination` values: whether
the origin is matched by name patterns, and the `origin value => destination
value` map for exact matching. The pair of schemes is validated and the result
built on first use, then kept in `dict.lookups`, so later calls cost one lookup.

In the map, keys with missing origin values are skipped. When a key appears
multiple times in the origin column, the first non-missing destination value
wins — matching the R package's `duplicated()`-based dedup.
"""
function _conversion(dict::Codelist, origin::Symbol, destination::Symbol)
    key = (origin, destination)
    cached = @lock _CACHE_LOCK get(dict.lookups, key, nothing)
    cached === nothing || return cached

    _check_scheme(dict, origin, destination)
    from = dict[origin]
    to = dict[destination]
    @assert length(from) == length(to)

    regex_column = endswith(String(origin), "_regex") ? origin :
                   Symbol(String(origin), "_regex")
    haskey(dict.columns, regex_column) || (regex_column = nothing)
    T = nonmissingtype(eltype(from))
    numeric = T !== Union{} && T <: Number
    fold = _is_builtin(dict) && _folds_case(origin)

    table = Dict{Any, Any}()
    for i in eachindex(from)
        k = from[i]
        ismissing(k) && continue
        fold && k isa AbstractString && (k = uppercase(strip(k)))
        if !haskey(table, k) || ismissing(table[k])
            table[k] = to[i]
        end
    end
    conversion = _Conversion(regex_column, numeric, fold, table)
    return @lock _CACHE_LOCK get!(dict.lookups, key, conversion)
end

# Pattern matching is the default for an origin that has patterns; `origin_regex`
# overrides it either way.
_use_regex(conv::_Conversion, origin_regex) =
    origin_regex === true || (origin_regex !== false && conv.regex_column !== nothing)

"""
    _exact_value(conv, x, origin)

The destination value for one input under exact matching, or `missing`. Also as
in R, text given for a numeric scheme is an error, not a silent miss ("840"
never equals 840). A custom dictionary is otherwise matched literally.
"""
function _exact_value(conv::_Conversion, x, origin::Symbol)
    x isa AbstractString || return get(conv.table, x, missing)
    conv.numeric && throw(ArgumentError(
        "To convert a :$origin code, the input must be numeric; got the string \"$x\"."))
    # An input already in canonical form is found as it is; only a miss pays for
    # trimming and upper-casing.
    value = get(conv.table, x isa String ? x : String(x), missing)
    (ismissing(value) && conv.fold) || return value
    return get(conv.table, uppercase(strip(x)), missing)
end

# ----- nomatch, custom_match, warnings ---------------------------------------

function _apply_nomatch(value, input, nomatch)
    if !ismissing(value)
        return value
    elseif nomatch === missing
        return missing
    elseif nomatch === :input
        return input
    else
        return nomatch
    end
end

function _apply_custom_match(value, input, custom_match)
    custom_match === nothing && return value
    haskey(custom_match, input) && return custom_match[input]
    return value
end

# An input the caller overrode is never reported as unmatched; every other
# input still is, whether or not a `custom_match` was passed.
_has_custom_match(input, ::Nothing) = false
_has_custom_match(input, custom_match) = haskey(custom_match, input)

function _maybe_warn_unmatched(warn::Bool, unmatched, origin::Symbol, destination::Symbol)
    (warn && !isempty(unmatched)) || return nothing
    sample = first(unmatched, min(10, length(unmatched)))
    extra = length(unmatched) > length(sample) ?
            " (… and $(length(unmatched) - length(sample)) more)" : ""
    @warn "countrycode: $(length(unmatched)) value(s) did not match" origin destination examples=sample extra=extra
    return nothing
end

# ----- Scalar methods --------------------------------------------------------

function countrycode(x::Union{AbstractString, Number}, p::Pair{Symbol, Symbol};
                     nomatch = missing,
                     warn::Bool = true,
                     custom_match = nothing,
                     custom_dict = nothing,
                     origin_regex = nothing)
    origin, destination = p
    dict = _resolve_dict(custom_dict)
    conv = _conversion(dict, origin, destination)

    if _use_regex(conv, origin_regex)
        result = _regex_scalar(x, conv, destination, dict; warn)
    else
        result = _exact_value(conv, x, origin)
    end

    result = _apply_custom_match(result, x, custom_match)
    if ismissing(result) && warn && !_has_custom_match(x, custom_match)
        _maybe_warn_unmatched(warn, [x], origin, destination)
    end
    return _apply_nomatch(result, x, nomatch)
end

# Multi-destination scalar form.
function countrycode(x::Union{AbstractString, Number}, p::Pair{Symbol, <:AbstractVector{Symbol}};
                     nomatch = missing, kwargs...)
    origin = first(p)
    for dest in last(p)
        got = countrycode(x, origin => dest; nomatch = missing, kwargs...)
        ismissing(got) || return got
    end
    return _apply_nomatch(missing, x, nomatch)
end

# ----- Vector methods --------------------------------------------------------
#
# A column has far fewer distinct values than rows, so the work is done once per
# distinct value: `_unique_index` finds them with one hash lookup per row, the
# conversion runs on them, and `_scatter` copies the results to the rows by
# integer index. Only those two passes touch every row, and both run on
# concretely typed vectors.

"""
    _unique_index(x) -> (uniques, index)

The distinct non-missing values of `x` in order of first appearance, and for
each element of `x` its position in `uniques` (0 for `missing`).
"""
function _unique_index(x::AbstractVector)
    K = nonmissingtype(eltype(x))
    K === Union{} && (K = Any)          # nothing but `missing`
    return _unique_index!(K[], Dict{K, Int}(), x)
end

function _unique_index!(uniques::Vector{K}, seen::Dict{K, Int}, x) where {K}
    index = Vector{Int}(undef, length(x))
    for (i, v) in enumerate(x)
        if v === missing
            index[i] = 0
        else
            j = get(seen, v, 0)
            if j == 0
                push!(uniques, v)
                j = seen[v] = length(uniques)
            end
            index[i] = j
        end
    end
    return uniques, index
end

# The dictionary's value for each distinct input, before `custom_match` and `nomatch`.
function _lookup_uniques(uniques, origin::Symbol, destination::Symbol, dict::Codelist;
                         warn::Bool, origin_regex)
    conv = _conversion(dict, origin, destination)
    if _use_regex(conv, origin_regex)
        return _regex_vector_lookup(uniques, conv, destination, dict; warn)
    end
    return Any[_exact_value(conv, u, origin) for u in uniques]
end

# One destination: the dictionary's value for each distinct input, overridden by
# `custom_match`. Inputs left without a value are reported.
function _convert_uniques(uniques, origin::Symbol, destination::Symbol, dict::Codelist;
                          warn::Bool, custom_match, origin_regex)
    results = _lookup_uniques(uniques, origin, destination, dict; warn, origin_regex)
    unmatched = Any[]
    for (i, u) in pairs(uniques)
        results[i] = _apply_custom_match(results[i], u, custom_match)
        if ismissing(results[i]) && !_has_custom_match(u, custom_match)
            push!(unmatched, u)
        end
    end
    _maybe_warn_unmatched(warn, unmatched, origin, destination)
    return results
end

# Apply `nomatch` to the per-value results and scatter them to the rows. `T` is the
# element type of the returned vector.
function _scatter_results(results, uniques, index::Vector{Int}, nomatch, ::Type{T}) where {T}
    final = Vector{T}(undef, length(results))
    for i in eachindex(results)
        final[i] = _apply_nomatch(results[i], uniques[i], nomatch)
    end
    return _scatter(final, index, _apply_nomatch(missing, missing, nomatch))
end

function _scatter(final::Vector{T}, index::Vector{Int}, for_missing) where {T}
    blank = convert(T, for_missing)
    out = Vector{T}(undef, length(index))
    @inbounds for i in eachindex(index)
        j = index[i]
        out[i] = j == 0 ? blank : final[j]
    end
    return out
end

function countrycode(x::AbstractVector, p::Pair{Symbol, Symbol};
                     nomatch = missing,
                     warn::Bool = true,
                     custom_match = nothing,
                     custom_dict = nothing,
                     origin_regex = nothing)
    origin, destination = p
    dict = _resolve_dict(custom_dict)
    _conversion(dict, origin, destination)      # validates the pair before any work

    uniques, index = _unique_index(x)
    results = _convert_uniques(uniques, origin, destination, dict;
                               warn, custom_match, origin_regex)
    T = _destination_eltype(dict, destination, nomatch)
    return _scatter_results(results, uniques, index, nomatch, T)
end

# Vector form, multi-destination fallback: later destinations fill the values the
# earlier ones left missing, still once per distinct input.
function countrycode(x::AbstractVector, p::Pair{Symbol, <:AbstractVector{Symbol}};
                     nomatch = missing,
                     warn::Bool = true,
                     custom_match = nothing,
                     custom_dict = nothing,
                     origin_regex = nothing)
    origin = first(p)
    destinations = last(p)
    isempty(destinations) && throw(ArgumentError("destination vector is empty"))
    dict = _resolve_dict(custom_dict)
    _conversion(dict, origin, destinations[1])  # validates the pair before any work

    uniques, index = _unique_index(x)
    results = _convert_uniques(uniques, origin, destinations[1], dict;
                               warn, custom_match, origin_regex)
    T = _destination_eltype(dict, destinations[1], nomatch)
    for dest in destinations[2:end]
        any(ismissing, results) || break
        fallback = _convert_uniques(uniques, origin, dest, dict;
                                    warn, custom_match, origin_regex)
        for i in eachindex(results)
            ismissing(results[i]) && (results[i] = fallback[i])
        end
        # Destinations can differ in type (`:cown` is numeric, `:iso3c` text).
        T = Union{T, _destination_eltype(dict, dest, nomatch)}
    end
    return _scatter_results(results, uniques, index, nomatch, T)
end

# Distinct non-missing values as a `Vector{Any}` (used by `guess_field`).
function _collect_uniques(x::AbstractVector)
    seen = Set{Any}()
    out = Vector{Any}()
    for v in x
        ismissing(v) && continue
        if !(v in seen)
            push!(seen, v)
            push!(out, v)
        end
    end
    return out
end

function _destination_eltype(dict::Codelist, destination::Symbol, nomatch)
    base = eltype(dict[destination])
    T = base
    if T isa Union
        T = nonmissingtype(T)
    end
    if nomatch === missing
        return Union{T, Missing}
    elseif nomatch === :input
        return Any
    else
        return Union{T, typeof(nomatch), Missing}
    end
end
