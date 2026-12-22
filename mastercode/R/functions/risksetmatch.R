# ============================================================================
# DST Workflow - risksetmatch()
# Risk set sampling of matched controls (SAS: %riskSetMatch)
# Help: mastercode/R/help/risksetmatch.md
# Internal helper functions are in utilities.R
# ============================================================================

#' Risk set matching of controls to cases (SAS: %riskSetMatch)
#'
#' For each case (pnr and index date) controls are sampled at random among
#' persons of the same sex and birth year (+/- dif_birthyear) who at the
#' case's index date are alive, resident in Denmark and still at risk, i.e.
#' have not (yet) had the case event themselves. Uses population.parquet and
#' vandringer.parquet from the master data (step4_population.R).
#'
#' @param basedata       Cases: data frame with pnr and the index date; may hold
#'                       several rows per pnr (one per index date). Other variables
#'                       can be used in match_vars and crit.
#' @param basedate       Name of the index date variable in basedata, e.g. "idate".
#' @param controls       Optional data frame with pnr (and variables for match_vars /
#'                       crit) defining the control pool (SAS: pop=). NULL = everybody
#'                       in the population table.
#' @param n_controls     Number of controls per case (SAS: nControls).
#' @param dif_birthyear  Allowed difference in birth year (SAS: difbirthyear).
#' @param ajour          Date of the version of population and migration data
#'                       (SAS: ajour), default today.
#' @param match_vars     Variables that must be equal for case and control, e.g.
#'                       "region"; taken from basedata (case) and controls (control).
#' @param crit           Further criteria as an SQL/R condition with a. for the case
#'                       and b. for the control (as in SAS), e.g. "b.region <> 84".
#'                       The index date is a.<basedate>.
#' @param timescale      "age" (default, as in SAS): the control is assessed at the
#'                       same age as the case at the index date. "calendar": the
#'                       control is assessed at the case's index date.
#' @param seed           Integer for reproducible sampling. NULL: a seed is drawn and
#'                       reported in the log.
#' @param population     Name of the population table in the master data.
#' @param vandringer     Name of the migration table in the master data (NULL: no
#'                       check of residence).
#' @param conn           DuckDB connection (NULL = global duck_conn or a new one).
#' @return tibble with pnr_case, pnr_control, <basedate>, case (1 = the case itself,
#'         0 = control), n_risk (number of eligible controls) and match_vars.
#'         Cases are also identifiable by pnr_case == pnr_control (as in SAS).
risksetmatch <- function(
    basedata,
    basedate,
    controls       = NULL,
    n_controls     = 5,
    dif_birthyear  = 0,
    ajour          = Sys.Date(),
    match_vars     = NULL,
    crit           = NULL,
    timescale      = c("age", "calendar"),
    seed           = NULL,
    population     = "population",
    vandringer     = "vandringer",
    conn           = NULL
) {
  timer("risksetmatch", "start")
  timescale <- match.arg(timescale)

  # -- 1. Validate inputs ------------------------------------------------
  basedata <- as.data.frame(basedata)
  if (!all(c("pnr", basedate) %in% names(basedata)))
    stop("risksetmatch: basedata must contain pnr and '", basedate, "'.")
  match_vars <- normalize_vec(match_vars)
  for (v in match_vars) {
    if (!v %in% names(basedata)) stop("risksetmatch: match variable '", v, "' not in basedata.")
    if (!is.null(controls) && !v %in% names(controls))
      stop("risksetmatch: match variable '", v, "' not in controls.")
  }
  if (is.null(seed)) seed <- sample.int(.Machine$integer.max, 1L)
  seed  <- as.integer(seed)
  ajour <- as.character(as.Date(ajour))
  log_message(sprintf("risksetmatch: %d controls per case, dif_birthyear = %d, timescale = %s, ajour = %s, seed = %d",
                      as.integer(n_controls), as.integer(dif_birthyear), timescale, ajour, seed))

  conn <- .ensure_duckdb(conn)
  .assert_table_exists(conn, population, context = "risksetmatch")
  use_vnds <- !is.null(vandringer) && tolower(vandringer) %in% tolower(DBI::dbListTables(conn))
  if (!is.null(vandringer) && !use_vnds)
    warning("risksetmatch: table '", vandringer, "' not found - residence is not checked.")

  # -- 2. Register cases and control pool --------------------------------
  # population variables come from the population table, not from basedata
  pop_vars <- c("sex", "birthdate", "deathdate", "rec_in", "rec_out")
  cases <- basedata[, setdiff(names(basedata), pop_vars), drop = FALSE]
  cases[[basedate]] <- as.Date(cases[[basedate]])
  duckdb::duckdb_register(conn, "tmp_rsm_cases", cases, overwrite = TRUE)
  on.exit(duckdb::duckdb_unregister(conn, "tmp_rsm_cases"), add = TRUE)

  if (!is.null(controls)) {
    ctrl <- as.data.frame(controls)
    ctrl <- ctrl[!duplicated(ctrl$pnr), setdiff(names(ctrl), pop_vars), drop = FALSE]
    duckdb::duckdb_register(conn, "tmp_rsm_controls", ctrl, overwrite = TRUE)
    on.exit(duckdb::duckdb_unregister(conn, "tmp_rsm_controls"), add = TRUE)
    pool_src <- "tmp_rsm_controls"
  } else {
    pool_src <- "(SELECT DISTINCT pnr FROM pop)"
  }

  # -- 3. Build SQL ------------------------------------------------------
  bd   <- .q(basedate)
  dif  <- as.integer(dif_birthyear)
  # date at which the control is assessed (SAS compares ages: controlbirth + case age)
  cidx <- if (timescale == "age")
    sprintf("(b.birthdate + CAST(datediff('day', a.birthdate, a.%s) AS INTEGER))", bd)
  else sprintf("a.%s", bd)

  conds <- c(
    "b.sex = a.sex",
    sprintf("year(b.birthdate) BETWEEN year(a.birthdate) - %d AND year(a.birthdate) + %d", dif, dif),
    "b.pnr <> a.pnr",
    if (length(match_vars)) sprintf("a.%s = b.%s", .q(match_vars), .q(match_vars)),
    sprintf("(b.t_own IS NULL OR b.t_own > %s)", cidx),           # still at risk
    sprintf("(b.deathdate IS NULL OR b.deathdate > %s)", cidx),   # alive
    if (use_vnds) sprintf(                                          # resident in Denmark
      "(NOT EXISTS (SELECT 1 FROM vnds v WHERE v.pnr = b.pnr) OR
        EXISTS (SELECT 1 FROM vnds v WHERE v.pnr = b.pnr AND v.indv_dato < %s AND %s < v.udv_dato))",
      cidx, cidx),
    if (!is.null(crit) && nzchar(crit)) paste0("(", .crit_to_sql(crit), ")")
  )

  case_extra <- setdiff(names(cases), c("pnr", basedate))
  out_vars   <- if (length(match_vars)) paste0(", ", paste0("c.", .q(match_vars), collapse = ", ")) else ""

  sql <- sprintf("
    WITH
    pop AS (SELECT pnr, sex, birthdate, deathdate FROM %s
            WHERE rec_in <= DATE '%s' AND DATE '%s' <= rec_out),
    %s
    a AS (SELECT k.*, p.sex, p.birthdate
          FROM tmp_rsm_cases k JOIN pop p ON k.pnr = p.pnr
          WHERE k.%s IS NOT NULL AND p.sex IS NOT NULL AND p.birthdate IS NOT NULL),
    own AS (SELECT pnr, min(%s) AS t_own FROM tmp_rsm_cases GROUP BY pnr),
    b AS (SELECT k.*, p.sex, p.birthdate, p.deathdate, o.t_own
          FROM %s k JOIN pop p ON k.pnr = p.pnr LEFT JOIN own o ON k.pnr = o.pnr
          WHERE year(p.birthdate) BETWEEN (SELECT min(year(birthdate)) FROM a) - %d
                                      AND (SELECT max(year(birthdate)) FROM a) + %d),
    cand AS (SELECT DISTINCT a.pnr AS pnr_case, b.pnr AS pnr_control, a.%s AS t
             FROM a JOIN b ON %s),
    ranked AS (SELECT *,
                      row_number() OVER (PARTITION BY pnr_case, t
                                         ORDER BY hash(%d, pnr_case, pnr_control, t), pnr_control) AS rk,
                      count(*) OVER (PARTITION BY pnr_case, t) AS n_risk
               FROM cand),
    nrisk AS (SELECT DISTINCT pnr_case, t, n_risk FROM ranked),
    out AS (
      SELECT pnr_case, pnr_control, t, 0 AS \"case\", n_risk FROM ranked WHERE rk <= %d
      UNION ALL
      SELECT a.pnr, a.pnr, a.%s, 1, coalesce(n.n_risk, 0)
      FROM a LEFT JOIN nrisk n ON a.pnr = n.pnr_case AND a.%s = n.t
    )
    SELECT o.pnr_case, o.pnr_control, o.t AS %s, o.\"case\", o.n_risk %s
    FROM out o LEFT JOIN (SELECT DISTINCT * FROM a) c ON o.pnr_case = c.pnr AND o.t = c.%s
    ORDER BY o.pnr_case, o.t, o.\"case\" DESC, o.pnr_control",
    .q(population), ajour, ajour,
    if (use_vnds) sprintf("vnds AS (SELECT pnr, indv_dato, udv_dato FROM %s
                                    WHERE rec_in <= DATE '%s' AND DATE '%s' <= rec_out),",
                          .q(vandringer), ajour, ajour) else "",
    bd, bd, pool_src, dif, dif, bd,
    paste(conds, collapse = "\n               AND "),
    seed, as.integer(n_controls), bd, bd, bd, out_vars, bd)

  if (getOption("verbose_findrows", FALSE)) cat("\n[risksetmatch]\n", sql, "\n\n")

  res <- tibble::as_tibble(DBI::dbGetQuery(conn, sql))

  # -- 4. Report -----------------------------------------------------------
  n_cases_in  <- nrow(dplyr::distinct(cases[!is.na(cases[[basedate]]), c("pnr", basedate)]))
  n_cases_out <- sum(res$case == 1)
  if (n_cases_out < n_cases_in)
    warning("risksetmatch: ", n_cases_in - n_cases_out,
            " case(s) without sex/birth date in '", population, "' at ", ajour, " - not matched.")
  few <- res[res$case == 1 & res$n_risk < n_controls, ]
  log_message(sprintf("risksetmatch: %d cases, %d controls; %d cases with fewer than %d controls",
                      n_cases_out, sum(res$case == 0), nrow(few), as.integer(n_controls)))
  timer("risksetmatch", "end")
  res
}
