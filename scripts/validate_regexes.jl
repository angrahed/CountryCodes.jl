# scripts/validate_regexes.jl
# Usage: julia --project=scripts scripts/validate_regexes.jl
#
# Walks every `.tsv` table under src/data/, compiles every pattern of every
# `Regex` column the way the package does (case-insensitive) and calls
# `match(r, "test")` to flush PCRE2 compilation. Any failures are collected and
# reported. Exits non-zero if anything fails. See CLAUDE.md §5.4.
#
# The table format is described in scripts/build_data.jl.

const DATA_DIR = joinpath(@__DIR__, "..", "src", "data")

function validate_file(path)
    failures = Tuple{String, Int, String, String}[]
    for line in eachline(path)
        startswith(line, '#') && continue
        fields = split(line, '\t')
        startswith(fields[2], "Regex") || continue
        for (i, pattern) in enumerate(view(fields, 3:length(fields)))
            isempty(pattern) && continue
            try
                match(Regex(String(pattern), "i"), "test")
            catch e
                push!(failures, (String(fields[1]), i, String(pattern), sprint(showerror, e)))
            end
        end
    end
    return failures
end

function main()
    total_failures = 0
    for (root, _, files) in walkdir(DATA_DIR)
        for f in files
            endswith(f, ".tsv") || continue
            path = joinpath(root, f)
            failures = validate_file(path)
            if !isempty(failures)
                @error "Regex failures in $path"
                for (sym, i, pat, err) in failures
                    println(stderr, "  $sym[$i] = $(repr(pat))\n    $err")
                end
                total_failures += length(failures)
            else
                println("OK: $path")
            end
        end
    end
    if total_failures > 0
        println(stderr, "\n$total_failures regex failures total.")
        exit(1)
    end
    println("\nAll regexes compile cleanly.")
end

main()
