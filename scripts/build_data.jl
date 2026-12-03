# scripts/build_data.jl
# Usage: julia --project=scripts scripts/build_data.jl [input_dir]
#
# Parses the CSVs produced by sync_upstream.R and writes one `.tsv` table per CSV
# into src/data/. The tables are plain text, so the shipped data do not depend on
# the Julia version that built them (a `Serialization` file can only be read by
# the same or a newer Julia). See CLAUDE.md §5.2.
#
# Table format (read by `_read_table` in src/data_loading.jl):
#
#   # comment line
#   <column name> TAB <element type> TAB <value of row 1> TAB <value of row 2> ...
#
# with one line per column, in the column order of the CSV. The element type is
# `String`, `Int64`, `Float64`, `Bool` or `Regex`, followed by `?` when the column
# has missing values, or `Missing` for a column with nothing else. An empty value
# is `missing`. A `Regex` column holds the pattern text; the package compiles it
# case-insensitively when it reads the table (upstream R calls
# grepl(..., ignore.case = TRUE, perl = TRUE)).

using CSV
using DataFrames

const DEFAULT_INPUT = joinpath(@__DIR__, "upstream_csv")
const OUTPUT_DIR = joinpath(@__DIR__, "..", "src", "data")

const RESERVED_BASENAMES = ("codelist", "codelist_panel", "countryname_dict", "cldr_examples")

const HEADER = "# CountryCodes table, format 1: one column per line (name, element type, " *
               "values), tab-separated; an empty value is missing. " *
               "Written by scripts/build_data.jl; do not edit by hand."

normalize_col(c) = Symbol(replace(String(c), "." => "_"))

is_regex_column(name) = endswith(String(name), "_regex")

function type_tag(name, vec)
    E = eltype(vec)
    E === Missing && return "Missing"
    T = nonmissingtype(E)
    base = is_regex_column(name) ? "Regex" :
           T <: AbstractString ? "String" :
           T in (Int64, Float64, Bool) ? string(T) :
           error("column $name has unsupported element type $E")
    # A regex column is always optional, as it was in the serialized tables.
    return (E >: Missing || is_regex_column(name)) ? base * "?" : base
end

function field(name, x)
    x === missing && return ""
    s = x isa AbstractFloat ? repr(x) : string(x)
    isempty(s) && error("column $name holds an empty string, which the table format reads as missing")
    any(in(('\t', '\n', '\r')), s) &&
        error("column $name holds a value with a tab or line break: $(repr(s))")
    return s
end

function write_table(csv_path, tsv_path)
    # Only the empty string is missing. We do NOT treat "NA" as missing — that
    # would clobber Namibia's iso2c and eurostat codes ("NA" as a literal value).
    df = CSV.read(csv_path, DataFrame; stringtype = String, missingstring = [""])
    rename!(df, [n => normalize_col(n) for n in names(df)])

    mkpath(dirname(tsv_path))
    open(tsv_path, "w") do io
        println(io, HEADER)
        for n in names(df)
            vec = collect(df[!, n])
            if is_regex_column(n)
                # Every pattern must compile under PCRE2 before it ships.
                foreach(s -> Regex(String(s), "i"), skipmissing(vec))
            end
            print(io, n, '\t', type_tag(n, vec))
            for x in vec
                print(io, '\t', field(n, x))
            end
            println(io)
        end
    end
    @info "Wrote $tsv_path ($(ncol(df)) columns, $(nrow(df)) rows)"
    return df
end

function main(input_dir = DEFAULT_INPUT)
    mkpath(OUTPUT_DIR)
    write_table(joinpath(input_dir, "codelist.csv"),
                joinpath(OUTPUT_DIR, "codelist.tsv"))
    write_table(joinpath(input_dir, "codelist_panel.csv"),
                joinpath(OUTPUT_DIR, "codelist_panel.tsv"))
    write_table(joinpath(input_dir, "countryname_dict.csv"),
                joinpath(OUTPUT_DIR, "countryname_dict.tsv"))

    custom_out = joinpath(OUTPUT_DIR, "custom")
    mkpath(custom_out)
    for csv in filter(f -> endswith(f, ".csv"), readdir(input_dir; join = true))
        name = splitext(basename(csv))[1]
        name in RESERVED_BASENAMES && continue
        write_table(csv, joinpath(custom_out, "$(name).tsv"))
    end
end

main(length(ARGS) >= 1 ? ARGS[1] : DEFAULT_INPUT)
