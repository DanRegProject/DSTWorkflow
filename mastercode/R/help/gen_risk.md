# gen_risk()

Absolute risks, risk differences and risk ratios at fixed times (Stata: genPV, genGLM)

For each endpoint and follow-up time, pseudo-values of the cumulative
incidence are computed (prodlim::jackknife; 1 - Kaplan-Meier without
competing events, Aalen-Johansen with competing events) and regressed on
the exposure (and optional adjustment) with a generalized linear model
and robust (sandwich) variance (Andersen & Pohar Perme 2010).
The result has, per exposure level, the standardized absolute risk (the
average predicted risk had everybody had that level, i.e. g-computation)
and the risk difference (link "identity") or risk ratio (link "log")
versus the reference.

**Usage**

```r
gen_risk(data, endpoints, compete = NULL, fup = setting("fup"), exposure = setting("exposure"), adjust = NULL, label = if (is.null(adjust)) "Crude" else "Adjusted", ref = setting("ref"), link = c("identity", "log"), weights = setting("weights"), index = setting("index"), scale = setting("scale"))
```

**Arguments**

| Argument | Description |
|---|---|
| `data` | Study data with <endpoint>EndDate and <endpoint>Status. |
| `endpoints` | Endpoint names. |
| `compete` | Competing endpoints, e.g. "death"; NULL = none (Kaplan-Meier). |
| `fup` | Follow-up times at which risks are estimated. |
| `exposure` | Exposure variable (factor/text). |
| `adjust` | Adjustment covariates; NULL = crude. |
| `label` | Analysis label, e.g. "Crude", "Adjusted". |
| `ref` | Reference level of the exposure. |
| `link` | "identity": risk differences; "log": risk ratios. |
| `weights` | Weight variable (e.g. "ipw"); used in the regression; NULL = unweighted. |
| `index, scale` | Index date and days per time unit. |

**Value**

Result table: analysis, endpoint, fup, exposure, level, n, events, risk, risk_lower, risk_upper (standardized absolute risk), measure ("RD"/"RR"), estimate, lower, upper, p. The models are in attribute "models".

**Example**

```r
rd <- dplyr::bind_rows(
  gen_risk(d, c("stroke", "bleed"), compete = "death"),                  # crude risk differences
  gen_risk(d, c("stroke", "bleed"), compete = "death",
           adjust = c("ageidate", "sex", "hfBidate")))                   # standardized (g-computation)
report(rd)
rr <- gen_risk(d, "stroke", compete = "death", fup = 5, adjust = "ageidate", link = "log")  # risk ratios
gen_risk(d, "death")                                                     # 1 - Kaplan-Meier, no competing risk
```

Defaults marked `setting(...)` come from `analysis_setup()`. Load the functions with
`source(file.path(analysismacropath, "analysis.R"))`.
