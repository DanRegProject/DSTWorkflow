# read_data()

## Overview

`read_data()` reads a parquet file saved with `save_data()`.

---

# Location

`mastercode/R/functions/read_data.R`

---

# Syntax

```r
read_data(name, dir = getOption("dst_work_dir"))
```

---

# Parameters

| Parameter | Description |
|-----------|-------------|
| **name** | File name without extension, e.g. `"diag_hf_all"` or `"mypop"`; case is ignored. |
| **dir** | Folder; default `getOption("dst_work_dir")`. |

---

# Output

A tibble. Stops with an error if the file does not exist.

---

# Examples

```r
mypop <- read_data("mypop")
hf    <- read_data("DIAG_HF_ALL")
```

---

# See also

`save_data()`
