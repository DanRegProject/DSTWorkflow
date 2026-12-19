# get_indicator()

## Overview

`get_indicator()` returns the definition of one indicator from `indicators`.
It is mainly used inside the other functions, but is handy for checking a
definition.

---

# Location

`mastercode/R/functions/get_indicator.R`

---

# Syntax

```r
get_indicator(type, name)
```

---

# Parameters

| Parameter | Description |
|-----------|-------------|
| **type** | Indicator type, e.g. `"DIAG"`; case is ignored. |
| **name** | Indicator name; case is ignored. |

---

# Output

A list with `type`, `name`, `short_txt`, `codes` (character vector), `icd8`,
`w`, `wdays` and `crit`. Stops if the indicator is not defined.

---

# Examples

```r
get_indicator("DIAG", "istroke")$codes    # "DI63" "DI64"
```

---

# See also

`add_indicator()`, `indicator_overview()`
