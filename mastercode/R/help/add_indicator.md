# add_indicator()

## Overview

`add_indicator()` defines an indicator: a named set of codes (diagnoses,
procedures, ATC codes, ...) for a datasource type, or, for the types `CPR`,
`OTH` and `LINK`, a criterion used when computing scores. The definitions are
kept in the object `indicators`.

The common indicators are in `mastercode/R/indicators/*.R`; study specific
ones in the study template's `local_indicators.R`.

Convention: diagnosis codes are written with the prefix `D` and in upper case
(e.g. `DI63`).

---

# Location

`mastercode/R/functions/add_indicator.R`

---

# Syntax

```r
add_indicator(
  type,
  name,
  short_txt = "",
  code,
  icd8  = NULL,
  w     = NA,
  wdays = NA,
  crit  = ""
)
```

---

# Parameters

| Parameter | Description |
|-----------|-------------|
| **type** | Datasource type (`head` in `add_datasource()`), e.g. `"DIAG"`, `"LMDB"`; or `"CPR"`, `"OTH"`, `"LINK"` for score definitions. Stored in upper case. |
| **name** | Indicator name; stored in upper case. Components of a score are named `<score>1`, `<score>2`, ... |
| **short_txt** | Short description (optional); used as label in `multico_score()` and in `indicator_overview()`. |
| **code** | Codes as prefixes, e.g. `"DI63 DI64"`. Use `"empty"` (or `""`) when there are no codes (`CPR`, `OTH`, `LINK`). |
| **icd8** | Optional ICD-8 codes, used when `get_data(icd8 = TRUE)`. |
| **w** | Weight in a score. `NA`: helper component, contributes 0. |
| **wdays** | Only events within this number of days before the index date count in `multico_score()`. |
| **crit** | For datasource types: restriction applied at extraction, e.g. `'diagtype == "B"'`. For `CPR`/`OTH`: R expression evaluated in `multico_score()`. For `LINK`: transformation of the summed score, using `score`. |

A definition with an existing type and name replaces it.

---

# Examples

```r
add_indicator(type = "DIAG", name = "hf",
              short_txt = "heart failure (inclusive cardiomyopathies)",
              code = "DI110 DI130 DI132 DI420 DI50 DI426 DI427 DI429")

add_indicator(type = "DIAG", name = "charlson1", short_txt = "Myocardial infarction",
              code = "DI21 DI22 DI23", icd8 = "410", w = 1)

add_indicator(type = "CPR", name = "lib_age75", short_txt = "Age >= 75",
              code = "empty", crit = "((indexdate - birthdate)/365.25) >= 75")

add_indicator(type = "OTH", name = "cha2ds2vasc1", short_txt = "Heart failure",
              code = "empty", w = 1,
              crit = "((HeartFailDiag > 0) + (HeartFailMedi > 0)) > 0")

add_indicator(type = "LINK", name = "segal", short_txt = "Segal frailty probability",
              code = "empty", crit = "1/(1+exp(-score))")
```

---

# See also

`get_indicator()`, `clone_indicator()`, `indicator_overview()`, `get_data()`, `multico_score()`

SAS equivalent: `%IndicatorDef` in `mastercode/SAS/macros/indicatorDef.sas`
