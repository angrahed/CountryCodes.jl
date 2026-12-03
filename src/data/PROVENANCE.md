# Provenance

This directory contains snapshots of the upstream R `countrycode` package's
internal data tables, as plain-text `.tsv` tables (one line per column; the
format is described in `scripts/build_data.jl`). See `CLAUDE.md` §5.3.

| Field              | Value                                                         |
|--------------------|---------------------------------------------------------------|
| Upstream repo      | https://github.com/vincentarelbundock/countrycode             |
| Upstream commit    | `284d6a2f7e49d826e10894227a05d4c857e21540`                    |
| R package version  | `1.7.0`                                                       |
| Sync date (UTC)    | 2026-04-24                                                    |
| Synced by          | an.grahed                                                     |
| Julia used to build| `julia --project=scripts scripts/build_data.jl`               |

## Files

| File                     | Dimensions (cols × rows) |
|--------------------------|---------------------------|
| `codelist.tsv`           | 625 × 292                 |
| `codelist_panel.tsv`     | 57 × 29574                |
| `countryname_dict.tsv`   | 2 × 24725                 |

The large column count on `codelist.tsv` reflects the CLDR multilingual name
variants shipped by upstream (hundreds of locales, each as a pair of base and
`_regex` columns).

## Custom dictionaries

`custom/` is intentionally empty at this version. The plan in
`CLAUDE.md` §3 references `us_states` and `cctld` dictionaries under
`inst/dictionary/custom/` in the R package, but that directory is not
present in `countrycode` 1.7.0 (the installed R package ships only
`CITATION` under `inst/`). Phase 6 (custom dictionaries) will need to
decide whether to curate these CSVs in this repo or drop them.

## Regenerating

```
Rscript scripts/sync_upstream.R
julia --project=scripts scripts/build_data.jl
julia --project=scripts scripts/validate_regexes.jl
```

Update this file every time the data is re-synced.
