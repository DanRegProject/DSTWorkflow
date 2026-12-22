# report()

Formatted table of a result (Stata: reportRates, reportHR, reportCuminc, table1)

Works for results from gen_rates(), gen_hr(), gen_risk(), gen_cuminc(), table1() and
flow_table(). Counts below 'few' are masked as "<few" together with the
numbers that would reveal them.

**Usage**

```r
report(x, few = setting("few"), digits = 2, ...)
```

**Arguments**

| Argument | Description |
|---|---|
| `x` | Result; may be filtered/stacked with dplyr first. |
| `few` | Masking limit (default from analysis_setup()); 0 = no masking. |
| `digits` | Decimals. |
| `...` | Passed to knitr::kable(), e.g. caption. |

**Value**

A knitr table (prints in the console and in R Markdown).

**Example**

```r
report(rates)                       # masked with the 'few' setting
report(hr, few = 0)                 # unmasked (internal use only)
report(dplyr::filter(rates, fup == 5, endpoint == "stroke"), caption = "Stroke, 5 years")
```

Defaults marked `setting(...)` come from `analysis_setup()`. Load the functions with
`source(file.path(analysismacropath, "analysis.R"))`.
