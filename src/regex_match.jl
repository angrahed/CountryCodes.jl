# Name matching. An input is tested against every pattern of a regex column; the
# rows that match are remembered per input inside the dictionary, so a name is
# scanned once per session however often it recurs, in scalar and vector calls
# alike.

"""
    _regex_match_indices(input::AbstractString, regexes) -> Vector{Int}

Test every non-missing regex against `input` and return the indices that
match. Inputs outer, regexes inner — matches R's `grepl` loop.
"""
function _regex_match_indices(input::AbstractString, regexes::AbstractVector)
    hits = Int[]
    @inbounds for i in eachindex(regexes)
        r = regexes[i]
        ismissing(r) && continue
        occursin(r, input) && push!(hits, i)
    end
    return hits
end

# A dictionary remembers at most this many distinct inputs per regex column; past
# that the memo starts again, so free-text columns cannot grow it without bound.
const _NAME_MATCH_LIMIT = 100_000

"""
    _name_matches(input, regex_col, dict) -> Vector{Int}

The rows of `dict` whose pattern in `regex_col` matches `input`: none (no
match), one (a match) or several (ambiguous). As in R, surrounding whitespace is
trimmed before matching. The answer is kept in `dict.name_matches`.
"""
function _name_matches(input::AbstractString, regex_col::Symbol, dict::Codelist)
    key = String(strip(input))
    hits = @lock _CACHE_LOCK begin
        memo = get!(() -> Dict{String, Vector{Int}}(), dict.name_matches, regex_col)
        get(memo, key, nothing)
    end
    hits === nothing || return hits

    hits = _regex_match_indices(key, dict[regex_col])
    @lock _CACHE_LOCK begin
        memo = dict.name_matches[regex_col]
        length(memo) >= _NAME_MATCH_LIMIT && empty!(memo)
        memo[key] = hits
    end
    return hits
end

function _regex_scalar(x, conv::_Conversion, destination::Symbol, dict::Codelist;
                       warn::Bool = true)
    regex_col = conv.regex_column
    regex_col === nothing && return missing
    hits = _name_matches(string(x), regex_col, dict)
    length(hits) == 1 && return dict[destination][hits[1]]
    if length(hits) > 1 && warn
        @warn "countrycode: ambiguous regex match" input=x matched_indices=hits
    end
    return missing
end

function _regex_vector_lookup(uniques, conv::_Conversion, destination::Symbol,
                               dict::Codelist; warn::Bool = true)
    regex_col = conv.regex_column
    results = Vector{Any}(missing, length(uniques))
    regex_col === nothing && return results
    dest = dict[destination]

    ambiguous = Tuple{Any, Vector{Int}}[]
    for (i, u) in pairs(uniques)
        hits = _name_matches(string(u), regex_col, dict)
        if length(hits) == 1
            results[i] = dest[hits[1]]
        elseif length(hits) > 1
            push!(ambiguous, (u, hits))
        end
    end
    if warn && !isempty(ambiguous)
        @warn "countrycode: $(length(ambiguous)) input(s) matched multiple regexes" ambiguous
    end
    return results
end
