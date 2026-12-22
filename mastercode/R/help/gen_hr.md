# gen_hr()

Hazard ratios from Cox regression (Stata: genHR)

One Cox model per endpoint and follow-up time with the exposure (and
optional adjustment), using survival::coxph. With weights a robust
(sandwich) variance is used.

**Usage**

```r
gen_hr(data, endpoints, fup = setting("fup"), exposure = setting("exposure"), adjust = NULL, label = if (is.null(adjust)) "Crude" else "Adjusted", ref = setting("ref"), weights = setting("weights"), ph_test = FALSE, index = setting("index"), scale = setting("scale"))
```

**Arguments**

| Argument | Description |
|---|---|
| `data` | Study data with <endpoint>EndDate and <endpoint>Status. |
| `endpoints` | Endpoint names. |
| `fup` | Follow-up times. |
| `exposure` | Exposure variable; a factor/text variable gives one HR per level versus 'ref', a numeric variable one HR per unit. |
| `adjust` | Adjustment terms, e.g. c("age", "sex", "strata(region)"); NULL = crude. |
| `label` | Analysis label, e.g. "Crude", "Adjusted". |
| `ref` | Reference level of the exposure. |
| `weights` | Weight variable; NULL = unweighted. |
| `ph_test` | TRUE: p-value of the test of proportional hazards for the exposure. |
| `index, scale` | Index date and days per time unit. |

**Value**

Result table: analysis, endpoint, fup, exposure, level, n, events, hr, lower, upper, p (and p_ph). The models are in attribute "models".

**Example**

```r
hr <- dplyr::bind_rows(
  gen_hr(d, c("stroke", "bleed", "death"), ph_test = TRUE),
  gen_hr(d, c("stroke", "bleed", "death"), adjust = c("ageidate", "sex", "hfBidate")))
report(hr)
attr(hr, "models")    # the coxph objects, e.g. for checks
```

Defaults marked `setting(...)` come from `analysis_setup()`. Load the functions with
`source(file.path(analysismacropath, "analysis.R"))`.
