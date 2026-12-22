# table1()

table1

**Usage**

```r
table1(data, vars, by = setting("exposure"), weights = setting("weights"), labels = NULL, overall = TRUE, smd = TRUE)
```

**Example**

```r
t1 <- table1(d, c("sex", "ageidate:mean", "ageidate:median", "agegrp", "hfBidate"),
             labels = c(ageidate = "Age", hfBidate = "Heart failure"))
report(t1)
report(table1(d, c("sex", "hfBidate"), weights = "ipw"))   # balance after weighting
```

Defaults marked `setting(...)` come from `analysis_setup()`. Load the functions with
`source(file.path(analysismacropath, "analysis.R"))`.
