# save_data()

## Overview

`save_data()` saves a named list of data frames as parquet files, one file per
element, named after the element in lower case. It is typically used on the
result of `get_data()`.

---

# Location

`mastercode/R/functions/save_data.R`

---

# Syntax

```r
save_data(data_list, dir = getOption("dst_work_dir"))
```

---

# Parameters

| Parameter | Description |
|-----------|-------------|
| **data_list** | Named list of data frames, e.g. the result of `get_data()` or `list(studie = studie)`. An empty list does nothing. |
| **dir** | Folder; default `getOption("dst_work_dir")`, set in the study template's `00_config.R`. Created if missing. |

---

# Output

The list, invisibly. Files: `<name in lower case>.parquet`, e.g.
`diag_hf_all.parquet`. Each save is written to the log with `log_message()`.

---

# Examples

```r
save_data(get_data("DIAG", "hf ihd"))     # diag_hf_all.parquet, diag_ihd_all.parquet
save_data(list(studie = studie))          # studie.parquet
```

---

# See also

`read_data()`, `get_data()`
