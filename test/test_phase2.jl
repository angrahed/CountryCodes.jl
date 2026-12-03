using CountryCodes
using Test

@testset "Data: plain-text tables, nothing read at load" begin
    datadir = joinpath(pkgdir(CountryCodes), "src", "data")
    # The tables are text, so they do not depend on the Julia version that wrote
    # them (the serialized `.jls` files could not be read by Julia 1.10).
    files = filter(f -> isfile(joinpath(datadir, f)), readdir(datadir))
    @test sort(filter(endswith(".tsv"), files)) ==
          ["codelist.tsv", "codelist_panel.tsv", "countryname_dict.tsv"]
    @test !any(endswith(".jls"), files)
    # Loading the package reads no data: the codelist is in the package image, and
    # the panel and the name dictionary wait for their first use. (This testset
    # runs first, before anything has asked for them.)
    @test !isdefined(CountryCodes, :__init__)
    @test CountryCodes._PANEL[] === nothing
    @test CountryCodes._CLDR_LOOKUP[] === nothing
    @test length(codelist_panel().year) == 29574
    @test CountryCodes._PANEL[] === codelist_panel()
    @test standardize_name("Deutschland") == "Germany"
    @test CountryCodes._CLDR_LOOKUP[] !== nothing

    # The reader restores names, order, element types and missing values.
    path = joinpath(mktempdir(), "t.tsv")
    write(path, "# comment\n",
        "code\tString\tA\tB\tC\n",
        "n\tInt64?\t1\t\t3\n",
        "x\tFloat64\t0.5\t1.0\t-2.25\n",
        "flag\tBool?\ttrue\tfalse\t\n",
        "name_regex\tRegex?\t^a\\b\t\t^a\\b\n",
        "none\tMissing\t\t\t\n")
    names, cols = CountryCodes._read_table(path)
    @test names == [:code, :n, :x, :flag, :name_regex, :none]
    @test cols[1] isa Vector{String} && cols[1] == ["A", "B", "C"]
    @test cols[2] isa Vector{Union{Missing, Int64}} && isequal(cols[2], [1, missing, 3])
    @test cols[3] isa Vector{Float64} && cols[3] == [0.5, 1.0, -2.25]
    @test cols[4] isa Vector{Union{Missing, Bool}} && isequal(cols[4], [true, false, missing])
    @test cols[5] isa Vector{Union{Missing, Regex}}
    @test occursin(cols[5][1], "A b") && ismissing(cols[5][2])   # case-insensitive
    @test cols[5][1] === cols[5][3]                              # compiled once
    @test cols[6] isa Vector{Missing}
end

@testset "Phase 2: data loading & schema introspection" begin
    cl = codelist()

    @test cl isa CountryCodes.Codelist
    @test length(cl) == 292

    names = list_schemes()
    @test :iso3c in names
    @test :cown in names
    @test :country_name_en in names
    @test :country_name_en_regex in names
    @test :cctld in names
    @test :continent in names

    @test is_valid_origin(:iso3c)
    @test is_valid_origin(:country_name_en)   # sibling _regex exists
    @test is_valid_origin(:country_name_en_regex)
    @test !is_valid_destination(:not_a_scheme)
    @test is_valid_destination(:iso3c)
    @test is_valid_destination(:cown)

    @test :country_name_en_regex in cl.regex_columns
    @test :iso3c in cl.valid_origins

    @test cl[:iso3c] isa AbstractVector
    @test cl.iso3c === cl.columns[:iso3c]

    @test length(codelist_panel().cown) > 0

    @test list_schemes(:origin) ⊆ list_schemes(:destination)
    @test_throws ArgumentError list_schemes(:bogus)
end
