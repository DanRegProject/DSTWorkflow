# score_sets()

## Overview

`score_sets()` lists the indicators that must be extracted to compute one or
more scores with `multico_score()`, grouped by datasource type. Scores that a
score refers to in `crit` (e.g. `charlson` in Segal, `HeartFailDiag` in
CHA2DS2-VASc) are included.

---

# Location

`mastercode/R/functions/score_sets.R`

---

# Syntax

```r
score_sets(scores)
```

---

# Parameters

| Parameter | Description |
|-----------|-------------|
| **scores** | Score names, e.g. `c("charlson", "cha2ds2vasc")` or `"charlson segal"`. |

---

# Output

A named list by type (e.g. `DIAG`, `LMDB`) of indicator names. `CPR`, `OTH`
and `LINK` components are not included, as they need no extraction.

---

# Examples

```r
s <- score_sets(c("segal", "cha2ds2vasc"))
for (tp in names(s)) save_data(get_data(tp, s[[tp]], in_data = mypop, icd8 = TRUE))
```

---

# See also

`multico_score()`, `get_data()`
