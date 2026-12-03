# Ties on score are common (multiple schemes can perfectly cover the same
# inputs). When that happens we prefer canonical schemes in this order, then
# fall back to alphabetical for determinism.
const _GUESS_PRIORITY = (:iso3c, :iso2c, :cown, :country_name_en, :cowc,
                          :ioc, :imf, :wb, :un, :fao, :fips, :gwc, :gwn,
                          :p4c, :p4n, :p5c, :p5n, :iso3n, :vdem)

function _priority_rank(s::Symbol)
    idx = findfirst(==(s), _GUESS_PRIORITY)
    return idx === nothing ? typemax(Int) : idx
end

"""
    guess_field(x; min_similarity = 0.9, custom_dict = nothing) -> Union{Symbol, Nothing}

Return the `Symbol` name of the coding scheme whose values overlap most with
`x`. Pure set membership; no string-distance fuzz. Returns `nothing` if
no column reaches `min_similarity`.

# Examples

```julia
guess_field(["USA", "CAN", "MEX"])    # :iso3c
guess_field([2, 20, 70])              # :cown
```
"""
function guess_field(x::AbstractVector;
                     min_similarity::Real = 0.9,
                     custom_dict = nothing)
    dict = _resolve_dict(custom_dict)
    uniques = _collect_uniques(x)
    isempty(uniques) && return nothing

    n = length(uniques)
    best_score = 0.0
    best_rank = typemax(Int)
    best_col::Union{Symbol, Nothing} = nothing

    for (col, vec) in dict.columns
        col in dict.regex_columns && continue
        if eltype(uniques) !== Any && nonmissingtype(eltype(vec)) !== nonmissingtype(eltype(uniques))
            continue
        end
        s = Set(skipmissing(vec))
        hits = count(u -> u in s, uniques)
        score = hits / n
        rank = _priority_rank(col)
        if score > best_score || (score == best_score && rank < best_rank)
            best_score = score
            best_rank = rank
            best_col = col
        end
    end

    best_score >= min_similarity ? best_col : nothing
end

guess_field(x; kwargs...) = guess_field(collect(x); kwargs...)
