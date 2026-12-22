# flowchart()

Apply exclusion criteria in sequence and keep the flowchart (Stata: genFlowline)

Each criterion is a named condition; persons fulfilling it (and not
excluded by an earlier criterion) are excluded. Missing values in a
condition do not exclude.

**Usage**

```r
flowchart(data, ..., by = NULL)
```

**Arguments**

| Argument | Description |
|---|---|
| `data` | Study data. |
| `...` | Exclusion criteria as "text" = condition, e.g. "Death before index" = deathdate < idate. |
| `by` | Optional grouping variable(s) for counts per group (e.g. the exposure). |

**Value**

The remaining data, with the flowchart table as attribute "flowchart" (get it with flow_table()).

## flow_table()

The flowchart table of data made with flowchart()

**Usage**

```r
flow_table(data)
```

**Example**

```r
d <- flowchart(studiept, by = "trt",
  "Index date outside inclusion period" = idate < inclstart | idate > inclend,
  "Death before or on index date"       = !is.na(deathdate) & deathdate <= idate)
report(flow_table(d))
```

Defaults marked `setting(...)` come from `analysis_setup()`. Load the functions with
`source(file.path(analysismacropath, "analysis.R"))`.
