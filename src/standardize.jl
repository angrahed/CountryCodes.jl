using Unicode

# The multilingual name dictionary (alternative name => English name) is read
# from disk and indexed on first use, not when the package loads.
const _CLDR_LOOKUP = Ref{Union{Nothing, Dict{String, String}}}(nothing)
const _CLDR_LOCK = ReentrantLock()

_casefold(s::AbstractString) = Unicode.normalize(strip(s); casefold = true)

function _build_cldr_lookup()
    nd = _read_named_table(joinpath(_DATA_DIR, "countryname_dict.tsv"))
    alt = nd.country_name_alt
    en = nd.country_name_en
    out = Dict{String, String}()
    sizehint!(out, length(alt))
    @inbounds for i in eachindex(alt)
        a = alt[i]
        ismissing(a) && continue
        out[_casefold(a)] = en[i]
    end
    return out
end

function _cldr_lookup()
    lookup = _CLDR_LOOKUP[]
    lookup === nothing || return lookup
    return @lock _CLDR_LOCK begin
        if _CLDR_LOOKUP[] === nothing
            _CLDR_LOOKUP[] = _build_cldr_lookup()
        end
        _CLDR_LOOKUP[]
    end
end

"""
    standardize_name(x; destination = :country_name_en, nomatch = missing,
                     warn = true, custom_match = nothing)

Convert possibly-misspelled or non-English country names to a standard form
(by default English short names). Two-pass:

  1. Case-insensitive exact match against the multilingual CLDR
     `countryname_dict`.
  2. For inputs unmatched in pass 1, regex match against
     `:country_name_en_regex`.

When `destination` differs from `:country_name_en`, the standardized
English name is then converted onward via `countrycode`.

# Examples

```julia
standardize_name("Deutschland")                            # "Germany"
standardize_name("Sverige"; destination = :iso3c)          # "SWE"
standardize_name(["Afaganisitani", "Barbadas", "UK"])
# ["Afghanistan", "Barbados", "United Kingdom"]
```
"""
function standardize_name end

standardize_name(::Missing; kwargs...) = missing

function standardize_name(x::AbstractString;
                          destination::Symbol = :country_name_en,
                          nomatch = missing,
                          warn::Bool = true,
                          custom_match = nothing)
    out = _standardize_one(x; warn)
    if !ismissing(out) && destination !== :country_name_en
        out = countrycode(out, :country_name_en => destination;
                          warn = false, custom_match = nothing)
    end
    # As in the vector method: `custom_match` holds values in the destination
    # scheme, so it is applied last, and an unmatched input is reported once.
    out = _apply_custom_match(out, x, custom_match)
    if ismissing(out) && !_has_custom_match(x, custom_match)
        _maybe_warn_unmatched(warn, [x], :country_name_en, destination)
    end
    return _apply_nomatch(out, x, nomatch)
end

function standardize_name(x::AbstractVector;
                          destination::Symbol = :country_name_en,
                          nomatch = missing,
                          warn::Bool = true,
                          custom_match = nothing)
    dict = codelist()
    _conversion(dict, :country_name_en, destination)    # validates `destination`

    # Once per distinct input: English name, then the onward conversion.
    uniques, index = _unique_index(x)
    results = Vector{Any}(undef, length(uniques))
    copyto!(results, _standardize_uniques(uniques; warn))
    if destination !== :country_name_en
        named = findall(!ismissing, results)
        results[named] = _lookup_uniques(results[named], :country_name_en, destination,
                                         dict; warn = false, origin_regex = nothing)
    end

    unmatched = Any[]
    for (i, u) in pairs(uniques)
        results[i] = _apply_custom_match(results[i], u, custom_match)
        if ismissing(results[i]) && !_has_custom_match(u, custom_match)
            push!(unmatched, u)
        end
    end
    _maybe_warn_unmatched(warn, unmatched, :country_name_en, destination)

    T = destination === :country_name_en ? String :
        nonmissingtype(eltype(dict[destination]))
    out_T = nomatch === :input ? Any :
            nomatch === missing ? Union{T, Missing} :
            Union{T, typeof(nomatch), Missing}
    return _scatter_results(results, uniques, index, nomatch, out_T)
end

# English name for each distinct input: the CLDR dictionary first, the English
# name patterns for whatever it does not know.
function _standardize_uniques(uniques; warn::Bool = true)
    cldr = _cldr_lookup()
    names = Vector{Union{Missing, String}}(missing, length(uniques))
    rest = Int[]
    for (i, u) in pairs(uniques)
        v = get(cldr, _casefold(string(u)), missing)
        ismissing(v) ? push!(rest, i) : (names[i] = v)
    end
    if !isempty(rest)
        dict = codelist()
        names[rest] = _regex_vector_lookup([string(uniques[i]) for i in rest],
                                           _conversion(dict, :country_name_en, :country_name_en),
                                           :country_name_en, dict; warn)
    end
    return names
end

function _standardize_one(x::AbstractString; warn::Bool = true)
    cldr = _cldr_lookup()
    key = _casefold(x)
    v = get(cldr, key, missing)
    ismissing(v) || return v
    dict = codelist()
    return _regex_scalar(x, _conversion(dict, :country_name_en, :country_name_en),
                         :country_name_en, dict; warn)
end
