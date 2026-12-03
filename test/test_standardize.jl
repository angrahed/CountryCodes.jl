using CountryCodes
using Test

@testset "Phase 5: standardize_name scalar" begin
    @test standardize_name("Deutschland") == "Germany"
    @test standardize_name("Sverige"; destination = :iso3c) == "SWE"
    @test standardize_name("UK") == "United Kingdom"
    @test ismissing(standardize_name(missing))
    @test ismissing(standardize_name("Wakanda"; warn = false))
end

@testset "Phase 5: standardize_name vector" begin
    out = standardize_name(["Afaganisitani", "Barbadas", "UK"]; warn = false)
    @test out == ["Afghanistan", "Barbados", "United Kingdom"]

    out2 = standardize_name(["Sverige", "Deutschland"]; destination = :iso3c)
    @test out2 == ["SWE", "DEU"]
end

@testset "Fix: scalar standardize_name warns and keeps custom_match" begin
    # The scalar method used to return `missing` without a word.
    @test_logs (:warn, r"did not match") standardize_name("Wakanda")
    # `custom_match` holds destination values: it must not be converted onward.
    cm = Dict("Kosovo" => "XKX")
    @test standardize_name("Kosovo"; destination = :iso3c, custom_match = cm) == "XKX"
    @test standardize_name(["Kosovo"]; destination = :iso3c, custom_match = cm) == ["XKX"]
end
