# trt_periods()

## Overview

`trt_periods()` reduces prescription data (e.g. from `get_data("LMDB", ...)`)
to periods of presumed continuous treatment per person and drug. It is the R
version of the SAS macro `%trtPeriods` (earlier `%reduceMediPeriods`).

---

# Location

`mastercode/R/functions/trt_periods.R` (internal helper `.trt_periods_core()` in `utilities.R`)

---

# Syntax

```r
trt_periods(
  indata, drug, type,
  name           = drug,
  bydrug         = FALSE,
  indexdate      = NULL,
  tabs_per_day   = NULL,                    # type 1
  std_dosage     = NULL, max_dosage = Inf,  # type 2
  min_dosage     = 0.1,
  inclusion_days = NULL,                    # type 3
  slipdays       = 1,
  slipscale      = 1.5,
  dosedata       = NULL,
  subset         = NULL,
  packsize = "packsize", npack = "npack", strnum = "strnum"
)
```

---

# Parameters

| Parameter | Description |
|-----------|-------------|
| **indata** | Prescriptions with `pnr`, `eksd` and the drug variable; type 1 and 2 also number of tablets per pack and number of packs, type 2 also strength. The default LMDB extract only has `pnr eksd atc`: add the variables with `get_data("LMDB", ..., getvar = "packsize npack strnum")` (names as in the master data). |
| **drug** | Variable identifying the drug, e.g. `"indicator"` (from `get_data()`) or `"atc"`. |
| **type** | `1` fixed dose, `2` variable (individual) dose, `3` fixed period, see Details. |
| **name** | Prefix of the output variables; default the value of `drug`, as in SAS. |
| **bydrug** | `FALSE` (default, as in SAS): all drugs in `indata` are one treatment, named by the drug values joined with `_`. `TRUE`: periods per drug. |
| **indexdate** | Optional index date, a variable in `indata` (one per pnr) or a `Date`. Adds Before/During/After indicators and period numbers. For several index dates per person use `merge_trt_periods()`. |
| **tabs_per_day** | Type 1: tablets per day. |
| **std_dosage**, **max_dosage**, **min_dosage** | Type 2: initial, maximum and minimum daily dose (WHO doses); a number or the name of a variable in `dosedata` or `indata`. |
| **inclusion_days** | Type 3: days covered from each purchase. |
| **slipdays** | Maximum extra days allowed between purchases. |
| **slipscale** | Extra days allowed in percent of the current period length; `NA` uses only `slipdays`. The grace period is `min(slipdays, length * slipscale / 100)`. |
| **dosedata** | Type 2: optional data frame with one row per pnr and individual dosage variables; persons not in `dosedata` are left out. |
| **subset** | Optional restriction of `indata`, an R expression or a string. |
| **packsize**, **npack**, **strnum** | Names of the variables with tablets per pack, number of packs and strength (WHO doses per tablet). |

---

# Details

Purchases of the same drug on the same day are added together. The first
purchase starts a period with end

- type 1: `start + tablets / tabs_per_day`
- type 2: `start + doses / std_dosage`
- type 3: `start + inclusion_days`

A later purchase continues the period if it is made no later than
`end + grace + 1`. Then

- type 1: `end = max(purchase, end) + tablets / tabs_per_day`; tablets left over are carried forward (`maxpack`)
- type 2: the daily dose is re-estimated as doses used so far / days so far, bounded by `min_dosage` and `max_dosage`; `end = start + all doses / daily dose`
- type 3: `end = purchase + inclusion_days`

Otherwise the period is closed at `end + grace` and a new one starts. Ends are
rounded down to whole days. The algorithm is identical to the SAS macro.

---

# Output

One row per period:

| Variable | Content |
|----------|---------|
| `pnr`, `<drug>` | person and drug (or the joined drug names) |
| `<indexdate>` | if given |
| `<name>start`, `<name>end` | period start and end |
| `nvisits` | number of pharmacy visits in the period |
| `maxpack` (type 1) | days of tablets available at most in the period |
| `dailydose` (type 2) | estimated daily dose |
| `<name>Before<indexdate>`, `<name>During<indexdate>`, `<name>After<indexdate>` | 1/0: period ended before, covers (start < index date <= end), starts on or after the index date |
| `<name>Period<indexdate>` | period number: -1, -2, ... backwards from the index date, 0 covering, 1, 2, ... after; without index date 1, 2, ... |

---

# Examples

```r
ace <- read_data("lmdb_ace_all")      # extracted with getvar = "packsize npack"
ace_per <- trt_periods(ace, drug = "indicator", type = 1, tabs_per_day = 1, name = "ace")

# fixed period of 90 days from each purchase, per ATC code
per <- trt_periods(lmdb, drug = "atc", type = 3, inclusion_days = 90, bydrug = TRUE, name = "atc")

# individual dose, between 0.5 and 2 WHO doses per day
per <- trt_periods(lmdb, "indicator", type = 2, std_dosage = 1,
                   min_dosage = 0.5, max_dosage = 2, name = "statin")
```

---

# See also

`join_trt_periods()`, `merge_trt_periods()`, `days_cov()`, `get_data()`

SAS equivalent: `%trtPeriods` in `mastercode/SAS/macros/adherencemacros.sas`
