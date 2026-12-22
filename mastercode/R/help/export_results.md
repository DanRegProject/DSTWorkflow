# export_results()

Write results to a download file for export from the data environment

One Excel sheet per result with small counts masked (as report()), plus a
sheet with information on the analysis (settings, date, masking rule).
Only aggregated results are written - never person level data.

**Usage**

```r
export_results(..., file = NULL, few = setting("few"), figures = NULL)
```

**Arguments**

| Argument | Description |
|---|---|
| `...` | Named results, e.g. table1 = t1, rates = rates, hr = hr. |
| `file` | Excel file (default <outdir>/<name>_export.xlsx). |
| `few` | Masking limit (default from analysis_setup()). |
| `figures` | Optional file names of figures to list in the information sheet. |

**Value**

The file name (invisibly).

**Example**

```r
export_results(table1 = t1, rates = rates, cuminc = ci, hr = hr,
               figures = c("cuminc.png", "forestplot.png"))
# -> <outdir>/<name>_export.xlsx with sheets info, table1, rates, cuminc, hr
```

Defaults marked `setting(...)` come from `analysis_setup()`. Load the functions with
`source(file.path(analysismacropath, "analysis.R"))`.
