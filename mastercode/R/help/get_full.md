# get_full()

## Overview

`get_full()` extracts all rows and all variables of a datasource for a
population. It replaces the SAS macro `%subsetdata`, but uses `get_data()`,
so key table and data tables are joined as defined with `add_datasource()`.

---

# Location

`mastercode/R/functions/get_full.R`

---

# Syntax

```r
get_full(type, in_data = NULL, ...)
```

---

# Parameters

| Parameter | Description |
|-----------|-------------|
| **type** | Datasource type, e.g. `"BEF"`, `"LMDB"`, `"DIAG"`. |
| **in_data** | Data frame with `pnr`; only these persons are extracted. `NULL` = everybody. |
| **...** | Further arguments to `get_data()`, e.g. `from_date`, `max_rows`. |

---

# Details

An indicator `FULL` without codes is defined for the type with
`add_indicator()`, and `get_data(type, "FULL", getvar = "*")` is called.
For datasources with data tables (e.g. `DIAG`: `lpr_adm` joined with
`lpr_diag`) the result is the joined table; contacts without a row in the
data table are not included.

---

# Output

A list with one tibble named `<TYPE>_FULL_ALL`, e.g. `LMDB_FULL_ALL`.

---

# Examples

```r
pop <- read_data("mypop")
save_data(get_full("BEF", in_data = pop))     # bef_full_all.parquet
save_data(get_full("LMDB", in_data = pop))
```

---

# See also

`get_data()`, `save_data()`

SAS equivalent: `%subsetdata` in `mastercode/SAS/macros/subsetdata.sas`
