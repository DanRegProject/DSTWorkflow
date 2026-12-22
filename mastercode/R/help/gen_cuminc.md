# gen_cuminc()

Cumulative incidence (Stata: genCuminc)

Without competing events: 1 - Kaplan-Meier (Stata: type(km)). With
competing events: Aalen-Johansen estimator (Stata: type(stcompet/stcuminc)),
using survival::survfit.

**Usage**

```r
gen_cuminc(data, endpoints, compete = NULL, by = NULL, times = setting("fup"), maxt = max(times), weights = setting("weights"), risk_times = NULL, index = setting("index"), scale = setting("scale"))
```

**Arguments**

| Argument | Description |
|---|---|
| `data` | Study data with <endpoint>EndDate and <endpoint>Status. |
| `endpoints` | Endpoint names. |
| `compete` | Competing endpoints, e.g. "death"; NULL = none (Kaplan-Meier). |
| `by` | Strata variable(s); NULL = all. |
| `times` | Times at which risks are tabulated (default the fup times). |
| `maxt` | Follow-up is truncated at maxt (default the largest time). |
| `weights` | Weight variable; NULL = unweighted. |
| `risk_times` | Times for the at-risk table under plots (default pretty breaks up to maxt). |
| `index, scale` | Index date and days per time unit. |

**Value**

Result table of risks at 'times': endpoint, method, strata, time, risk, lower, upper, n_risk, events. The curves are in attribute "curves" and the (unweighted) numbers at risk at 'risk_times' in attribute "atrisk" (for plot_cuminc()).

**Example**

```r
ci   <- gen_cuminc(d, c("stroke", "bleed"), compete = "death", by = "trt")  # Aalen-Johansen
ci_d <- gen_cuminc(d, "death", by = "trt")                                  # 1 - Kaplan-Meier
report(dplyr::bind_rows(ci, ci_d))
plot_cuminc(ci, file = "cuminc")
```

Defaults marked `setting(...)` come from `analysis_setup()`. Load the functions with
`source(file.path(analysismacropath, "analysis.R"))`.
