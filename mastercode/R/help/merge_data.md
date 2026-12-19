# merge_data()

## Overview

`merge_data()` is the R version of the SAS macros `%merge()` / `%reduce()`.
It joins extracted indicator data to the study population and reduces it to
one row per person and index date, with the first and last value before the
index date and the first value after.

The study population may hold several rows per `pnr`, one per index date;
each row gets its own values.

---

# Location

`mastercode/R/functions/merge_data.R` (internal helpers in `utilities.R`)

---

# Syntax

```r
merge_data(
  basedata,
  sets,
  type,
  indexdate  = NULL,
  datevar    = NULL,
  invar,
  outvar     = NULL,
  subset     = NULL,
  postfix    = "",
  comp_index = "LT",
  inlib      = getOption("dst_work_dir")
)
```

---

# Parameters

| Parameter | Description |
|-----------|-------------|
| **basedata** | Study population with `pnr` and the index date variable. |
| **sets** | Indicator names, e.g. `"hf ihd"`. The names are used as written in the new variable names. An empty list does nothing. |
| **type** | Datasource type, e.g. `"DIAG"`. |
| **indexdate** | Name of the index date in `basedata`. `NULL`: only the first value per `pnr`. |
| **datevar** | Date variable in the extracted data. Default: the datasource's `date`. |
| **invar** | Variables to reduce, e.g. `"start slut prioritet"`. Missing variables are skipped with a warning. |
| **outvar** | Optional new names for `invar` (same length). Only needed for short names, e.g. before export to Stata (max. 32 characters). |
| **subset** | Restriction before reduction, as an R expression (`diagtype %in% c("A","B")`) or a string. May refer to the index date. |
| **postfix** | Text added to the indicator name in the new variable names. |
| **comp_index** | `"LT"` (default): events on the index date count as before. `"LE"`: events on the index date count as after (typical for prescriptions). |
| **inlib** | Folder with `<type>_<set>_all.parquet` (from `save_data()`), or a list as returned by `get_data()`. |

---

# Output

`basedata` with, for each indicator and variable:

| Variable | Content |
|----------|---------|
| `<set><postfix>FI<var>Be<indexdate>` | first value on or before the index date |
| `<set><postfix>LA<var>Be<indexdate>` | last value on or before the index date |
| `<set><postfix><var>AF<indexdate>` | first value after the index date |

Without index date only `<set><postfix><var>AF`. Names are identical to the
SAS version; variables from an earlier run with the same names are replaced.
Each new variable has a label.

---

# Examples

```r
studie <- merge_data(studie, sets = "hf ihd", type = "DIAG",
                     indexdate = "idate", datevar = "start",
                     invar = "start slut", postfix = "B",
                     subset = diagtype %in% c("A", "B"))
# -> hfBFIstartBeidate, hfBLAstartBeidate, hfBstartAFidate, ...

studie <- merge_data(studie, sets = "ace loop", type = "LMDB",
                     indexdate = "idate", invar = "eksd", comp_index = "LE")
```

---

# See also

`get_data()`, `save_data()`, `multico_score()`

SAS equivalent: `%merge()` in `mastercode/SAS/macros/mergegeneric.sas` (see `merge_help.md`)
