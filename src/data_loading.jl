const _DATA_DIR = joinpath(@__DIR__, "data")

# ----- Table files -----------------------------------------------------------
#
# The shipped tables are plain text, written by scripts/build_data.jl, so they do
# not depend on the Julia version that built them. One line per column:
#
#   <column name> TAB <element type> TAB <value of row 1> TAB <value of row 2> ...
#
# The element type is `String`, `Int64`, `Float64`, `Bool` or `Regex`, followed by
# `?` when the column has missing values, or `Missing` for a column with nothing
# else. An empty value is `missing`. Lines starting with `#` are comments.

const _COLUMN_TYPES = Dict("String" => String, "Int64" => Int64,
                           "Float64" => Float64, "Bool" => Bool, "Regex" => Regex)

"""
    _read_table(path) -> (names::Vector{Symbol}, columns::Vector{Vector})

Read a table file, returning the column names and the typed columns in file order.
"""
function _read_table(path::AbstractString)
    names = Symbol[]
    columns = Vector[]
    for line in eachline(path)
        startswith(line, '#') && continue
        fields = split(line, '\t')
        push!(names, Symbol(fields[1]))
        push!(columns, _parse_column(fields[2], view(fields, 3:length(fields))))
    end
    return names, columns
end

function _parse_column(tag::AbstractString, fields)
    tag == "Missing" && return fill(missing, length(fields))
    optional = endswith(tag, '?')
    T = _COLUMN_TYPES[optional ? chop(tag) : tag]
    return _parse_values(T, optional ? Union{Missing, T} : T, fields)
end

function _parse_values(::Type{T}, ::Type{E}, fields) where {T, E}
    out = Vector{E}(undef, length(fields))
    for (i, f) in enumerate(fields)
        out[i] = isempty(f) ? missing : _parse_value(T, f)
    end
    return out
end

# Upstream R matches with grepl(..., ignore.case = TRUE, perl = TRUE), so every
# pattern is compiled case-insensitive. A pattern repeated down a column (as in
# the country-year panel) is compiled once and shared.
function _parse_values(::Type{Regex}, ::Type{E}, fields) where {E}
    compiled = Dict{eltype(fields), Regex}()
    out = Vector{E}(undef, length(fields))
    for (i, f) in enumerate(fields)
        out[i] = isempty(f) ? missing : get!(() -> Regex(String(f), "i"), compiled, f)
    end
    return out
end

_parse_value(::Type{String}, f) = String(f)
_parse_value(::Type{T}, f) where {T} = parse(T, f)

# ----- Codelist construction -------------------------------------------------

_has_regex_sibling(k::Symbol, ks) = Symbol(String(k), "_regex") in ks

function _build_codelist(cols::Dict{Symbol, Vector})
    ks = keys(cols)
    regex_columns = Set(k for k in ks if endswith(String(k), "_regex"))
    valid_origins = Set{Symbol}()
    for (k, v) in cols
        if k in regex_columns
            push!(valid_origins, k)
        elseif _has_regex_sibling(k, ks)
            push!(valid_origins, k)
        else
            nonmissing = collect(skipmissing(v))
            if allunique(nonmissing)
                push!(valid_origins, k)
            end
        end
    end
    return Codelist(cols, valid_origins, regex_columns)
end

function _read_codelist(path::AbstractString)
    names, columns = _read_table(path)
    return _build_codelist(Dict{Symbol, Vector}(zip(names, columns)))
end

function _read_named_table(path::AbstractString)
    names, columns = _read_table(path)
    return NamedTuple{Tuple(names)}(Tuple(columns))
end

# ----- The shipped tables ----------------------------------------------------

# The cross-sectional codelist is built while the package precompiles and lives in
# the package image: loading the package reads no data file.
include_dependency(joinpath(_DATA_DIR, "codelist.tsv"))
const _CODELIST = _read_codelist(joinpath(_DATA_DIR, "codelist.tsv"))

# The country-year panel is large and rarely needed, so it is read on first use.
const _PANEL = Ref{Union{Nothing, NamedTuple}}(nothing)

function _panel()
    panel = _PANEL[]
    panel === nothing || return panel
    return @lock _CACHE_LOCK begin
        if _PANEL[] === nothing
            _PANEL[] = _read_named_table(joinpath(_DATA_DIR, "codelist_panel.tsv"))
        end
        _PANEL[]
    end
end
