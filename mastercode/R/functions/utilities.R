# ============================================================================
# DST Workflow - utilities.R
# Small utility functions and the internal helper functions used by the
# user functions (one file per user function in this folder).
# Replaces macroutilities.sas functionality.
# ============================================================================

library(tibble)
library(dplyr)
library(stringr)
library(rlang)
library(DBI)
library(duckdb)

# ============================================================================
# LOGGING AND TIMING UTILITIES
# ============================================================================

#' Initialize logging
#' @param log_dir Directory for log files
#' @param filename Base name for log file
#' @param option "new" to create new file, "append" to append
#' @return Connection object or invisible NULL
initialize_log <- function(log_dir, filename, option = "new") {
  
  timestamp <- format(Sys.time(), "%Y%m%d_%H%M%S")
  log_file <- file.path(log_dir, paste0(filename, "_", timestamp, ".log"))
  
  if (option == "new" && file.exists(log_file)) {
    file.remove(log_file)
  }
  
  # Store log file path in global environment
  .GlobalEnv$current_log_file <- log_file
  .GlobalEnv$log_active <- TRUE
  
  cat("\n" %+% strrep("=", 80) %+% "\n")
  cat("LOG FILE: ", log_file, "\n")
  cat("Started: ", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n")
  cat(strrep("=", 80) %+% "\n\n")
  
  invisible(log_file)
}

#' Log a message
#' @param message Message to log
#' @param type Type of message ("INFO", "WARNING", "ERROR")
log_message <- function(message, type = "INFO") {
  
  timestamp <- format(Sys.time(), "%Y-%m-%d %H:%M:%S")
  prefix <- paste0("[", timestamp, "] [", type, "] ")
  
  full_message <- paste0(prefix, message)
  
  cat(full_message, "\n")
  
  # Optionally write to file
  if (exists("current_log_file", envir = .GlobalEnv) && 
      exists("log_active", envir = .GlobalEnv) &&
      .GlobalEnv$log_active) {
    write(full_message, file = .GlobalEnv$current_log_file, append = TRUE)
  }
}

#' Timer management
#' @param timer_name Name of timer
#' @param action "start" or "end"
#' @return Time elapsed (if action="end")
timer <- function(timer_name, action = "start") {
  
  if (!exists("timers", envir = .GlobalEnv)) {
    .GlobalEnv$timers <- list()
  }
  
  if (action == "start") {
    .GlobalEnv$timers[[timer_name]] <- Sys.time()
    log_message(paste("Timer '", timer_name, "' started", sep = ""), "DEBUG")
    return(invisible(NULL))
  } else if (action == "end") {
    if (!timer_name %in% names(.GlobalEnv$timers)) {
      log_message(paste("Timer '", timer_name, "' not found", sep = ""), "WARNING")
      return(NA)
    }
    elapsed <- Sys.time() - .GlobalEnv$timers[[timer_name]]
    log_message(paste("Timer '", timer_name, "' ended. Elapsed: ", 
                      format(elapsed), sep = ""), "DEBUG")
    return(elapsed)
  }
}

# ============================================================================
# VECTOR AND STRING UTILITIES
# ============================================================================

# Hjælper til at lave en vektor ud af input, som kan være:
# - én streng: "LPR PRIV PSYK LPR3"
# - eller vektor: c("LPR","PRIV","PSYK","LPR3"), også c("LPR PRIV", "PSYK")
normalize_vec <- function(x) {
  if (length(x) == 0) return(character())
  v <- unlist(str_split(as.character(x), "\\s+"))
  v <- v[!is.na(v) & v != ""]
  unique(v)
}

check_len <- function(x, name, n_src) {
  if (length(x) == 0L) return(invisible())
  if (!(length(x) == 1L || length(x) == n_src)) {
    stop(
      sprintf(
        "%s har længde %d, men source har længde %d. Brug samme længde som source.",
        name, length(x), n_src
      )
    )
  }
}

to_num_or_na <- function(x) {
  if (length(x) == 0L || (length(x) == 1L && (is.na(x) || x == ""))) {
    return(NA_real_)
  }
  as.numeric(x)
}

#' String concatenation operator
`%+%` <- function(x, y) {
  paste0(x, y)
}

#' Check if string is empty or NULL
is_empty <- function(x) {
  is.null(x) || length(x) == 0 || (is.character(x) && x == "")
}

#' Expand code patterns (e.g., "DA" matches "DA666", "DA667")
#' @param code_pattern Pattern to match (e.g., "DA")
#' @param code_list Full list of codes
#' @return Codes matching pattern
match_code_pattern <- function(code_pattern, code_list) {
  
  if (is_empty(code_pattern)) return(character(0))
  
  # Use grepl for prefix matching
  matched <- code_list[grepl(paste0("^" %+% code_pattern), code_list, ignore.case = TRUE)]
  
  return(matched)
}

# ============================================================================
# FILE AND DATA UTILITIES
# ============================================================================

#' Read SAS dataset
#' @param path Path to .sas7bdat file
#' @return data.table
read_sas_file <- function(path) {
  
  if (!file.exists(path)) {
    log_message(paste("File not found:", path), "ERROR")
    return(NULL)
  }
  
  tryCatch({
    dt <- as.data.table(read_sas(path))
    log_message(paste("Loaded:", basename(path), "(", nrow(dt), "rows, ", 
                      ncol(dt), "cols)"), "INFO")
    return(dt)
  }, error = function(e) {
    log_message(paste("Error reading file:", path, "-", e$message), "ERROR")
    return(NULL)
  })
}

#' Find year-specific dataset files
#' @param base_path Path to data directory
#' @param pattern Base filename pattern (e.g., "LPR_")
#' @param years Vector of years to search for
#' @return Named list of file paths
find_year_files <- function(base_path, pattern, years) {
  
  file_list <- list()
  
  for (year in years) {
    # Try different naming conventions
    filename_patterns <- c(
      paste0(pattern, year, ".sas7bdat"),
      paste0(pattern, "_", year, ".sas7bdat"),
      paste0(toupper(pattern), year, ".sas7bdat")
    )
    
    for (pattern_try in filename_patterns) {
      filepath <- file.path(base_path, pattern_try)
      if (file.exists(filepath)) {
        file_list[[as.character(year)]] <- filepath
        break
      }
    }
  }
  
  if (length(file_list) == 0) {
    log_message(paste("No files found matching pattern:", pattern), "WARNING")
  } else {
    log_message(paste("Found", length(file_list), "year-specific files for", pattern), "INFO")
  }
  
  return(file_list)
}

#' Safe column selection
#' @param dt data.table
#' @param cols Vector of column names to select
#' @return data.table with only existing columns
select_existing_cols <- function(dt, cols) {
  
  existing <- cols[cols %in% names(dt)]
  missing <- cols[!cols %in% names(dt)]
  
  if (length(missing) > 0) {
    log_message(paste("Columns not found:", paste(missing, collapse = ", ")), "WARNING")
  }
  
  if (length(existing) == 0) {
    log_message("No columns to select", "WARNING")
    return(dt[, .SD][0])  # Return empty data.table with same structure
  }
  
  return(dt[, ..existing])
}

#' Validate required columns in dataset
#' @param dt data.table
#' @param required_cols Vector of required column names
#' @return Logical TRUE if valid, FALSE otherwise
validate_columns <- function(dt, required_cols) {
  
  missing <- required_cols[!required_cols %in% names(dt)]
  
  if (length(missing) > 0) {
    log_message(paste("Missing required columns:", paste(missing, collapse = ", ")), "ERROR")
    return(FALSE)
  }
  
  return(TRUE)
}

#' Check for duplicate rows
#' @param dt data.table
#' @param by_cols Columns to check duplicates by
#' @return Number of duplicates
count_duplicates <- function(dt, by_cols) {
  
  if (!all(by_cols %in% names(dt))) {
    log_message("Some 'by' columns not found", "WARNING")
    return(NA)
  }
  
  dup_count <- sum(duplicated(dt, by = by_cols))
  
  if (dup_count > 0) {
    log_message(paste("Found", dup_count, "duplicates by columns:", 
                      paste(by_cols, collapse = ", ")), "WARNING")
  }
  
  return(dup_count)
}

# ============================================================================
# INTERNAL: get_data() / get_full() - DuckDB and SQL
# ============================================================================

#' Extract rows from a single data source via DuckDB SQL (SAS: %findrows).
#'
#' All data management (joins, filters, column selection, in_data
#' semi-join) is performed in SQL. R only assembles the query string
#' and returns the resulting tibble.
#'
#' @param type       Character - must match `head` in `datasources`.
#' @param datasource Character - one of the datasource's `source` entries, e.g. "LPR".
#' @param indicator  Indicator name(s) defined with add_indicator() for this type.
#'                   Several indicators with codes are found in one query; a row
#'                   matching several indicators is returned once per indicator.
#' @param in_data    data.frame / tibble with pnr restricting rows.
#' @param from_date  Date (or NULL).
#' @param to_date    Date (or NULL; defaults to today if from_date given).
#' @param select     Character vector of columns added to the `select` field
#'                   of the datasource metadata; "*" = all columns.
#' @param icd8       TRUE: also search the indicator's ICD-8 codes.
#' @param max_rows   Max number of rows returned, NA = all.
#' @param conn       DuckDB connection (or NULL to create one).
#' @return tibble with the selected variables and the column indicator.
find_rows_in_source <- function(
    type       = NULL,
    datasource = NULL,
    indicator  = NULL,
    in_data    = NULL,
    from_date  = NULL,
    to_date    = NULL,
    select     = NULL,
    icd8       = FALSE,
    max_rows   = NA,
    conn       = NULL
) {
  # -- Defaults for quick testing ----------------------------------------
  # type       <- "lmdb"
  # datasource <- "LMDB"
  # indicator  <- "ace"
  # select     <- NULL
  # in_data    <- NULL
  # from_date  <- NULL
  # to_date    <- NULL
  # icd8       <- FALSE
  # max_rows   <- NA
  # conn       <- duck_conn
  # ----------------------------------------------------------------------

  indicator <- unique(toupper(normalize_vec(indicator)))
  indis <- lapply(indicator, function(ind) get_indicator(type, ind))
  names(indis) <- indicator

  # -- 1. Metadata lookup ------------------------------------------------
  ds <- get_datasource(type)
  # find filesource of datasource
  ds_sources    <- unlist(ds$source)
  existing_idx  <- which(toupper(ds_sources) == toupper(datasource))
  if (length(existing_idx) != 1L)
    stop("Source '", datasource, "' is not defined for datasource '", type, "'.")

  # table for this source: one per source, or a single one shared by all
  .pick_tbl <- function(v) {
    v <- unlist(v)
    if (length(v) == 0L) return(NULL)
    tolower(if (length(v) == 1L) v[1] else v[existing_idx])
  }
  key_tbl   <- .pick_tbl(ds$keytbl)
  data_tbl  <- .pick_tbl(ds$datatbl)
  data_tbl2 <- .pick_tbl(ds$datatbl2)
  has_d2    <- !is.null(data_tbl)
  has_d3    <- !is.null(data_tbl2)

  key_col   <- .nz_or_null(ds$key)
  code_col  <- .nz_or_null(ds$code)
  date_col  <- .nz_or_null(ds$date)

  if ((has_d2 || has_d3) && is.null(key_col))
    stop("Datasource '", type, "' has datatbl/datatbl2 but no key.")

  # select: datasource default plus explicit argument (SAS: &&&type.stdgetvar &getvar)
  select_all <- FALSE
  select <- unique(c(unlist(ds$select), normalize_vec(select)))

  # Detect wildcard (SAS: a.* b.* c.* [1]) - also when nothing is specified
  if (length(select) == 0L || "*" %in% select) {
    select_all <- TRUE
  } else {
    select <- toupper(select)
  }

  # Normalise code vectors - ICD-8 codes added to the code list (SAS: icd8=TRUE)
  code_map <- do.call(rbind, lapply(indicator, function(ind) {
    v <- .norm_codes(indis[[ind]]$codes)
    if (isTRUE(icd8)) v <- unique(c(v, .norm_codes(indis[[ind]]$icd8)))
    if (length(v) == 0L) NULL else data.frame(indicator = ind, prefix = v, stringsAsFactors = FALSE)
  }))
  n_coded <- if (is.null(code_map)) 0L else length(unique(code_map$indicator))
  if (n_coded < length(indicator) && length(indicator) > 1L)
    stop("Indicators without codes must be extracted one at a time: ",
         paste(setdiff(indicator, code_map$indicator), collapse = ", "))
  codes_vec <- if (is.null(code_map)) character(0) else unique(code_map$prefix)

  # -- 2. Ensure DuckDB connection with parquet tables visible -----------
  conn <- .ensure_duckdb(conn)

  # -- 3. Verify table existence (fast, metadata-only) -------------------
  .assert_table_exists(conn, key_tbl, context = datasource)
  if (has_d2) .assert_table_exists(conn, data_tbl,  context = datasource)
  if (has_d3) .assert_table_exists(conn, data_tbl2, context = datasource)

  # -- 4. Column metadata (for overlap / rename detection) ---------------
  cols_a <- .get_table_columns(conn, key_tbl)
  if (has_d2) cols_b <- .get_table_columns(conn, data_tbl)  else cols_b <- character(0)
  if (has_d3) cols_c <- .get_table_columns(conn, data_tbl2) else cols_c <- character(0)

  # which table (alias) holds a given column - first of a, b, c
  .alias_of <- function(col) {
    if (is.null(col)) return(NULL)
    if (toupper(col) %in% toupper(cols_a)) return("a")
    if (toupper(col) %in% toupper(cols_b)) return("b")
    if (toupper(col) %in% toupper(cols_c)) return("c")
    NULL
  }
  # columns of 'cols' that are requested (case-insensitive, keeps the real names)
  .requested <- function(cols) {
    if (select_all) cols else cols[toupper(cols) %in% select]
  }
  .is_in <- function(x, cols) toupper(x) %in% toupper(cols)

  # -- 5. Build SELECT list with SQL aliases for overlapping columns -----
  #    Mirrors the SAS rename= logic [1]; the duplicate key from b/c is dropped.

  # 5a. Columns from table A (key table)
  sel_a <- .requested(cols_a)
  for (req in c("pnr", key_col, code_col, date_col)) {
    hit <- cols_a[toupper(cols_a) == toupper(req)]
    if (length(hit) > 0 && !.is_in(req, sel_a)) sel_a <- c(sel_a, hit[1])
  }
  sel_clause_a <- if (length(sel_a)) paste0("a.", .q(sel_a)) else NULL

  # 5b. Columns from table B - alias any that overlap with A as col_b
  sel_clause_b <- NULL
  if (has_d2) {
    sel_b <- .requested(cols_b)
    for (req in c(code_col, date_col)) {
      hit <- cols_b[toupper(cols_b) == toupper(req)]
      if (length(hit) > 0 && !.is_in(req, cols_a) && !.is_in(req, sel_b)) sel_b <- c(sel_b, hit[1])
    }
    sel_b <- sel_b[toupper(sel_b) != toupper(key_col)]
    if (length(sel_b)) {
      overlap <- .is_in(sel_b, cols_a)
      sel_clause_b <- ifelse(overlap,
                             paste0("b.", .q(sel_b), " AS ", .q(paste0(sel_b, "_b"))),
                             paste0("b.", .q(sel_b)))
    }
  }

  # 5c. Columns from table C - alias overlaps with A and B as col_c
  sel_clause_c <- NULL
  if (has_d3) {
    sel_c <- .requested(cols_c)
    for (req in c(code_col, date_col)) {
      hit <- cols_c[toupper(cols_c) == toupper(req)]
      if (length(hit) > 0 && !.is_in(req, c(cols_a, cols_b)) && !.is_in(req, sel_c)) sel_c <- c(sel_c, hit[1])
    }
    sel_c <- sel_c[toupper(sel_c) != toupper(key_col)]
    if (length(sel_c)) {
      overlap <- .is_in(sel_c, c(cols_a, cols_b))
      sel_clause_c <- ifelse(overlap,
                             paste0("c.", .q(sel_c), " AS ", .q(paste0(sel_c, "_c"))),
                             paste0("c.", .q(sel_c)))
    }
  }

  select_list <- paste(
    c(sel_clause_a, sel_clause_b, sel_clause_c),
    collapse = ", "
  )
  if (!nzchar(select_list)) stop("No columns selected from '", key_tbl, "'.")

  # -- 6. FROM + JOINs ---------------------------------------------------
  from_join <- sprintf("FROM %s a", .q(key_tbl))
  if (has_d2) {
    from_join <- paste0(from_join, sprintf(
      " INNER JOIN %s b ON a.%s = b.%s",
      .q(data_tbl), .q(key_col), .q(key_col)))
  }
  if (has_d3) {
    from_join <- paste0(from_join, sprintf(
      " INNER JOIN %s c ON a.%s = c.%s",
      .q(data_tbl2), .q(key_col), .q(key_col)))
  }

  # -- 7. WHERE clause (all in SQL) --------------------------------------
  where_parts <- character(0)

  # 7a. Code prefix filter  (SAS: upcase(code) LIKE 'VAL%' [1])
  #     All prefixes of all indicators (ICD-10 and optional ICD-8) are OR'ed
  #     as a fast pre-filter; the code map then tags each row with the
  #     indicator(s) it belongs to.
  code_join <- ""
  ind_expr  <- sprintf("'%s'", .esc(indicator[1]))
  if (length(codes_vec) > 0) {
    code_alias <- .alias_of(code_col)
    if (is.null(code_alias))
      stop("Code variable '", code_col, "' not found in tables for source '", datasource, "'.")
    code_expr <- sprintf("UPPER(%s.%s)", code_alias, .q(code_col))
    conds <- vapply(codes_vec, function(v)
      sprintf("%s LIKE '%s%%'", code_expr, .esc(v)), character(1))
    where_parts <- c(where_parts, paste0("(", paste(conds, collapse = " OR "), ")"))
    code_join <- sprintf(" INNER JOIN codemap m ON starts_with(%s, m.prefix)", code_expr)
    ind_expr  <- "m.indicator"
  }

  # 7b. Date range  (SAS: datepart(date) between &fromdate and &todate [1])
  if ((!is.null(from_date) || !is.null(to_date)) && !is.null(date_col)) {
    date_alias <- .alias_of(date_col)
    if (is.null(date_alias))
      stop("Date variable '", date_col, "' not found in tables for source '", datasource, "'.")
    date_expr <- sprintf("CAST(%s.%s AS DATE)", date_alias, .q(date_col))
    if (!is.null(from_date)) {
      if (is.null(to_date)) to_date <- Sys.Date()
      where_parts <- c(where_parts,
                       sprintf("%s BETWEEN DATE '%s' AND DATE '%s'",
                               date_expr, as.character(as.Date(from_date)),
                               as.character(as.Date(to_date))))
    } else {
      where_parts <- c(where_parts,
                       sprintf("%s <= DATE '%s'", date_expr, as.character(as.Date(to_date))))
    }
  }

  # 7c. in_data semi-join  (SAS: pnr NOT IN (SELECT ...) [1])
  #     Implemented as EXISTS subquery for performance.
  use_in_data <- !is.null(in_data) && nrow(in_data) > 0
  if (use_in_data) {
    if (!"pnr" %in% names(in_data)) stop("in_data must contain the variable pnr.")
    where_parts <- c(where_parts,
                     "EXISTS (SELECT 1 FROM tmp_in_data i WHERE i.pnr = a.pnr)")
  }

  # 7d. Indicator criteria (SAS: subset= / &type&code crit), per indicator
  for (ind in indicator) {
    crit <- indis[[ind]]$crit
    if (is.null(crit) || is.na(crit) || !nzchar(crit)) next
    where_parts <- c(where_parts,
                     if (length(indicator) > 1L)
                       sprintf("(%s <> '%s' OR (%s))", ind_expr, .esc(ind), .crit_to_sql(crit))
                     else paste0("(", .crit_to_sql(crit), ")"))
  }

  where_clause <- ""
  where_clause <- if (length(where_parts) > 0)
    paste0("WHERE ", paste(where_parts, collapse = " AND "))

  # -- 8. Assemble final SQL ---------------------------------------------
  limit_clause <- if (!is.na(max_rows) && max_rows > 0)
    sprintf("LIMIT %d", as.integer(max_rows))
  else
    ""

  with_clause <- ""
  if (nzchar(code_join)) {
    with_clause <- paste0(
      "WITH codemap(indicator, prefix) AS (VALUES ",
      paste(sprintf("('%s', '%s')", .esc(code_map$indicator), .esc(code_map$prefix)), collapse = ", "),
      ")")
  }

  sql <- paste(
    with_clause,
    "SELECT DISTINCT",
    paste0(select_list, ", ", ind_expr, " AS indicator"),
    paste0(from_join, code_join),
    where_clause,
    limit_clause
  )

  # -- 9. Register in_data as temp table if needed -----------------------
  if (use_in_data) {
    # Register the R data frame as a virtual table (zero-copy); pnr only
    duckdb::duckdb_register(conn, "tmp_in_data",
                            dplyr::distinct(as.data.frame(in_data)[, "pnr", drop = FALSE]),
                            overwrite = TRUE)
    on.exit(duckdb::duckdb_unregister(conn, "tmp_in_data"), add = TRUE)
  }

  # -- 10. Execute and return --------------------------------------------
  if (getOption("verbose_findrows", FALSE)) {
    cat("\n[find_rows_in_source] source =", datasource, "\n")
    cat(sql, "\n\n")
  }

  result <- DBI::dbGetQuery(conn, sql)
  tibble::as_tibble(result)
}

# Make column types compatible before bind_rows across sources:
# Date + POSIXct -> POSIXct, other differences -> character
.harmonize_types <- function(dfs) {
  cols <- unique(unlist(lapply(dfs, names)))
  for (cl in cols) {
    cls <- unique(unlist(lapply(dfs, function(d) if (cl %in% names(d)) class(d[[cl]])[1])))
    if (length(cls) <= 1L) next
    if (all(cls %in% c("Date", "POSIXct"))) {
      dfs <- lapply(dfs, function(d) { if (cl %in% names(d)) d[[cl]] <- as.POSIXct(d[[cl]]); d })
    } else {
      dfs <- lapply(dfs, function(d) { if (cl %in% names(d)) d[[cl]] <- as.character(d[[cl]]); d })
    }
  }
  dfs
}

# NULL if empty string / NA, else the value
.nz_or_null <- function(x) {
  x <- unlist(x)
  if (length(x) == 0L || is.na(x[1]) || !nzchar(trimws(x[1]))) NULL else trimws(x[1])
}

# Upper case, unique, without empty values and the placeholder "empty"
.norm_codes <- function(x) {
  if (is.null(x)) return(character(0))
  v <- toupper(normalize_vec(unlist(x)))
  v <- v[!is.na(v) & nzchar(v) & v != "EMPTY"]
  unique(v)
}

# Escape single quotes in SQL string literals
.esc <- function(x) gsub("'", "''", x, fixed = TRUE)

# Quote SQL identifiers
.q <- function(x) paste0('"', gsub('"', '""', x, fixed = TRUE), '"')

# Translate R-style criteria from add_indicator(crit=) to SQL:
#   "B" -> 'B', & / && -> AND, | / || -> OR
.crit_to_sql <- function(crit) {
  s <- gsub('"([^"]*)"', "'\\1'", crit)
  s <- gsub("\\s*&&?\\s*", " AND ", s)
  s <- gsub("\\s*\\|\\|?\\s*", " OR ", s)
  s
}

# Ensure a DuckDB connection with the parquet master data registered as views.
# Uses (in order) the given connection, a valid global 'duck_conn', or a new
# in-memory connection which is then stored as the global 'duck_conn'.
.ensure_duckdb <- function(conn = NULL) {
  .valid <- function(cn) !is.null(cn) && inherits(cn, "duckdb_connection") && DBI::dbIsValid(cn)

  if (!.valid(conn)) {
    if (exists("duck_conn", envir = .GlobalEnv) && .valid(get("duck_conn", envir = .GlobalEnv))) {
      conn <- get("duck_conn", envir = .GlobalEnv)
    } else {
      conn <- DBI::dbConnect(duckdb::duckdb(), dbdir = ":memory:")
      assign("duck_conn", conn, envir = .GlobalEnv)
    }
  }

  path <- getOption("dst_parquet_path",
                    if (exists("parquet_path", envir = .GlobalEnv))
                      get("parquet_path", envir = .GlobalEnv) else NULL)
  if (is.null(path)) {
    if (length(DBI::dbListTables(conn)) == 0L)
      warning("No parquet path set - use options(dst_parquet_path = \"...\").")
    return(conn)
  }

  # register views once per connection and path
  path <- normalizePath(path, winslash = "/", mustWork = TRUE)
  if (identical(.dst_duck_env$path, path) && identical(.dst_duck_env$conn, conn) &&
      length(DBI::dbListTables(conn)) > 0L) return(conn)

  .register_parquet_views(conn, path)
  .dst_duck_env$conn <- conn
  .dst_duck_env$path <- path
  conn
}

# remembers which connection/path already has the parquet views registered
.dst_duck_env <- new.env()

# Create a view per dataset folder / parquet file in 'path', and combined
# views for year split tables (name ending in 19xx/20xx).
.register_parquet_views <- function(conn, path) {
  entries <- list.files(path, full.names = TRUE, no.. = TRUE)
  view_names <- character(0)

  for (e in entries) {
    if (dir.exists(e)) {
      name <- tolower(basename(e))
      src  <- sprintf("read_parquet('%s/**/*.parquet', hive_partitioning = true, union_by_name = true)",
                      .esc(e))
    } else if (grepl("\\.parquet$", e, ignore.case = TRUE)) {
      name <- tolower(sub("\\.parquet$", "", basename(e), ignore.case = TRUE))
      src  <- sprintf("read_parquet('%s')", .esc(e))
    } else next
    if (!grepl("^[a-z_][a-z0-9_]*$", name)) next
    DBI::dbExecute(conn, sprintf("CREATE OR REPLACE VIEW %s AS SELECT * FROM %s", .q(name), src))
    view_names <- c(view_names, name)
  }

  # year split tables: lpr_adm2010 lpr_adm2011 ... -> lpr_adm (SAS: prefix search in %findrows)
  yr <- grepl("(19|20)[0-9]{2}$", view_names)
  bases <- unique(sub("_?(19|20)[0-9]{2}$", "", view_names[yr]))
  for (b in setdiff(bases, view_names)) {
    parts <- view_names[yr & sub("_?(19|20)[0-9]{2}$", "", view_names) == b]
    sql <- paste(sprintf("SELECT * FROM %s", .q(parts)), collapse = " UNION ALL BY NAME ")
    DBI::dbExecute(conn, sprintf("CREATE OR REPLACE VIEW %s AS %s", .q(b), sql))
  }
  invisible(view_names)
}

# Stop with an informative message if a table/view does not exist
.assert_table_exists <- function(conn, tbl, context = "") {
  if (!tolower(tbl) %in% tolower(DBI::dbListTables(conn)))
    stop("Table '", tbl, "' not found in DuckDB (source ", context,
         "). Check dst_parquet_path and the datasource definition.")
  invisible(TRUE)
}

# Column names of a table/view (metadata only)
.get_table_columns <- function(conn, tbl) {
  names(DBI::dbGetQuery(conn, sprintf("SELECT * FROM %s LIMIT 0", .q(tbl))))
}

# ============================================================================
# INTERNAL: merge_data()
# ============================================================================

# "FI_start" -> "<outcome>FIstartBe<indexdate>", "AF_start" -> "<outcome>startAF<indexdate>"
.rename_reduced <- function(nms, by_cols, outcome, indexdate) {
  idx <- if (is.null(indexdate)) "" else indexdate
  out <- nms
  i <- !nms %in% by_cols
  fn  <- sub("_.*$", "", nms[i])
  var <- sub("^[A-Z]{2}_", "", nms[i])
  out[i] <- ifelse(fn == "AF",
                   paste0(outcome, var, "AF", idx),
                   paste0(outcome, fn, var, "Be", idx))
  out
}

# Data for one set: element of a list (name <TYPE>_<SET>_ALL) or parquet file
.read_set <- function(inlib, type, set) {
  nm <- paste0(toupper(type), "_", toupper(set), "_ALL")
  if (is.list(inlib) && !is.data.frame(inlib)) {
    hit <- which(toupper(names(inlib)) == nm)
    return(if (length(hit)) inlib[[hit[1]]] else NULL)
  }
  if (is.null(inlib)) stop("merge_data: inlib not given (or set options(dst_work_dir = ...)).")
  f <- file.path(inlib, paste0(tolower(nm), ".parquet"))
  if (!file.exists(f)) return(NULL)
  arrow::read_parquet(f)
}

# ============================================================================
# INTERNAL: multico_score() / score_sets()
# ============================================================================

# Variables used in crit that hold dates as text (e.g. 'YYYY-MM-DD') -> Date
.text_dates <- function(ctx, vars) {
  for (v in intersect(vars, names(ctx))) {
    x <- ctx[[v]]
    if (is.character(x) && any(!is.na(x)) &&
        all(grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}", x[!is.na(x)])))
      ctx[[v]] <- as.Date(substr(x, 1, 10))
  }
  ctx
}

# Indicators making up a score: <score><number>, a regex or a vector of names
.score_components <- function(score, components = NULL) {
  nm <- indicators$name
  sel <- if (is.null(components)) {
    grepl(paste0("^", toupper(score), "[0-9]*$"), nm)
  } else if (length(components) == 1L) {
    grepl(toupper(components), nm)
  } else {
    nm %in% toupper(components)
  }
  comp <- indicators[sel & indicators$name != "FULL" & indicators$type != "LINK", ]
  # numeric order: charlson2 before charlson10
  num <- suppressWarnings(as.numeric(sub("^.*?([0-9]+)$", "\\1", comp$name)))
  comp[order(comp$type, num, comp$name), ]
}

# Extracted data for the components of one type: from inlib, else get_data()
.score_data <- function(type, names, inlib, keys, fetch, icd8) {
  got <- list()
  for (nm in names) {
    d <- tryCatch(.read_set(inlib, type, nm), error = function(e) NULL)
    if (!is.null(d)) {
      d$indicator <- nm
      got[[nm]] <- d
    }
  }
  missing <- setdiff(names, names(got))
  if (length(missing) > 0L) {
    if (!fetch) {
      warning("multico_score: no data for ", type, " ", paste(missing, collapse = " "),
              " (fetch = FALSE).")
    } else {
      res <- get_data(type = type, indicators = missing,
                      in_data = distinct(keys["pnr"]), icd8 = icd8)
      got <- c(got, res)
    }
  }
  if (length(got) == 0L) return(NULL)
  d <- dplyr::bind_rows(.harmonize_types(unname(got)))
  d$indicator <- toupper(d$indicator)
  d
}

# Make the variables used in a crit available in ctx (case-insensitive names,
# population variables, other scores). Returns list(ctx, missing).
.resolve_vars <- function(vars, ctx, key_cols, mcsdate, period_start, inlib,
                          popdata_env, fetch, icd8, stack, basedata) {
  missing <- character(0)
  for (v in setdiff(vars, names(ctx))) {
    # a. same name, other case
    hit <- names(ctx)[tolower(names(ctx)) == tolower(v)]
    if (length(hit)) { ctx[[v]] <- ctx[[hit[1]]]; next }

    # b. population table (birthdate, sex, ...)
    pop <- .score_popdata(popdata_env, inlib, ctx, fetch)
    if (!is.null(pop)) {
      hit <- names(pop)[tolower(names(pop)) == tolower(v)]
      if (length(hit)) {
        ctx[[v]] <- pop[[hit[1]]][match(ctx$pnr, pop$pnr)]
        next
      }
    }

    # c. another score, e.g. charlson or HeartFailDiag
    if (!toupper(v) %in% stack && nrow(.score_components(v)) > 0L) {
      sc <- multico_score(v, basedata = ctx[, key_cols, drop = FALSE], mcsdate = mcsdate,
                          period_start = period_start, inlib = inlib,
                          popdata = popdata_env$pop, fetch = fetch, icd8 = icd8,
                          keep_components = FALSE, merge = FALSE, .stack = stack)
      ctx[[v]] <- sc[[paste0(v, mcsdate)]][match(do.call(paste, ctx[key_cols]),
                                                 do.call(paste, sc[key_cols]))]
      next
    }
    missing <- c(missing, v)
  }
  list(ctx = ctx, missing = missing)
}

# Population table, loaded once: argument, population_full_all in inlib or extract
.score_popdata <- function(env, inlib, ctx, fetch) {
  if (isTRUE(env$tried)) return(env$pop)
  env$tried <- TRUE
  pop <- env$pop
  if (is.null(pop)) pop <- tryCatch(.read_set(inlib, "POPULATION", "FULL"), error = function(e) NULL)
  if (is.null(pop) && fetch && "POPULATION" %in% toupper(datasources$head)) {
    res <- tryCatch(get_full("POPULATION", in_data = distinct(ctx["pnr"])), error = function(e) list())
    if (length(res)) pop <- res[[1]]
  }
  if (is.null(pop)) return(NULL)
  pop <- as.data.frame(pop)
  # dates stored as text (e.g. from csv) -> Date
  for (cl in grep("date|dato", names(pop), ignore.case = TRUE, value = TRUE))
    if (is.character(pop[[cl]])) pop[[cl]] <- as.Date(pop[[cl]])
  if (!"sex" %in% tolower(names(pop)) && "koen" %in% tolower(names(pop))) {
    # SAS convention in the score definitions: sex 1 = female, 0 = male (koen 2 = female)
    pop$sex <- as.integer(as.character(pop[[names(pop)[tolower(names(pop)) == "koen"][1]]]) == "2")
    message("multico_score: sex derived from koen (1 = female, 0 = male).")
  }
  pop <- pop[!duplicated(pop$pnr), , drop = FALSE]
  env$pop <- pop
  pop
}

# ============================================================================
# INTERNAL: indicator_overview()
# ============================================================================

# Hjælpefunktion: skriv oversigten til Excel
write_indicator_xlsx <- function(out, file, by_type = TRUE) {

  sheets <- list(Alle = out)
  if (by_type && dplyr::n_distinct(out$type) > 1L) {
    sheets <- c(sheets, split(out, out$type))
  }
  # Excel tillader højst 31 tegn i arknavne
  names(sheets) <- substr(names(sheets), 1, 31)

  if (requireNamespace("openxlsx", quietly = TRUE)) {
    wb <- openxlsx::createWorkbook()
    hdr <- openxlsx::createStyle(textDecoration = "bold", fgFill = "#DDEBF7",
                                 border = "bottom")
    wrap <- openxlsx::createStyle(wrapText = TRUE, valign = "top")
    for (s in names(sheets)) {
      d <- as.data.frame(sheets[[s]])
      openxlsx::addWorksheet(wb, s)
      openxlsx::writeData(wb, s, d, headerStyle = hdr)
      openxlsx::freezePane(wb, s, firstRow = TRUE)
      openxlsx::addFilter(wb, s, row = 1, cols = seq_len(ncol(d)))
      openxlsx::setColWidths(wb, s, cols = seq_len(ncol(d)), widths = "auto")
      if ("codes" %in% names(d)) {
        cc <- which(names(d) == "codes")
        openxlsx::setColWidths(wb, s, cols = cc, widths = 60)
        openxlsx::addStyle(wb, s, wrap, rows = 2:(nrow(d) + 1), cols = cc, gridExpand = TRUE)
      }
    }
    openxlsx::saveWorkbook(wb, file, overwrite = TRUE)
  } else if (requireNamespace("writexl", quietly = TRUE)) {
    writexl::write_xlsx(lapply(sheets, as.data.frame), path = file)
  } else {
    stop("Hverken openxlsx eller writexl er installeret.")
  }

  message("Skrevet: ", normalizePath(file, mustWork = FALSE),
          " (", nrow(out), " rækker, ", length(sheets), " ark)")
}

cat("\n=== Utility functions loaded ===")
cat("\n")
