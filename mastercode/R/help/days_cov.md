# days_cov()

## Overview

`days_cov()` computes adherence measures: the number of days covered by
treatment periods in a window before or after the index date, and the
proportion of days covered (PDC). It is the R version of the SAS macro
`%DaysCov`.

---

# Location

`mastercode/R/functions/days_cov.R`

---

# Syntax

```r
days_cov(basedata, perdata, indexdate, days, pervar, outvar,
         censor = NULL, pdc = TRUE, merge = TRUE)
```

---

# Parameters

| Parameter | Description |
|-----------|-------------|
| **basedata** | Study population with `pnr` and the index date. |
| **perdata** | Periods with `pnr`, `<pervar>start`, `<pervar>end`. |
| **indexdate** | Name of the index date in `basedata`. |
| **days** | Window in days: negative = before the index date `[index + days, index]`, positive = after `[index, index + days]`. |
| **pervar** | Prefix of the period variables. |
| **outvar** | Name of the new variable with days covered. |
| **censor** | For `days > 0`: optional date variable in `basedata` ending the window, e.g. end of follow-up (SAS: `pop_out`). |
| **pdc** | `TRUE`: also `<outvar>_pdc` = days covered / window length. |
| **merge** | `TRUE`: return `basedata` with the new variables (SAS: `join=TRUE`); `FALSE`: only `pnr`, index date and new variables. |

---

# Details

For each period overlapping the window, the covered days are
`min(end, window end) - max(start, window start)`, as in SAS, and they are
summed per person and index date. Overlapping periods are counted twice;
join them first with `join_trt_periods()` when several drugs are combined.
Persons without periods in the window get 0 (SAS: missing).

---

# Output

`<outvar>` (days covered) and, with `pdc = TRUE`, `<outvar>_pdc` (proportion of
days covered, 0-1). A PDC of at least 0.8 is a common definition of adherence.

---

# Examples

```r
# days covered and PDC in the first year after the index date, censored at end of follow-up
studie <- days_cov(studie, ras_per, "idate", days = 365, pervar = "ras",
                   outvar = "ras_cov365", censor = "pop_out")
studie$ras_adherent <- studie$ras_cov365_pdc >= 0.8

# exposure in the 180 days before the index date
studie <- days_cov(studie, ace_per, "idate", days = -180, pervar = "ace", outvar = "ace_cov180b")
```

---

# See also

`trt_periods()`, `join_trt_periods()`, `merge_trt_periods()`

SAS equivalent: `%DaysCov` in `mastercode/SAS/macros/adherencemacros.sas`
