const _CUSTOM_DIR = joinpath(@__DIR__, "data", "custom")

"""
    get_dictionary(name::Symbol) -> Codelist

Load a bundled custom dictionary from `src/data/custom/`. Throws if no
dictionary by that name was shipped with the build.
"""
function get_dictionary(name::Symbol)
    path = joinpath(_CUSTOM_DIR, "$(name).tsv")
    isfile(path) || throw(ArgumentError(
        "No custom dictionary :$name. Available: $(_available_dictionaries()).")
    )
    return _read_codelist(path)
end

function _available_dictionaries()
    isdir(_CUSTOM_DIR) || return Symbol[]
    return [Symbol(splitext(f)[1])
            for f in readdir(_CUSTOM_DIR) if endswith(f, ".tsv")]
end
