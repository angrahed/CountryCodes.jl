using CountryCodes
using Test

@testset "CountryCodes" begin
    include("test_phase2.jl")
    include("test_convert.jl")
    include("test_regex.jl")
    include("test_standardize.jl")
    include("test_guess.jl")
    include("test_panel.jl")
    include("test_tables.jl")
end
