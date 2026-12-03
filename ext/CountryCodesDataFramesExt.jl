module CountryCodesDataFramesExt

using CountryCodes
using DataFrames

function DataFrames.DataFrame(c::CountryCodes.Codelist)
    return DataFrame(c.columns; copycols = false)
end

end # module CountryCodesDataFramesExt
