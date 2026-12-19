# get_datasource()

## Overview

`get_datasource()` returns the definition of one datasource from `datasources`.
It is mainly used inside the other functions, but is handy for checking a
definition.

---

# Location

`mastercode/R/functions/get_datasource.R`

---

# Syntax

```r
get_datasource(head)
```

---

# Parameters

| Parameter | Description |
|-----------|-------------|
| **head** | Datasource identifier, e.g. `"DIAG"`; case is ignored. |

---

# Output

A list with `head`, `source`, `keytbl`, `datatbl`, `datatbl2`, `key`, `code`,
`date` and `select`. `source`, the table fields and `select` are list
elements holding a character vector (use `unlist()`). Stops if the datasource
is not defined.

---

# Examples

```r
ds <- get_datasource("DIAG")
unlist(ds$source)     # "LPR" "PRIV" "PSYK" "LPR3"
ds$date               # "start"
```

---

# See also

`add_datasource()`
