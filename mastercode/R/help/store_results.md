# store_results()

Store results in the study's result database (Stata: storeRates, storeHR ...)

The database is one .rds file with a table per result name. Rows from an
earlier run of the same analysis (id) are replaced, so results from several
reports (e.g. main and sensitivity analyses) can be kept side by side.

**Usage**

```r
store_results(..., id = setting("name"), file = setting("store"))
```

**Arguments**

| Argument | Description |
|---|---|
| `...` | Named results, e.g. rates = rates, hr = bind_rows(hr_crude, hr_adj). |
| `id` | Identifier of the analysis/report (default the name from analysis_setup()). |
| `file` | The database file (default the 'store' setting). |

**Value**

The updated database (invisibly).

## read_results()

Read the study's result database (all results, or one by name)

**Usage**

```r
read_results(name = NULL, file = setting("store"))
```

**Example**

```r
store_results(rates = rates, hr = hr)          # id = setting("name")
store_results(hr = hr_sens, id = "Sensitivity")
read_results()                                  # list of all tables
read_results("hr")                              # one table, all ids
```

Defaults marked `setting(...)` come from `analysis_setup()`. Load the functions with
`source(file.path(analysismacropath, "analysis.R"))`.
