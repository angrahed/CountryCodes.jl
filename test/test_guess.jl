using CountryCodes
using Test

@testset "Phase 6: guess_field" begin
    @test guess_field(["USA", "CAN", "MEX"]) == :iso3c
    @test guess_field([2, 20, 70]) == :cown
    @test guess_field(["United States", "Algeria"]) == :country_name_en
    @test guess_field(["definitely", "not", "real"]; min_similarity = 0.5) === nothing
end

@testset "Phase 6: get_dictionary" begin
    @test_throws ArgumentError get_dictionary(:does_not_exist)
end
