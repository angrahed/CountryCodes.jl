using CountryCodes
using Test

@testset "Phase 4: scalar regex matches (name -> ISO3)" begin
    @test countrycode("United States",      :country_name_en => :iso3c) == "USA"
    @test countrycode("U.S.A.",             :country_name_en => :iso3c) == "USA"
    @test countrycode("Congo-Brazzaville",  :country_name_en => :iso3c) == "COG"
    @test countrycode("Congo-Kinshasa",     :country_name_en => :iso3c) == "COD"
    @test countrycode("Korea, Rep.",        :country_name_en => :iso3c) == "KOR"
    @test countrycode("Korea, Dem. Rep.",   :country_name_en => :iso3c) == "PRK"
end

@testset "Phase 4: case-insensitivity and vectors" begin
    @test countrycode("albania", :country_name_en => :iso3c) == "ALB"
    @test countrycode("ALGERIA", :country_name_en => :iso3c) == "DZA"

    out = countrycode(["United States", "Algeria", "Wakanda"],
                      :country_name_en => :iso3c; warn = false)
    @test out[1] == "USA"
    @test out[2] == "DZA"
    @test ismissing(out[3])
end

@testset "Phase 4: custom_match over regex" begin
    got = countrycode(["United States", "Algeria"],
                      :country_name_en => :iso3c;
                      custom_match = Dict("Algeria" => "ALG"), warn = false)
    @test got == ["USA", "ALG"]
end

@testset "Phase 4: Unicode country names" begin
    @test countrycode("Côte d'Ivoire",           :country_name_en => :iso3c) == "CIV"
    @test countrycode("São Tomé and Príncipe",   :country_name_en => :iso3c) == "STP"
end

@testset "Phase 4: auto-detection — explicit regex column works too" begin
    @test countrycode("United States", :country_name_en_regex => :iso3c) == "USA"
end

@testset "Name matching: whitespace is trimmed, as in R" begin
    # Anchored patterns (`^u\.?a\.?e\.?$`, the one for "UK") used to miss padded input.
    @test countrycode(" UAE ", :country_name_en => :iso3c) == "ARE"
    @test countrycode("UK ", :country_name_en => :iso3c) == "GBR"
    @test countrycode([" UK ", "UK"], :country_name_en => :iso3c) == ["GBR", "GBR"]
    @test standardize_name(" UK ") == "United Kingdom"
end

@testset "Name matching: each name is scanned once" begin
    memo = codelist().name_matches[:country_name_en_regex]
    name = "Republic of Wakanda (test)"
    @test !haskey(memo, name)
    @test ismissing(countrycode(name, :country_name_en => :iso3c; warn = false))
    @test memo[name] == Int[]                       # remembered: no pattern matches
    countrycode("Burkina Faso", :country_name_en => :iso3c)
    hits = memo["Burkina Faso"]
    @test length(hits) == 1
    # Scalar and vector calls share the memo and return the remembered rows.
    @test countrycode(["Burkina Faso"], :country_name_en => :iso3c) == ["BFA"]
    @test memo["Burkina Faso"] === hits
    # An ambiguous name is remembered too and still warns on every call.
    # (This Ewe name matches the patterns of both the British Virgin Islands and
    # the United Kingdom.)
    ambiguous = "Britainfo Virgin Islands"
    @test_logs (:warn, r"ambiguous") match_mode=:any countrycode(
        ambiguous, :country_name_en => :iso3c)
    @test length(memo[ambiguous]) == 2
    @test_logs (:warn, r"ambiguous") match_mode=:any countrycode(
        ambiguous, :country_name_en => :iso3c)
    # The memo is bounded.
    @test CountryCodes._NAME_MATCH_LIMIT == 100_000
end

@testset "Phase 4: origin_regex override" begin
    # Forcing exact on a name column returns missing (no exact match for free-text).
    @test ismissing(countrycode("united states", :country_name_en => :iso3c;
                                 origin_regex = false, warn = false))
end
