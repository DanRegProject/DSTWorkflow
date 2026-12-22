# join_trt_periods()

## Overview

`join_trt_periods()` makes treatment periods with **any** of several drugs: the
union of the periods from `trt_periods()`. It is the R version of the SAS
macro `%jointrtPeriods`.

---

# Location

`mastercode/R/functions/join_trt_periods.R`

---

# Syntax

```r
join_trt_periods(periods, name)
```

---

# Parameters

| Parameter | Description |
|-----------|-------------|
| **periods** | Named list of period data frames; the name of each element is the prefix of its variables `<name>start` / `<name>end`, e.g. `list(ace = ace_per, arb = arb_per)`. |
| **name** | Prefix of the joined period variables. |

---

# Details

Periods are sorted by start; a period starting on or before the end of the
current joined period is added to it. A period starting the day after
another ends is kept separate, as in SAS.

---

# Output

A tibble with `pnr`, `<name>start`, `<name>end`, one row per joined period.

---

# Examples

```r
ace_per <- trt_periods(ace, "indicator", 1, tabs_per_day = 1, name = "ace")
arb_per <- trt_periods(arb, "indicator", 1, tabs_per_day = 1, name = "arb")
ras_per <- join_trt_periods(list(ace = ace_per, arb = arb_per), name = "ras")
```

---

# See also

`trt_periods()`, `merge_trt_periods()`, `days_cov()`

SAS equivalent: `%jointrtPeriods` in `mastercode/SAS/macros/adherencemacros.sas`
