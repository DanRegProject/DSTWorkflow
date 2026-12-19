# get_data()

## Overview

`get_data()` is the R version of the generic SAS extraction macro `%get()`.
It retrieves register events matching one or more indicators from the master
data stored as parquet, and returns one analysis-ready table per indicator.

The function works directly on the metadata defined with `add_datasource()`
(object `datasources`) and `add_indicator()` (object `indicators`). The user
does not need to know how the source tables are joined: key table, data
table(s), code and date variables are taken from the datasource definition.

All data management (joins, code and date filters, population restriction,
column selection) is done in SQL by DuckDB directly on the parquet files; only
the result is read into R.

---

# Location

`mastercode/R/functions/get_data.R` (internal helpers in `utilities.R`)

---

# Syntax

```r
get_data(
  type,
  indicators,
  in_data         = NULL,
  from_date       = NULL,
  to_date         = NULL,
  getvar          = NULL,
  icd8            = FALSE,
  out_datapostfix = "ALL",
  max_rows        = NA,
  conn            = NULL
)
```

---

# Parameters

| Parameter | Description |
|-----------|-------------|
| **type** | Datasource type (`head` in `add_datasource()`), e.g. `"DIAG"`, `"OPR"`, `"LMDB"`. Indicators must be defined with the same type. |
| **indicators** | Indicator names: `"hf ihd"`, `c("hf", "ihd")` or `c("hf ihd", "loop")`. Case is ignored. |
| **in_data** | Optional data frame with the variable `pnr`. Only these persons are extracted. |
| **from_date** | Optional lower date bound (`Date`) on the datasource date variable. |
| **to_date** | Optional upper date bound. Defaults to today when `from_date` is given. |
| **getvar** | Extra variables added to the datasource's default `select`; `"*"` gives all variables of all joined tables. |
| **icd8** | `TRUE`: the indicators' ICD-8 codes are searched as well (SAS: `icd8=TRUE`). |
| **out_datapostfix** | Postfix of the result names, default `"ALL"`. |
| **max_rows** | Maximum rows per source query, `NA` = all. Useful while testing (SAS: `sqlmax`). |
| **conn** | DuckDB connection. `NULL` uses the global `duck_conn` or creates it. |

---

# Configuration

```r
options(dst_parquet_path = "E:/ProjektDB/.../Masterdata/Data/parquet/master",
        verbose_findrows = FALSE)   # TRUE prints the generated SQL
```

Every sub folder (a dataset, possibly hive partitioned) and every `*.parquet`
file in `dst_parquet_path` is registered as a DuckDB view named after the
folder/file in lower case. Year split tables (`lpr_adm2010`, `lpr_adm2011`,
...) are in addition combined into one view without the year (`lpr_adm`),
mirroring the prefix search in `%findrows`.

---

# Details

- For each source of the datasource (e.g. `LPR PRIV PSYK LPR3`) one query is
  made for all indicators with codes. A row matching several indicators (e.g.
  `DI21` in both `miall` and `charlson1`) is returned once for each.
- Codes are matched as prefixes on the upper-cased code variable
  (SAS: `upcase(code) like 'VAL%'`).
- `crit` of an indicator (e.g. `diagtype == "B"`) is applied to that
  indicator only. Double-quoted strings, `&` and `|` are translated to SQL.
- A source whose tables are missing is skipped with a warning.
- Identical rows are removed; rows are sorted by `pnr`, date and code.
- An indicator without codes (as used by `get_full()`) extracts all rows.

---

# Output

A named list with one tibble per indicator found, named
`<TYPE>_<INDICATOR>_<POSTFIX>`, e.g. `DIAG_HF_ALL`. Each tibble holds the
selected variables plus `source` (e.g. `lpr`) and `indicator`.

---

# Examples

```r
res <- get_data("DIAG", "hf ihd", from_date = as.Date("1995-01-01"))
names(res)                      # "DIAG_HF_ALL" "DIAG_IHD_ALL"

# restricted to a population, with ICD-8 codes and extra variables
res <- get_data("DIAG", c("istroke", "tia"), in_data = mypop,
                icd8 = TRUE, getvar = "diagtype")

# prescriptions, test run on 1000 rows per source
res <- get_data("LMDB", "ace loop", max_rows = 1000)
save_data(res)
```

---

# See also

`get_full()`, `merge_data()`, `save_data()`, `add_datasource()`, `add_indicator()`

SAS equivalent: `%get()` in `mastercode/SAS/macros/getgeneric.sas`
