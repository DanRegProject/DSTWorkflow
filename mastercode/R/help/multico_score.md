# multico_score()

## Overview

`multico_score()` computes a multimorbidity score, risk score or a set of
composite indicators for each person and index date, from the definitions made
with `add_indicator()`. It is the R version of the SAS macro `%multicoscore`,
but computes the score on demand from the study's own extracts instead of a
pre-built population-wide database.

---

# Location

`mastercode/R/functions/multico_score.R` (internal helpers in `utilities.R`)

---

# Syntax

```r
multico_score(
  score,
  basedata,
  mcsdate         = "idate",
  period_start    = NULL,
  components      = NULL,
  inlib           = getOption("dst_work_dir"),
  popdata         = NULL,
  fetch           = TRUE,
  icd8            = TRUE,
  keep_components = TRUE,
  merge           = TRUE
)
```

---

# Parameters

| Parameter | Description |
|-----------|-------------|
| **score** | Score name, e.g. `"charlson"`. Used in the output variable names. |
| **basedata** | Study population with `pnr` and the index date; may hold several rows per `pnr`. |
| **mcsdate** | Name of the index date in `basedata` (SAS: `MCSDate`). |
| **period_start** | Optional name of a date variable in `basedata`; only events from this date count (SAS: `PeriodStart`). |
| **components** | `NULL`: indicators named `<score>1`, `<score>2`, ... One string: a regular expression on indicator names, e.g. `"^LIB_"`. Several strings: indicator names. |
| **inlib** | Folder with extracts (`<type>_<name>_all.parquet`) or a list from `get_data()`. |
| **popdata** | Optional population table (`pnr`, `birthdate`, `sex` or `koen`, ...). Default: `population_full_all` in `inlib`, else extracted. |
| **fetch** | `TRUE`: component data not found in `inlib` are extracted with `get_data()`. |
| **icd8** | Use ICD-8 codes when extracting (default `TRUE`, as in SAS). |
| **keep_components** | `TRUE`: also return one variable per component. |
| **merge** | `TRUE`: return `basedata` with the new variables; `FALSE`: only keys and new variables. |

---

# How components are evaluated

| Component type | Rule |
|----------------|------|
| Datasource types (`DIAG`, `LMDB`, ...) | Present if the indicator is observed on or before the index date, after `period_start` and within `wdays` days before the index date when set. Counts once with weight `w`. `crit` was applied at extraction. |
| `CPR`, `OTH` | `crit` is an R expression evaluated per person and index date; contribution = `w * crit` (`TRUE` = 1). A numeric `crit` (e.g. age) gives `w * value`. |

`crit` of `CPR`/`OTH` components may refer to:

- the index date as `indexdate` or `MCSDate`
- variables in `basedata` and in the population table (`birthdate`, `sex`, ...)
- other components of the score: `name` (`TRUE`/`FALSE`), `name_first`, `name_last` (first/last date before the index date)
- other scores by name, e.g. `charlson` or `HeartFailDiag`, which are computed first

Names are matched without regard to case. A component whose variables cannot
be found is skipped with a warning (e.g. Segal's "Admission past 6 mo" needs
`indate` in `basedata`). Components without weight (`w = NA`) contribute 0 but
can be used in other components' `crit` and are returned as variables.

If `sex` is not available but `koen` is, `sex` is derived as 1 = female
(`koen` 2), 0 = male.

---

# Link function

A transformation of the summed score (linear predictor) is defined in the same
file as the score, as an indicator of type `LINK` with the score's name, using
the variable `score` (SAS: `%let LINK<score> = ...`):

```r
add_indicator(type = "LINK", name = "segal", short_txt = "Segal frailty probability",
              code = "empty", crit = "1/(1+exp(-score))")
```

---

# Output

| Variable | Content |
|----------|---------|
| `<score><mcsdate>` | the score (after the link, if defined), e.g. `charlsonidate` |
| `<score>lp<mcsdate>` | linear predictor, only when a link is defined |
| `<component><mcsdate>` | value of each component, e.g. `charlson4idate`; if two components share a name across types the type is added, e.g. `cha2ds2vasc1_diagidate` |

---

# Examples

```r
studie <- multico_score("charlson", studie, mcsdate = "idate")
studie <- multico_score("cha2ds2vasc", studie, mcsdate = "idate")

# only events in the 5 years before the index date
studie$start5y <- studie$idate - 5 * 365.25
studie <- multico_score("charlson", studie, "idate", period_start = "start5y")

# own composite indicators defined in local_indicators.R
studie <- multico_score("lib", studie, "idate", components = "^LIB_")
```

---

# See also

`score_sets()`, `add_indicator()`, `get_data()`

SAS equivalent: `%multicoscore` / `%makemulticotables` in `mastercode/SAS/macros/multicoscore.sas`
