using CountryCodes
using DataFrames
using Tables
using Test

@testset "Tables.jl: add_country_codes on NamedTuple" begin
    nt = (iso3c = ["USA", "DZA", "FRA"],)
    out = add_country_codes(nt, :iso3c => :cown)
    @test out isa NamedTuple
    @test out.cown == [2, 615, 220]
end

@testset "Tables.jl: add_country_codes on DataFrame round-trip" begin
    df = DataFrame(iso3c = ["USA", "DZA", "FRA"])
    out = add_country_codes(df, :iso3c => :cown)
    @test DataFrame(out).cown == [2, 615, 220]
end

@testset "Tables.jl: explicit output column name" begin
    df = DataFrame(iso3c = ["USA", "DZA"])
    out = add_country_codes(df, :iso3c => (:cow_code => :cown))
    @test :cow_code in keys(out)
    @test out.cow_code == [2, 615]
end

@testset "Tables.jl: multiple destinations in one call" begin
    df = DataFrame(iso3c = ["USA", "DZA"])
    out = add_country_codes(df, :iso3c => [:cown, :country_name_en])
    @test out.cown == [2, 615]
    @test out.country_name_en == ["United States", "Algeria"]
end

@testset "Tables.jl: fallback destinations of different types" begin
    out = add_country_codes((iso3c = ["USA", "ABW"],),
        :iso3c => (:code => [:cown, :iso3c]); warn = false)
    @test out.code == [2, "ABW"]
end

@testset "Tables.jl: in-place add_country_codes! on DataFrame" begin
    df = DataFrame(iso3c = ["USA", "DZA"])
    add_country_codes!(df, :iso3c => :cown)
    @test names(df) == ["iso3c", "cown"]
    @test df.cown == [2, 615]
end

@testset "Tables.jl: origin_scheme override when column name differs" begin
    df = DataFrame(country = ["USA", "DZA"])
    out = add_country_codes(df, :country => :cown; origin_scheme = :iso3c)
    @test out.cown == [2, 615]
end

@testset "Phase 8: DataFrames extension" begin
    df = DataFrame(codelist())
    @test :iso3c in propertynames(df)
    @test :cown in propertynames(df)
    @test nrow(df) == length(codelist())
end
