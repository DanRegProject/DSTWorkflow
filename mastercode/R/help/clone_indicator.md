# clone_indicator()

## Overview

`clone_indicator()` copies an existing indicator to a new type and/or name,
optionally with another text, weight, window or criterion. It is used to reuse
code lists, e.g. the heart failure diagnoses as a component of CHA2DS2-VASc.

---

# Location

`mastercode/R/functions/clone_indicator.R`

---

# Syntax

```r
clone_indicator(
  from_type,
  from_name,
  to_type   = from_type,
  to_name,
  short_txt = NULL,
  w         = NULL,
  wdays     = NULL,
  crit      = NULL
)
```

---

# Parameters

| Parameter | Description |
|-----------|-------------|
| **from_type**, **from_name** | The indicator copied. |
| **to_type** | Type of the copy; default the same. |
| **to_name** | Name of the copy. |
| **short_txt**, **w**, **wdays**, **crit** | New values; `NULL` keeps the original's. |

Codes and ICD-8 codes are always copied.

---

# Examples

```r
clone_indicator(from_type = "DIAG", from_name = "HFStr",
                to_name = "HeartFailDiag1", w = 1)          # from HFDiabHyp_codes.R
clone_indicator(from_type = "DIAG", from_name = "hf", to_name = "hfstudie",
                short_txt = "Heart failure, study definition")
```

---

# See also

`add_indicator()`
