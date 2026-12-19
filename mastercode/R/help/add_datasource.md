# add_datasource()

## Overview

`add_datasource()` defines a datasource: which parquet tables hold a kind of
register data, how they are joined, and which variables hold the code and the
date. The definitions are kept in the object `datasources` and used by
`get_data()`, `get_full()`, `merge_data()` and `multico_score()`.

The common datasources are defined in `mastercode/R/common.R`; study specific
ones in the study template's `local_datasources.R`.

---

# Location

`mastercode/R/functions/add_datasource.R`

---

# Syntax

```r
add_datasource(
  head,
  source,
  keytbl,
  datatbl  = "",
  datatbl2 = "",
  key      = "",
  code     = "",
  date     = "",
  select   = ""
)
```

---

# Parameters

| Parameter | Description |
|-----------|-------------|
| **head** | Short identifier, used as `type` in `add_indicator()`, `get_data()` etc., e.g. `"DIAG"`. |
| **source** | Source(s), e.g. `"LPR PRIV PSYK LPR3"`. Each source is searched by `get_data()` and tagged in the variable `source`. |
| **keytbl** | Table(s) with `pnr`, one per source (or one for all). Table name = parquet folder/file name; year split tables may be given without the year. |
| **datatbl** | Optional table(s) with data, joined to `keytbl` by `key`. |
| **datatbl2** | Optional further table(s), joined to `keytbl` by `key`. |
| **key** | Variable linking `keytbl`, `datatbl` and `datatbl2`, e.g. `"kontakt_id"`. |
| **code** | Variable with the codes searched by indicators, e.g. `"diag"`. |
| **date** | Date variable used for date restriction and in `merge_data()`/`multico_score()`. |
| **select** | Default variables extracted; empty = all. `get_data(getvar = )` adds to these. |

A definition with an existing `head` replaces it.

---

# Examples

```r
add_datasource(head = "DIAG", source = "LPR PRIV",
               keytbl = "lpr_adm priv_adm", datatbl = "lpr_diag priv_diag",
               key = "kontakt_id", code = "diag", date = "start",
               select = "pnr start slut diag diagtype")

add_datasource(head = "DOD", source = "DOD", keytbl = "dod")   # all variables
```

---

# See also

`get_datasource()`, `add_indicator()`, `get_data()`

SAS equivalent: `%DatasourceDef` in `mastercode/SAS/common.sas`
