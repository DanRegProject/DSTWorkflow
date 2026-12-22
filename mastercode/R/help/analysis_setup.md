# analysis_setup()

Set the analysis settings of the study (Stata: globals)

The analysis functions take their defaults from these settings, so the
calls in the report only state what differs. Settings not given keep
their current value; call without arguments to see the settings.

**Usage**

```r
analysis_setup(index, exposure, ref, fup, scale, per, adjust, weights, few, name, outdir, store)
```

**Arguments**

| Argument | Description |
|---|---|
| `index` | Index date variable (Stata: $index). |
| `exposure` | Exposure / grouping variable (Stata: $BGRP). |
| `ref` | Reference level of the exposure (Stata: $Ref). |
| `fup` | Follow-up times, in units of 'scale' (Stata: $FUP), e.g. c(1, 2.5, 5). |
| `scale` | Days per time unit: 365.25 = years. |
| `per` | Rates per 'per' time units (e.g. 100 person-years). |
| `adjust` | Covariates for adjusted analyses (Stata: $ADJ). |
| `weights` | Weight variable, e.g. "ipw" (Stata: $weight); NULL = none. |
| `few` | Counts below this are masked in reports and exports (Stata: $fewdata). |
| `name` | Name of the analysis/report, used in stored results (Stata: $repname). |
| `outdir` | Folder for figures and export files (Stata: $LocalOutDir). |
| `store` | File for stored results (Stata: rates.dta, cox.dta ...), .rds. |

**Value**

The settings (invisibly).

**Example**

```r
analysis_setup(index = "idate", exposure = "trt", ref = "Standard",
               fup = c(1, 2.5, 5), outdir = out_dir,
               store = file.path(data_dir, "results.rds"))
analysis_setup(weights = "ipw")     # change one setting later
analysis_setup()                    # show the settings
setting("fup")                      # one setting
```

Defaults marked `setting(...)` come from `analysis_setup()`. Load the functions with
`source(file.path(analysismacropath, "analysis.R"))`.
