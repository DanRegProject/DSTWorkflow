# risksetmatch()

## Overview

`risksetmatch()` performs **risk set matching** of controls to cases, e.g. for
a case-control study or a matched cohort. It is the R version of the SAS macro
`%riskSetMatch`.

For each case (person and index date) controls are sampled at random among
persons who

- have the same sex,
- are born in the same year (or within `dif_birthyear` years),
- are alive and resident in Denmark at the index date, and
- are still at risk, i.e. have not had the case event themselves before the index date
  (a case can be a control for an earlier case),

and fulfil any further criteria (`match_vars`, `crit`).

The population and migration data are `population.parquet` and
`vandringer.parquet` from the master data (`step4_population.R`). All work is
done in DuckDB, so the population is not read into R.

---

# Location

`mastercode/R/functions/risksetmatch.R`

---

# Syntax

```r
risksetmatch(
  basedata,
  basedate,
  controls      = NULL,
  n_controls    = 5,
  dif_birthyear = 0,
  ajour         = Sys.Date(),
  match_vars    = NULL,
  crit          = NULL,
  timescale     = c("age", "calendar"),
  seed          = NULL,
  population    = "population",
  vandringer    = "vandringer",
  conn          = NULL
)
```

---

# Parameters

| Parameter | Description |
|-----------|-------------|
| **basedata** | Cases: data frame with `pnr` and the index date. Several rows per `pnr` (several index dates) are allowed. Other variables can be used in `match_vars` and `crit`. |
| **basedate** | Name of the index date variable, e.g. `"idate"`. |
| **controls** | Optional data frame with `pnr` (and variables for `match_vars`/`crit`) defining the control pool (SAS: `pop=`). `NULL`: everybody in the population table. |
| **n_controls** | Number of controls per case (SAS: `nControls`). |
| **dif_birthyear** | Allowed difference in birth year (SAS: `difbirthyear`). |
| **ajour** | Version date of population and migration data (`rec_in <= ajour <= rec_out`), default today (SAS: `ajour`). |
| **match_vars** | Variables that must be equal for case and control, e.g. `"region"`; from `basedata` for the case and from `controls` for the control. |
| **crit** | Further criteria with `a.` for the case and `b.` for the control, as in SAS, e.g. `"b.region <> 84"` or `"a.region = b.region"`. The case's index date is `a.<basedate>`; available control variables are those in `controls` plus `sex`, `birthdate`, `deathdate`. |
| **timescale** | `"age"` (default, as in SAS): the control is assessed at the same **age** as the case at the index date (control's birth date + case's age). `"calendar"`: the control is assessed at the case's index **date**. With `dif_birthyear = 0` the two differ by less than a year. |
| **seed** | Integer for reproducible sampling. `NULL`: a seed is drawn and written to the log, so the sample can be reproduced. |
| **population**, **vandringer** | Names of the tables in the master data. `vandringer = NULL`: residence is not checked. |
| **conn** | DuckDB connection; `NULL` uses the global `duck_conn` or creates it (see `get_data()`). |

---

# Output

A tibble with one row per case and per sampled control:

| Variable | Content |
|----------|---------|
| `pnr_case` | the case (matched set) |
| `pnr_control` | the case itself (`case = 1`) or a control |
| `<basedate>` | the case's index date |
| `case` | 1 for the case, 0 for controls |
| `n_risk` | number of eligible controls in the risk set |
| `match_vars` | the case's values |

As in SAS, the case is also identifiable by `pnr_case == pnr_control`. A case
with fewer eligible controls than `n_controls` gets all of them; the number
of such cases is written to the log. Cases without sex or birth date in the
population table at `ajour` are not matched (warning).

---

# Details

- **Sampling** is done by ordering the eligible controls of each case by a hash
  of seed, case and control. The result is therefore reproducible with the
  same seed and data, also when DuckDB runs in parallel.
- **Alive**: `deathdate` after the assessment date.
- **Resident**: the assessment date lies in a residence period of
  `vandringer` (`indv_dato < date < udv_dato`), or the person has no
  migrations.
- **At risk**: the control's own (earliest) index date in `basedata` is after
  the assessment date, or the control is not a case.
- A control is sampled at most once per case, but may be control for several cases.

---

# Examples

```r
cases <- read_data("basepop") %>% group_by(pnr) %>% summarise(idate = min(idate))

# 5 sex- and birth year-matched controls per case
mp <- risksetmatch(cases, "idate", n_controls = 5, seed = 20261221)

# +/- 1 birth year, 10 controls, controls assessed at the case's calendar date
mp <- risksetmatch(cases, "idate", n_controls = 10, dif_birthyear = 1,
                   timescale = "calendar", seed = 1)

# controls from a specific population, matched on region
mp <- risksetmatch(cases_with_region, "idate", controls = region_pop,
                   match_vars = "region", seed = 2)

# study population for merge_data() / multico_score()
studie <- mp %>% transmute(pnr = pnr_control, idate, case, setid = pnr_case)
```

In the study template the matching is switched on with `riskset$use <- TRUE` in
`00_config.R`; `01_querydata.R` then saves `matchpop` and extends `mypop` with
the controls, and `02_makedata.R` builds `studie` from `matchpop`.

---

# Differences from the SAS version

- Residence is checked against the residence periods made by
  `step4_population.R` (`indv_dato < date < udv_dato`). The SAS condition
  (`udv_dato <= date < indv_dato`) never excluded anyone with that table structure.
- A control is sampled at most once per case (in SAS a person with several
  migration rows could be sampled twice for the same case).
- Cases with several index dates are matched per index date.
- `timescale = "calendar"` is new; the default `"age"` is the SAS behaviour.

---

# See also

`get_data()`, `merge_data()`, `multico_score()`

SAS equivalent: `%riskSetMatch` in `mastercode/SAS/macros/risksetmatch.sas` (see `risksetmatch.md` there)
