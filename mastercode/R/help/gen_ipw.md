# gen_ipw()

Propensity score and IPT weights for a binary exposure

The propensity score is estimated by logistic regression of the exposure
(not the reference level) on the covariates.

**Usage**

```r
gen_ipw(data, covariates, exposure = setting("exposure"), ref = setting("ref"), estimand = c("ATE", "ATT"), stabilize = TRUE, trim = NULL, name = "ipw")
```

**Arguments**

| Argument | Description |
|---|---|
| `data` | Study data. |
| `covariates` | Covariates of the propensity model (Stata: $PVAR), e.g. c("age", "sex", "hf", "diabetes"). |
| `exposure` | Exposure variable with two levels. |
| `ref` | Reference (untreated) level. |
| `estimand` | "ATE" (average treatment effect) or "ATT" (on the treated). |
| `stabilize` | TRUE: stabilized weights (mean about 1). |
| `trim` | Optional quantiles, e.g. c(0.01, 0.99), at which weights are truncated. |
| `name` | Name of the weight variable; the propensity score is <name>_ps. |

**Value**

data with the propensity score and the weights; the model in attribute "ps_model".

## plot_ps()

Distribution of propensity scores or weights by exposure group

**Usage**

```r
plot_ps(data, var = "ipw_ps", exposure = setting("exposure"), file = NULL)
```

**Arguments**

| Argument | Description |
|---|---|
| `data` | Data from gen_ipw(). |
| `var` | Variable to plot, e.g. "ipw_ps" or "ipw". |
| `exposure` | Exposure variable. |
| `file` | Optional file name for .png/.pdf in the output folder. |

**Example**

```r
d <- gen_ipw(d, c("ageidate", "sex", "hfBidate", "diabetesBidate"), estimand = "ATE")
summary(d$ipw)
plot_ps(d, "ipw_ps", file = "propensity_score")
analysis_setup(weights = "ipw")      # weighted analyses from here
report(table1(d, c("ageidate:mean", "sex", "hfBidate")))
```

Defaults marked `setting(...)` come from `analysis_setup()`. Load the functions with
`source(file.path(analysismacropath, "analysis.R"))`.
