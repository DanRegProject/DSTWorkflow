# ============================================================================
# DST Workflow - get_data()
# R version of the generic SAS %get() / %findrows() macros (getgeneric.sas),
# reading master data stored as parquet through DuckDB.
#
# Uses the metadata defined with add_indicator() (object 'indicators') and
# add_datasource() (object 'datasources').
#
# Configuration:
#   options(dst_parquet_path = "E:/.../Masterdata/Data/parquet/master")
#   (or a global object 'parquet_path'). Every sub folder (dataset, possibly
#   hive partitioned) and every *.parquet file in that folder is registered as
#   a DuckDB view named after the folder/file in lower case. Year split tables
#   (e.g. lpr_adm2010, lpr_adm2011, ...) are in addition combined into one
#   view without the year (lpr_adm), mirroring the prefix search in %findrows.
#   options(verbose_findrows = TRUE) prints the generated SQL.
# ============================================================================
# Help: mastercode/R/help/get_data.md
# Internal helper functions (find_rows_in_source, DuckDB setup, ...) are in utilities.R
# ============================================================================

#' Extract indicator data (SAS: %get)
#'
#' @param type            Datasource/indicator type, e.g. "DIAG", "LMDB".
#' @param indicators      Indicator names, "Ace Aldo" or c("Ace","Aldo").
#' @param in_data         data.frame with column pnr restricting the population, or NULL.
#' @param from_date       Date (or NULL).
#' @param to_date         Date (or NULL; defaults to today if from_date given).
#' @param getvar          Extra variables added to the datasource default 'select'; "*" = all.
#' @param icd8            TRUE: include the indicator's ICD-8 codes (SAS: icd8=TRUE).
#' @param out_datapostfix Postfix of the result names <type>_<indicator>_<postfix>.
#' @param max_rows        Max rows per source query (SAS: inobs=&sqlmax), NA = all.
#' @param conn            DuckDB connection (NULL = global duck_conn or a new one).
#' @return Named list of tibbles, one per indicator.
get_data <- function(
    type            = NULL,
    indicators      = NULL,
    in_data         = NULL,
    from_date       = NULL,
    to_date         = NULL,
    getvar          = NULL,
    icd8            = FALSE,
    out_datapostfix = "ALL",
    max_rows        = NA,
    conn            = NULL
){

  # -- 0. Defaults for quick testing -------------------------------------
  # type        <- "lmdb"
  # indicators  <- "ace"
  # conn        <- duck_conn
  # ----------------------------------------------------------------------

  # -- 1. Validate inputs ------------------------------------------------
  if (is.null(type) || is.null(indicators))
    stop("Both 'type' and 'indicators' must be specified.")

  type <- toupper(as.character(type))

  # Accept "Ace Aldo", c("Ace","Aldo") or c("Ace Aldo", "Loop"); unique (SAS: %nonrep) [1]
  indicators <- toupper(normalize_vec(indicators))

  ds <- get_datasource(type)

  # List of sources for this type (from datasource metadata [2])
  sources <- unlist(ds$source)   # e.g. c("LMDB") or c("LPR", "PRIV")

  # One connection for all queries, with parquet tables visible
  conn <- .ensure_duckdb(conn)

  # Indicators must be defined for this type (SAS: %symexist(&type&code))
  defined <- vapply(indicators, function(ind)
    !inherits(try(get_indicator(type, ind), silent = TRUE), "try-error"), logical(1))
  if (any(!defined))
    warning("Indicator(s) not defined for type '", type, "': ",
            paste(indicators[!defined], collapse = ", "))
  indicators <- indicators[defined]
  if (length(indicators) == 0L) {
    warning("No data retrieved.")
    return(list())
  }

  # Indicators with codes are extracted together in one pass per source;
  # an indicator without codes (full extract) is extracted on its own.
  has_codes <- vapply(indicators, function(ind) {
    indi <- get_indicator(type, ind)
    length(.norm_codes(c(indi$codes, if (isTRUE(icd8)) indi$icd8))) > 0
  }, logical(1))
  groups <- c(if (any(has_codes)) list(indicators[has_codes]),
              as.list(indicators[!has_codes]))

  # -- 2. Loop over sources, all indicators in one query [1] -------------
  #    Mirrors: %do s=1 %to &nsource  /  %do N=1 %to &nsets  [1]
  source_rows <- list()

  for (src in sources) {
    for (grp in groups) {

      rows <- tryCatch(
        find_rows_in_source(
          type       = type,
          datasource = src,
          indicator  = grp,
          in_data    = in_data,
          from_date  = from_date,
          to_date    = to_date,
          select     = getvar,
          icd8       = icd8,
          max_rows   = max_rows,
          conn       = conn
        ),
        error = function(e) {
          warning(paste0("Skipping source '", src, "' for indicator(s) '",
                         paste(grp, collapse = " "), "': ", conditionMessage(e)))
          NULL
        }
      )

      if (is.null(rows) || nrow(rows) == 0L) next

      # Tag with source (SAS: source=lowcase(scan("&SOURCE",_in)) [1]);
      # the indicator column (SAS: &type.outcome) is set in the query
      rows$source <- tolower(src)
      rows <- dplyr::relocate(rows, "indicator", .after = "source")

      source_rows[[length(source_rows) + 1L]] <- rows
    }
  }

  if (length(source_rows) == 0L) {
    warning("No data retrieved.")
    return(list())
  }

  # Combine all sources (SAS: set &filelist [1]), then one table per indicator
  all_rows <- dplyr::bind_rows(.harmonize_types(source_rows))

  result_list <- list()
  for (ind in indicators) {
    combined <- all_rows[all_rows$indicator == ind, , drop = FALSE]
    if (nrow(combined) == 0L) next

    # Deduplicate identical rows (SAS: select distinct / proc sort nodupkey by &stdgetvar [1])
    combined <- dplyr::distinct(combined)

    # Sort (SAS: proc sort by pnr &stdgetdatevar &stdgetcodevar [1])
    sort_cols <- Filter(
      function(x) length(x) == 1L && nzchar(x) && x %in% names(combined),
      list("pnr", ds$date, ds$code)
    )
    sort_cols <- unique(unlist(sort_cols))
    if (length(sort_cols) > 0)
      combined <- dplyr::arrange(combined, dplyr::across(dplyr::all_of(sort_cols)))

    # Name the object: <type>_<indicator>_<postfix>  (SAS: &type.&code.ALL [1])
    obj_name <- paste0(type, "_", ind, "_", toupper(out_datapostfix))
    result_list[[obj_name]] <- combined
  }

  # -- 3. Return ---------------------------------------------------------
  if (length(result_list) == 0L) {
    warning("No data retrieved.")
    return(list())
  }

  result_list
}
