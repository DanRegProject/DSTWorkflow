# gen_endpoints()

Generate endpoint variables <name>EndDate and <name>Status (Stata: genEndpoint)

Each endpoint is given as name = date variable(s) of the event. The end
date is the first of the event date(s), the death date and the end of
study (censoring); the status is 1 if the period ends with the event.
"death" among the dates means that death is part of the (combined) endpoint.

**Usage**

```r
gen_endpoints(data, ..., death_date = "deathdate", censor_date = "censurdate")
```

**Arguments**

| Argument | Description |
|---|---|
| `data` | Study data. |
| `...` | Endpoints, e.g. stroke = "strokedateafidate", mace = c("midateafidate", "strokedateafidate"), macedeath = c("midateafidate", "strokedateafidate", "death"), death = "death". |
| `death_date` | Date of death variable. |
| `censor_date` | Date of end of follow-up variable (e.g. min(emigration, study end)). |

**Value**

data with <name>EndDate (Date) and <name>Status (0/1) for each endpoint.

**Example**

```r
studiept <- gen_endpoints(studiept,
  stroke    = "strokeBstartAFidate",
  mace      = c("miBstartAFidate", "strokeBstartAFidate"),
  macedeath = c("miBstartAFidate", "strokeBstartAFidate", "death"),
  death     = "death")
# gives strokeEndDate, strokeStatus, maceEndDate, maceStatus, ...
```

Defaults marked `setting(...)` come from `analysis_setup()`. Load the functions with
`source(file.path(analysismacropath, "analysis.R"))`.
