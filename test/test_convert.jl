using CountryCodes
using Test

@testset "Phase 3: exact scalar conversion" begin
    @test countrycode("USA", :iso3c => :cown) == 2
    @test countrycode("DZA", :iso3c => :cown) == 615
    @test countrycode("ALB", :iso3c => :cown) == 339
    @test ismissing(countrycode("ZZZ", :iso3c => :cown; warn = false))
    @test ismissing(countrycode(missing, :iso3c => :cown))
end

@testset "Phase 3: exact vector conversion" begin
    got = countrycode(["USA", "DZA", "ZZZ"], :iso3c => :cown; warn = false)
    @test got isa AbstractVector
    @test got[1] == 2
    @test got[2] == 615
    @test ismissing(got[3])

    empty = countrycode(String[], :iso3c => :cown; warn = false)
    @test length(empty) == 0

    allmiss = countrycode([missing, missing], :iso3c => :cown; warn = false)
    @test all(ismissing, allmiss)

    # Duplicates: unique-value processing should still scatter correctly.
    dups = countrycode(["USA", "USA", "DZA"], :iso3c => :cown; warn = false)
    @test dups == [2, 2, 615]
end

@testset "Phase 3: numeric origin" begin
    @test countrycode(2, :cown => :iso3c) == "USA"
    @test countrycode([2, 615], :cown => :iso3c; warn = false) == ["USA", "DZA"]
end

@testset "Phase 3: custom_match" begin
    # custom_match wins even when the dictionary has a value.
    @test countrycode("USA", :iso3c => :cown;
                      custom_match = Dict("USA" => 999)) == 999
    # custom_match fills in unmatched entries.
    out = countrycode(["USA", "ZZZ"], :iso3c => :cown;
                      custom_match = Dict("ZZZ" => -1), warn = false)
    @test out == [2, -1]
end

@testset "Phase 3: nomatch" begin
    @test countrycode("ZZZ", :iso3c => :cown; nomatch = -1, warn = false) == -1
    @test countrycode("ZZZ", :iso3c => :cown; nomatch = :input, warn = false) == "ZZZ"
    out = countrycode(["USA", "ZZZ"], :iso3c => :cown;
                      nomatch = :input, warn = false)
    @test out[1] == 2
    @test out[2] == "ZZZ"
end

@testset "Phase 3: multi-destination fallback" begin
    # iso3c is populated for "USA" but `cctld` might be nothing for some;
    # easier to test with a code that lacks cown: pick a pre-WWI microstate.
    # Safer: use identity by falling back iso3c -> iso3c.
    got = countrycode("USA", :iso3c => [:cown, :iso3c])
    @test got == 2  # cown exists
    # When first destination is missing, fall through to second.
    # :p4_ccode is present for some rows; pick one where :cown is missing.
    cl = codelist()
    idx = findfirst(i -> ismissing(cl[:cown][i]) && !ismissing(cl[:iso3c][i]),
                    eachindex(cl[:iso3c]))
    if idx !== nothing
        iso = cl[:iso3c][idx]
        @test countrycode(iso, :iso3c => [:cown, :iso3c]; warn = false) == iso
    end
end

@testset "Phase 3: scheme validation" begin
    @test_throws ArgumentError countrycode("USA", :not_a_scheme => :cown)
    @test_throws ArgumentError countrycode("USA", :iso3c => :not_a_scheme)
end

@testset "Fix: vector fallback across destination types" begin
    # Aruba has no CoW code, so the text destination fills a numeric column.
    got = countrycode(["USA", "ABW"], :iso3c => [:cown, :iso3c]; warn = false)
    @test got == [2, "ABW"]
    @test eltype(got) == Union{Missing, Int, String}
end

@testset "Fix: only valid origins are accepted" begin
    # A continent does not identify one country; this used to return "ALB".
    @test !is_valid_origin(:continent)
    @test_throws ArgumentError countrycode("Europe", :continent => :iso3c)
    @test_throws ArgumentError countrycode(["Europe", "Asia"], :continent => :iso3c)
    @test_throws ArgumentError countrycode("EUR", :iso4217c => :iso3c)
end

@testset "Fix: codes match as in R" begin
    # Case is ignored for codes (R upper-cases them), and so is surrounding
    # whitespace.
    @test countrycode("usa", :iso3c => :cown) == 2
    @test countrycode("Usa", :iso3c => :cown) == 2
    @test countrycode("de", :iso2c => :iso3c) == "DEU"
    @test countrycode(".DE", :cctld => :iso3c) == "DEU"
    @test countrycode("el", :eurostat => :iso3c) == "GRC"
    @test countrycode(" USA ", :iso3c => :cown) == 2
    @test countrycode(["usa", "gbr", "DEU"], :iso3c => :iso2c) == ["US", "GB", "DE"]
    # Text for a numeric scheme is an error, not a silent miss.
    @test_throws ArgumentError countrycode("840", :iso3n => :iso3c)
    @test_throws ArgumentError countrycode(["004", "008"], :iso3n => :iso3c)
    @test countrycode(840, :iso3n => :iso3c) == "USA"
end

@testset "Fix: custom dictionaries never share a cached lookup" begin
    make(i) = CountryCodes._build_codelist(
        Dict{Symbol, Vector}(:code => ["A", "B"], :val => [i, i + 1]))
    # Lookups are kept inside the dictionary they belong to (they used to sit in a
    # global cache keyed on `objectid`, which is reused after garbage collection).
    d = make(7)
    @test countrycode("A", :code => :val; custom_dict = d) == 7
    @test haskey(d.lookups, (:code, :val))
    @test !isdefined(CountryCodes, :_LOOKUP_CACHE)
    wrong = 0
    for i in 1:1000
        countrycode("A", :code => :val; custom_dict = make(i)) == i || (wrong += 1)
        i % 50 == 0 && GC.gc()
    end
    @test wrong == 0
    # The three-argument constructor still builds a dictionary by hand.
    hand = CountryCodes.Codelist(Dict{Symbol, Vector}(:code => ["A"], :val => [1]),
        Set([:code]), Set{Symbol}())
    @test countrycode(["A", "Z"], :code => :val; custom_dict = hand, warn = false) isa
          Vector{Union{Missing, Int}}
end

@testset "Vector conversion: once per distinct value, typed result" begin
    x = repeat(["USA", "DZA", missing, "ZZZ"], 250)
    got = countrycode(x, :iso3c => :cown; warn = false)
    @test got isa Vector{Union{Missing, Int}}
    @test isequal(got, repeat([2, 615, missing, missing], 250))
    @test countrycode(x, :iso3c => :cown; warn = false, nomatch = -1) ==
          repeat([2, 615, -1, -1], 250)
    @test isequal(countrycode(x, :iso3c => :cown; warn = false, nomatch = :input),
        repeat([2, 615, missing, "ZZZ"], 250))
    # The helper behind it: distinct values in order of first appearance, and each
    # row's position among them (0 for missing).
    u, idx = CountryCodes._unique_index(["b", missing, "a", "b"])
    @test u == ["b", "a"]
    @test idx == [1, 0, 2, 1]
    @test u isa Vector{String}
    # Any `AbstractVector` is read in order (here a view).
    v = view(["FRA", "USA", "DZA"], 2:3)
    @test countrycode(v, :iso3c => :cown) == [2, 615]
    # Unmatched inputs are reported once each, in order of first appearance.
    @test_logs (:warn, r"2 value\(s\) did not match") countrycode(
        ["USA", "QQQ", "ZZZ", "QQQ"], :iso3c => :cown)
end

@testset "Fix: custom_match does not silence other unmatched inputs" begin
    cm = Dict("Kosovo" => "XKX")
    got = @test_logs (:warn, r"1 value\(s\) did not match") countrycode(
        ["Kosovo", "Wakanda", "France"], :country_name_en => :iso3c; custom_match = cm)
    @test isequal(got, ["XKX", missing, "FRA"])
    @test_logs (:warn, r"did not match") countrycode(
        "Wakanda", :country_name_en => :iso3c; custom_match = cm)
    # Nothing is reported when custom_match covers every miss.
    @test_logs countrycode(["Kosovo", "France"], :country_name_en => :iso3c;
        custom_match = cm)
end
