using Documenter
using CountryCodes

DocMeta.setdocmeta!(CountryCodes, :DocTestSetup,
                    :(using CountryCodes); recursive = true)

const SCHEME_DESCRIPTIONS = Dict{Symbol, String}(
    :iso3c                => "ISO 3166-1 alpha-3 (e.g. USA)",
    :iso2c                => "ISO 3166-1 alpha-2 (e.g. US)",
    :iso3n                => "ISO 3166-1 numeric (e.g. 840)",
    :country_name_en      => "Canonical English short name",
    :country_name_de      => "German short name (CLDR)",
    :country_name_fr      => "French short name (CLDR)",
    :country_name_it      => "Italian short name (CLDR)",
    :cown                 => "Correlates of War numeric code",
    :cowc                 => "Correlates of War 3-letter code",
    :gwn                  => "Gleditsch-Ward numeric",
    :gwc                  => "Gleditsch-Ward 3-letter",
    :p4n                  => "Polity IV numeric",
    :p4c                  => "Polity IV 3-letter",
    :p5n                  => "Polity V numeric",
    :p5c                  => "Polity V 3-letter",
    :imf                  => "IMF country code",
    :wb                   => "World Bank 3-letter",
    :wb_api2c             => "World Bank API 2-letter",
    :wb_api3c             => "World Bank API 3-letter",
    :un                   => "UN M.49 numeric",
    :unhcr                => "UNHCR code",
    :unpd                 => "UN Population Division code",
    :fao                  => "FAO numeric",
    :fips                 => "FIPS 10-4 (deprecated)",
    :genc2c               => "GENC 2-letter",
    :genc3c               => "GENC 3-letter",
    :genc3n               => "GENC numeric",
    :ioc                  => "International Olympic Committee",
    :iso4217c             => "Currency: ISO 4217 alpha",
    :iso4217n             => "Currency: ISO 4217 numeric",
    :ar5                  => "IPCC AR5 region",
    :continent            => "Continent",
    :region               => "World Bank region",
    :region23             => "23-region classification",
    :eurostat             => "Eurostat code",
    :ecb                  => "European Central Bank code",
    :eu28                 => "EU-28 membership flag",
    :vdem                 => "V-Dem code",
    :icao_region          => "ICAO region",
    :eurocontrol_pru      => "Eurocontrol PRU",
    :eurocontrol_statfor  => "Eurocontrol STATFOR",
    :gaul                 => "FAO GAUL code",
    :dhs                  => "DHS country code",
    :wvs                  => "World Values Survey",
    :unicode_symbol       => "Flag emoji",
    :cctld                => "ccTLD (.uk, .de, …)",
    :telephone            => "Telephone country code",
    :currency             => "Currency name",
    :un_region_code       => "UN region code",
    :un_regionsub_code    => "UN sub-region code",
    :un_regionintermediate_code => "UN intermediate region code",
    :unhcr_region         => "UNHCR region",
)

function generate_schemes_md()
    cl = CountryCodes.codelist()
    schemes = sort!(collect(keys(cl.columns)))

    io = IOBuffer()
    println(io, "# Coding schemes")
    println(io)
    println(io, "Every column shipped in the built-in [`codelist()`](@ref).")
    println(io, "There are $(length(schemes)) columns total; the table below")
    println(io, "lists curated descriptions for the most commonly used schemes.")
    println(io)
    println(io, "Use [`list_schemes()`](@ref), [`is_valid_origin`](@ref) and")
    println(io, "[`is_valid_destination`](@ref) to inspect them programmatically.")
    println(io)
    println(io, "## Documented schemes")
    println(io)
    println(io, "| Scheme | Valid origin | Description |")
    println(io, "|---|:---:|---|")
    for (sym, desc) in sort(collect(SCHEME_DESCRIPTIONS); by = first)
        haskey(cl.columns, sym) || continue
        ok = sym in cl.valid_origins ? "✓" : ""
        println(io, "| `:$(sym)` | $(ok) | $(desc) |")
    end

    documented = Set(keys(SCHEME_DESCRIPTIONS))
    leftover = filter(s -> !(s in documented) && !endswith(String(s), "_regex"), schemes)
    if !isempty(leftover)
        println(io)
        println(io, "## Other available schemes")
        println(io)
        println(io, "Listed without descriptions; primarily CLDR locale variants ",
                    "and less-common identifiers. PRs welcome.")
        println(io)
        for s in leftover
            ok = s in cl.valid_origins ? " (valid origin)" : ""
            println(io, "- `:$(s)`$(ok)")
        end
    end

    open(joinpath(@__DIR__, "src", "schemes.md"), "w") do f
        write(f, take!(io))
    end
end

generate_schemes_md()

const REPO_OWNER = get(ENV, "COUNTRYCODES_DOCS_OWNER", "angrahed")
const IN_CI = get(ENV, "CI", "false") == "true"

# Documenter probes git when `repo`/`remotes` are set. Locally we have no git
# repo, so we omit both and accept that "edit on GitHub" links and source-line
# anchors won't render. CI sets COUNTRYCODES_DOCS_OWNER and runs inside a
# checkout, so the deploy path is fully wired there.
makedocs_kwargs = (
    sitename = "CountryCodes.jl",
    modules = [CountryCodes],
    authors = "Anton Grahed",
    format = Documenter.HTML(;
        prettyurls = IN_CI,
        canonical = "https://$(REPO_OWNER).github.io/CountryCodes.jl",
        edit_link = "main",
        assets = String[],
    ),
    pages = [
        "Home" => "index.md",
        "Getting started" => "getting_started.md",
        "API" => "api.md",
        "Schemes" => "schemes.md",
        "Tables.jl integration" => "tables.md",
        "Panel data" => "panel.md",
        "From R: migration guide" => "migration_from_r.md",
    ],
    doctest = true,
    checkdocs = :exports,
    warnonly = [:missing_docs, :cross_references, :docs_block, :doctest, :linkcheck],
)

if IN_CI
    makedocs(;
        makedocs_kwargs...,
        remotes = Dict(
            normpath(joinpath(@__DIR__, "..")) =>
                Documenter.Remotes.GitHub(REPO_OWNER, "CountryCodes.jl"),
        ),
    )
    deploydocs(;
        repo = "github.com/$(REPO_OWNER)/CountryCodes.jl",
        devbranch = "main",
        push_preview = true,
    )
else
    makedocs(; makedocs_kwargs..., remotes = nothing)
end
