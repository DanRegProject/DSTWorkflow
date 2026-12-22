# gen_rates()

Incidence rates (Stata: genRates)

For each endpoint and follow-up time: number of events, person-time and
rate per 'per' time units with exact Poisson 95% CI, overall or by strata.

**Usage**

```r
gen_rates(data, endpoints, fup = setting("fup"), by = NULL, label = "", per = setting("per"), weights = setting("weights"), index = setting("index"), scale = setting("scale"))
```

**Arguments**

| Argument | Description |
|---|---|
| `data` | Study data with <endpoint>EndDate and <endpoint>Status. |
| `endpoints` | Endpoint names, e.g. c("stroke", "death"). |
| `fup` | Follow-up times (default from analysis_setup()). |
| `by` | Strata variable(s); NULL = all. |
| `label` | Analysis label (e.g. "All", "By exposure"). |
| `per` | Rate per 'per' time units. |
| `weights` | Weight variable; NULL = unweighted. |
| `index, scale` | Index date and days per time unit. |

**Value**

Result table: analysis, endpoint, fup, strata (+ by variables), events, pyears, rate, lower, upper.

**Example**

```r
rates <- dplyr::bind_rows(
  gen_rates(d, c("stroke", "death"), label = "All"),
  gen_rates(d, c("stroke", "death"), by = "trt", label = "By exposure"),
  gen_rates(d, c("stroke", "death"), by = c("sex", "trt"), label = "Within sex"))
report(rates)
```

Defaults marked `setting(...)` come from `analysis_setup()`. Load the functions with
`source(file.path(analysismacropath, "analysis.R"))`.
