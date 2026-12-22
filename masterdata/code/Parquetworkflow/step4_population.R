#' ============================================================================
#' Trin 4: Populations- og forløbsregister (svarer til 4-LavPopulationsForløbsregister.sas)
#'
#' Danner to tabeller i output_dir:
#'
#'  population.parquet  én række pr. pnr og gyldighedsperiode for de basale
#'                      CPR-oplysninger:
#'                        pnr, sex (0 = mand, 1 = kvinde), birthdate, deathdate,
#'                        rec_in, rec_out
#'                      En ny periode starter 1/1 i det år, hvor køn eller
#'                      fødselsdato ændrer sig i BEF; den forrige slutter 31/12
#'                      året før. Seneste periode har rec_out = 2099-01-01.
#'                      Personer uden BEF-oplysninger får én række uden køn og
#'                      fødselsdato (1900-01-01 - 2099-01-01).
#'
#'  vandringer.parquet  én række pr. opholdsperiode i Danmark:
#'                        pnr, indv_dato, udv_dato, fra_land, til_land,
#'                        rec_in, rec_out
#'                      indv_dato = dagen før indvandring (1900-01-01 hvis
#'                      ingen), udv_dato = udvandringsdato (2099-01-01 hvis
#'                      ikke udvandret igen). Personer uden vandringer er
#'                      ikke med (bosat hele perioden).
#'
#' Alle beregninger laves i DuckDB direkte på parquet-filerne, så hverken BEF
#' eller vandringer skal læses ind i R.
#'
#' Brug (master.R):
#'   source("step4_population.R")
#'   step4_population(input_dir = step_dirs[[3]], output_dir = step_dirs[[4]],
#'                    dod = "dod", vandringer = "vnds")
#' ============================================================================

#' Dan populations- og vandringsregister
#'
#' @param input_dir  Mappe med datasæt fra forrige trin.
#' @param output_dir Mappe hvor population.parquet og vandringer.parquet skrives.
#' @param pop        Datasæt med studiepopulationen (pnr). Kan udelades (NULL), når
#'                   BEF findes: så består populationen af personerne i BEF og i
#'                   dødsregistret. Findes BEF ikke, skal pop angives, og personerne
#'                   får da ingen køn/fødselsdato.
#' @param dod        Datasæt med dødsdatoer (pnr, doddato). Indeholder det flere
#'                   år (fx dod/year=2022, year=2023), bruges det seneste år pr. pnr.
#' @param vandringer Datasæt med vandringer (pnr, haend_dato, indud_kode, indud_land).
#' @param head       Præfiks for BEF-datasættene (SAS: head=bef). Året tages fra
#'                   variablen year (kolonne eller year=-partition) eller fra
#'                   datasætnavnet (fx bef2010).
#' @param copy_other TRUE: øvrige datasæt kopieres uændret til output_dir.
#' @param log_file   Logfil.
step4_population <- function(input_dir,
                             output_dir,
                             pop        = NULL,
                             dod        = "dod",
                             vandringer = "vnds",
                             head       = "bef",
                             copy_other = FALSE,
                             log_file   = "step4_population.log") {
  .log <- function(msg) {
    cat(msg, "\n")
    cat(format(Sys.time(), "%Y-%m-%d %H:%M:%S"), " ", msg, "\n", sep = "",
        file = log_file, append = TRUE)
  }
  global_start <- "1900-01-01"
  global_end   <- "2099-01-01"

  fs::dir_create(output_dir)
  con <- DBI::dbConnect(duckdb::duckdb())
  on.exit(DBI::dbDisconnect(con, shutdown = TRUE), add = TRUE)

  # ------------------------------------------------------------------
  # 1) Kilder som views
  # ------------------------------------------------------------------
  .view(con, "src_dod", input_dir, dod)
  .view(con, "src_vnds", input_dir, vandringer)

  bef_ds <- .datasets(input_dir, head)
  if (length(bef_ds) == 0L && is.null(pop))
    stop("Ingen BEF-datasæt (", head, ") i ", input_dir, " - angiv pop.")
  if (!is.null(pop)) .view(con, "src_pop", input_dir, pop)

  bef_sql <- vapply(bef_ds, function(ds) {
    vname <- paste0("bef_ds_", ds)
    .view(con, vname, input_dir, ds)
    cols <- .columns(con, vname)
    yr_name <- regmatches(ds, regexpr("(19|20)[0-9]{2}", ds))
    yr <- if ("year" %in% cols) "TRY_CAST(year AS INTEGER)"
          else if (length(yr_name)) yr_name
          else stop("Intet år for ", ds, ": hverken variablen year eller år i navnet.")
    sprintf("SELECT pnr, TRY_CAST(koen AS INTEGER) AS koen, CAST(foed_dag AS DATE) AS foed_dag,
                    %s AS yr FROM %s", yr, vname)
  }, character(1))
  if (length(bef_ds) == 0L)   # ingen BEF: tom tabel, alle får ukendt køn/fødselsdato
    bef_sql <- "SELECT CAST(NULL AS VARCHAR) AS pnr, CAST(NULL AS INTEGER) AS koen,
                       CAST(NULL AS DATE) AS foed_dag, CAST(NULL AS INTEGER) AS yr WHERE false"
  DBI::dbExecute(con, paste("CREATE OR REPLACE VIEW src_bef AS",
                            paste(bef_sql, collapse = " UNION ALL ")))
  .log(paste0("BEF: ", if (length(bef_ds)) paste(bef_ds, collapse = " ") else "ingen",
              " | population: ", if (is.null(pop)) "BEF og dødsregister" else pop))

  # ------------------------------------------------------------------
  # 2) Population (SAS: merge pop dode; %ibef; data population)
  # ------------------------------------------------------------------
  yr_dod <- if ("year" %in% .columns(con, "src_dod")) "TRY_CAST(year AS INTEGER)" else "NULL"
  sql_pop <- sprintf("
    WITH
    dode AS (                                   -- SAS: proc sort nodupkey by pnr (seneste år)
      SELECT pnr, CAST(doddato AS DATE) AS deathdate
      FROM src_dod
      QUALIFY row_number() OVER (PARTITION BY pnr ORDER BY %s DESC NULLS LAST, doddato) = 1
    ),
    persons AS (                                -- SAS: merge pop dode (alle personer fra begge)
      SELECT DISTINCT pnr FROM %s
      UNION
      SELECT pnr FROM dode
    ),
    bef AS (                                    -- én række pr. pnr og år, koen kendt
      SELECT b.pnr, b.yr, b.koen - 1 AS sex, b.foed_dag AS birthdate
      FROM src_bef b SEMI JOIN persons p ON b.pnr = p.pnr
      WHERE b.koen IS NOT NULL AND b.yr IS NOT NULL
      QUALIFY row_number() OVER (PARTITION BY b.pnr, b.yr ORDER BY b.koen, b.foed_dag) = 1
    ),
    chg AS (                                    -- år hvor køn eller fødselsdato ændrer sig
      SELECT pnr, yr, sex, birthdate
      FROM (SELECT *,
                   lag(sex)       OVER (PARTITION BY pnr ORDER BY yr) AS prev_sex,
                   lag(birthdate) OVER (PARTITION BY pnr ORDER BY yr) AS prev_bd,
                   row_number()   OVER (PARTITION BY pnr ORDER BY yr) AS rn
            FROM bef)
      WHERE rn = 1 OR sex IS DISTINCT FROM prev_sex OR birthdate IS DISTINCT FROM prev_bd
    ),
    periods AS (                                -- SAS: rec_in = 1/1 år, rec_out = 31/12 året før næste ændring
      SELECT pnr, sex, birthdate,
             make_date(yr, 1, 1) AS rec_in,
             coalesce(make_date(lead(yr) OVER (PARTITION BY pnr ORDER BY yr) - 1, 12, 31),
                      DATE '%s') AS rec_out
      FROM chg
    )
    SELECT p.pnr,
           CAST(per.sex AS INTEGER) AS sex,
           per.birthdate,
           d.deathdate,
           coalesce(per.rec_in,  DATE '%s') AS rec_in,
           coalesce(per.rec_out, DATE '%s') AS rec_out
    FROM persons p
    LEFT JOIN periods per ON p.pnr = per.pnr
    LEFT JOIN dode d      ON p.pnr = d.pnr
    ORDER BY p.pnr, rec_in", yr_dod, if (is.null(pop)) "src_bef" else "src_pop",
    global_end, global_start, global_end)

  out_pop <- file.path(output_dir, "population.parquet")
  DBI::dbExecute(con, sprintf("COPY (%s) TO '%s' (FORMAT parquet, COMPRESSION zstd)",
                              sql_pop, .esc_sql(out_pop)))
  n_pop <- DBI::dbGetQuery(con, sprintf("SELECT count(*) AS n, count(DISTINCT pnr) AS p FROM read_parquet('%s')",
                                        .esc_sql(out_pop)))
  .log(sprintf("population.parquet: %s rækker, %s personer", format(n_pop$n), format(n_pop$p)))

  # ------------------------------------------------------------------
  # 3) Vandringer -> opholdsperioder (SAS: data vandringer)
  # ------------------------------------------------------------------
  sql_vnds <- sprintf("
    WITH
    v AS (                                      -- SAS: proc sort nodupkey by pnr haend_dato indud_kode
      SELECT DISTINCT ON (pnr, haend_dato, indud_kode)
             pnr, CAST(haend_dato AS DATE) AS haend_dato, upper(indud_kode) AS indud_kode, indud_land
      FROM src_vnds
      ORDER BY pnr, haend_dato, indud_kode
    ),
    s AS (
      SELECT *,
             row_number() OVER w AS rn,
             count(*)     OVER (PARTITION BY pnr) AS n,
             -- første U i en række af gentagne U (SAS: last_kode ne indud_kode)
             (indud_kode = 'U' AND lag(indud_kode) OVER w IS DISTINCT FROM 'U') AS first_u
      FROM v
      WINDOW w AS (PARTITION BY pnr ORDER BY haend_dato, indud_kode)
    ),
    st AS (                                     -- retain: seneste indvandring og udvandring til og med rækken
      SELECT *,
             last_value(CASE WHEN indud_kode = 'I' THEN haend_dato - 1 END IGNORE NULLS) OVER c AS indv,
             last_value(CASE WHEN indud_kode = 'I' THEN indud_land END IGNORE NULLS)     OVER c AS fra,
             last_value(CASE WHEN first_u THEN haend_dato END IGNORE NULLS)              OVER c AS udv,
             last_value(CASE WHEN first_u THEN indud_land END IGNORE NULLS)              OVER c AS til
      FROM s
      WINDOW c AS (PARTITION BY pnr ORDER BY rn ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
    ),
    o AS (                                      -- output ved første U eller sidste række
      SELECT pnr,
             coalesce(indv, DATE '%s') AS indv_dato,
             CASE WHEN rn = n AND indud_kode = 'I' THEN DATE '%s'
                  ELSE coalesce(udv, DATE '%s') END AS udv_dato,
             fra AS fra_land,
             CASE WHEN rn = n AND indud_kode = 'I' THEN NULL ELSE til END AS til_land
      FROM st
      WHERE first_u OR rn = n
    )
    SELECT DISTINCT pnr, indv_dato, udv_dato, fra_land, til_land,
           DATE '%s' AS rec_in, DATE '%s' AS rec_out
    FROM o
    WHERE indv_dato < udv_dato
    ORDER BY pnr, udv_dato, indv_dato",
    global_start, global_end, global_start, global_start, global_end)

  out_vnds <- file.path(output_dir, "vandringer.parquet")
  DBI::dbExecute(con, sprintf("COPY (%s) TO '%s' (FORMAT parquet, COMPRESSION zstd)",
                              sql_vnds, .esc_sql(out_vnds)))
  n_v <- DBI::dbGetQuery(con, sprintf("SELECT count(*) AS n, count(DISTINCT pnr) AS p FROM read_parquet('%s')",
                                      .esc_sql(out_vnds)))
  .log(sprintf("vandringer.parquet: %s opholdsperioder, %s personer", format(n_v$n), format(n_v$p)))

  # ------------------------------------------------------------------
  # 4) Øvrige datasæt
  # ------------------------------------------------------------------
  if (copy_other) {
    all_ds <- basename(fs::dir_ls(input_dir, type = "directory", recurse = FALSE))
    for (ds in setdiff(all_ds, c("population", "vandringer"))) {
      target <- file.path(output_dir, ds)
      if (fs::dir_exists(target)) fs::dir_delete(target)
      fs::dir_copy(file.path(input_dir, ds), target)
      .log(paste0("COPY   | ", ds))
    }
  }
  invisible(c(population = out_pop, vandringer = out_vnds))
}

# ----------------------------------------------------------------------------
# Hjælpefunktioner
# ----------------------------------------------------------------------------

.esc_sql <- function(x) gsub("'", "''", normalizePath(x, winslash = "/", mustWork = FALSE))

#' Datasæt i input_dir der matcher et præfiks (SAS: prxmatch("/^&head.([^A-Za-z]|$)/"))
.datasets <- function(input_dir, head) {
  ds <- basename(c(fs::dir_ls(input_dir, type = "directory", recurse = FALSE),
                   fs::dir_ls(input_dir, regexp = "\\.parquet$", type = "file", recurse = FALSE)))
  ds <- sub("\\.parquet$", "", ds)
  sort(unique(ds[grepl(paste0("^", head, "([^A-Za-z]|$)"), ds, ignore.case = TRUE)]))
}

#' View på et datasæt: mappe (evt. hive-partitioneret) eller enkelt parquet-fil
.view <- function(con, view, input_dir, ds) {
  dir  <- file.path(input_dir, ds)
  file <- paste0(dir, ".parquet")
  src <- if (fs::dir_exists(dir)) {
    sprintf("read_parquet('%s/**/*.parquet', hive_partitioning = true, union_by_name = true)", .esc_sql(dir))
  } else if (fs::file_exists(file)) {
    sprintf("read_parquet('%s')", .esc_sql(file))
  } else stop("Datasæt ikke fundet: ", dir)
  DBI::dbExecute(con, sprintf('CREATE OR REPLACE VIEW "%s" AS SELECT * FROM %s', view, src))
}

.columns <- function(con, view) {
  tolower(names(DBI::dbGetQuery(con, sprintf('SELECT * FROM "%s" LIMIT 0', view))))
}
