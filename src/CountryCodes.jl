module CountryCodes

using PrecompileTools

export countrycode,
       standardize_name,
       guess_field,
       list_schemes,
       is_valid_origin,
       is_valid_destination,
       get_dictionary,
       codelist,
       codelist_panel,
       add_country_codes,
       add_country_codes!

include("types.jl")

# Guards every lazily filled piece of shared state: the lookups kept inside each
# `Codelist` and the tables read on first use.
const _CACHE_LOCK = ReentrantLock()

include("data_loading.jl")
include("schemes.jl")
include("regex_match.jl")
include("convert.jl")
include("standardize.jl")
include("guess.jl")
include("custom.jl")
include("tables.jl")

include("precompile.jl")

end # module CountryCodes
