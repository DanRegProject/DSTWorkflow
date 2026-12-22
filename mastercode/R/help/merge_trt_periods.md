# merge_trt_periods()

## Overview

`merge_trt_periods()` adds, for each person and index date in a study
population, the treatment period before, at and after the index date. It is
the R version of the SAS macro `%mergetrtPeriods`.

---

# Location

`mastercode/R/functions/merge_trt_periods.R`

---

# Syntax

```r
merge_trt_periods(basedata, perdata, indexdate, pervar, postfix = "")
```

---

# Parameters

| Parameter | Description |
|-----------|-------------|
| **basedata** | Study population with `pnr` and the index date; several rows per `pnr` (index dates) allowed. |
| **perdata** | Periods with `pnr`, `<pervar>start`, `<pervar>end`, from `trt_periods()` or `join_trt_periods()`. |
| **indexdate** | Name of the index date in `basedata`. |
| **pervar** | Prefix of the period variables. |
| **postfix** | Text added to the new variable names. |

---

# Output

`basedata` with:

| Variable | Content |
|----------|---------|
| `<pervar>stbe<indexdate><postfix>`, `<pervar>enbe...` | start/end of the last period ending before the index date |
| `<pervar>stdu<indexdate><postfix>`, `<pervar>endu...` | start/end of the period covering the index date (start <= index date <= end) |
| `<pervar>staf<indexdate><postfix>`, `<pervar>enaf...` | start/end of the first period starting after the index date |

Variables from an earlier run with the same names are replaced. If
overlapping periods cover the index date, the earliest is used with a
warning; join overlapping periods first with `join_trt_periods()`.

---

# Examples

```r
studie <- merge_trt_periods(studie, ace_per, indexdate = "idate", pervar = "ace")
# -> acestbeidate, aceenbeidate, acestduidate, aceenduidate, acestafidate, aceenafidate
```

---

# See also

`trt_periods()`, `join_trt_periods()`, `days_cov()`, `merge_data()`

SAS equivalent: `%mergetrtPeriods` in `mastercode/SAS/macros/adherencemacros.sas`
