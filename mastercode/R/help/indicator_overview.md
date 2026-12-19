# indicator_overview()

## Overview

`indicator_overview()` gives an overview of the indicators in `indicators`,
selected by type, name or code, and can write it to Excel. It is used in the
study template to document the codes used in a study
(`out/indicatorlist.xlsx`; SAS: `%makedoc` / `%create_datalist`).

---

# Location

`mastercode/R/functions/indicator_overview.R` (Excel writer in `utilities.R`)

---

# Syntax

```r
indicator_overview(
  type    = NULL,
  name    = NULL,
  code    = NULL,
  long    = FALSE,
  file    = NULL,
  by_type = TRUE,
  ind     = indicators
)
```

---

# Parameters

| Parameter | Description |
|-----------|-------------|
| **type** | `NULL` (all) or types, e.g. `"DIAG"` or `c("DIAG", "LMDB")`. |
| **name** | `NULL` or a regular expression on the name, e.g. `"^LIB_"`. |
| **code** | `NULL` or a regular expression on the codes, e.g. `"^DI6"`. |
| **long** | `FALSE`: one row per indicator, codes in one cell. `TRUE`: one row per code (requires `tidyr`). |
| **file** | `NULL` or path to an `.xlsx` file to write (uses `openxlsx`, else `writexl`). |
| **by_type** | `TRUE`: one sheet per type in addition to the sheet with all. |
| **ind** | The indicator table; default the global `indicators`. |

---

# Output

A tibble with the overview (invisibly when written to file).

---

# Examples

```r
indicator_overview(type = "DIAG")
indicator_overview(code = "^DI6")
indicator_overview(name = "^(CHARLSON|SEGAL)[0-9]*$", file = "scores.xlsx")
indicator_overview(type = "DIAG", long = TRUE)
```

---

# See also

`add_indicator()`, `get_indicator()`
