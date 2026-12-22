# forest_plot()

Forest plot of estimates from gen_hr() or gen_risk()

Hazard ratios and risk ratios are shown on a log scale around 1, risk
differences (in %-points) on a linear scale around 0.

**Usage**

```r
forest_plot(hr, rows = "endpoint", cols = "analysis", colour = NULL, xlab = NULL, ticks = NULL, file = NULL, width = 16, height = 8)
```

**Arguments**

| Argument | Description |
|---|---|
| `hr` | Result from gen_hr() or gen_risk() (several analyses can be stacked with dplyr::bind_rows()). |
| `rows` | Variable shown as rows, e.g. "endpoint". |
| `cols` | Variable shown as panels, e.g. "analysis" or "fup"; NULL = one panel. |
| `colour` | Optional variable for colour, e.g. "level". |
| `xlab` | Axis title (default after the type of estimate). |
| `ticks` | Axis ticks (Stata: $ticklist); default 0.5-2 for ratios. |
| `file` | Optional file name for .png/.pdf in the output folder. |
| `width, height` | Size in cm when saved. |

**Value**

ggplot object.

**Example**

```r
forest_plot(dplyr::filter(hr, fup == 5), rows = "endpoint", cols = "analysis",
            file = "forestplot")
forest_plot(dplyr::filter(rd, fup == 5), file = "forest_rd")   # risk differences from gen_risk()
```

Defaults marked `setting(...)` come from `analysis_setup()`. Load the functions with
`source(file.path(analysismacropath, "analysis.R"))`.
