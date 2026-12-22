# ============================================================================
# DST Workflow - add_datasource()
# Define a datasource (SAS: %DatasourceDef); kept in the object 'datasources'
# Help: mastercode/R/help/add_datasource.md
# Internal helper functions are in utilities.R
# ============================================================================

# Metadata structure to identify datasources on Statistics Denmark
datasources <- tibble::tibble(
  head     = character(),
  source   = list(),   # list column, e.g. c("LPR","PRIV","PSYK","LPR3")
  keytbl   = list(),   # list column, e.g. c("lpr_adm", "priv_adm", ...)
  datatbl  = list(),   # list column
  datatbl2 = list(),   # list column
  key      = character(),
  code     = character(),
  date     = character(),
  select   = list()
)

#' Define (or redefine) a datasource (SAS: %DatasourceDef)
#'
#' Table names are given per source (one per source, or one shared by all) as a
#' string "lpr_adm priv_adm" or a vector. A definition with an existing head
#' replaces the old one.
#' @return The new row of 'datasources' (invisibly).
add_datasource <- function(
    head,                # Short identifier used throughout
    source,              # Main data source(s), primarily used to distinguish hospital data sources
    keytbl,              # Data file with person id 
    datatbl  = "",       # Suppl data file, optional
    datatbl2 = "",       # Additional suppl data file, optional
    key      = "",       # Key to link keytbl, datatbl and datatbl2
    code     = "",       # Variable with the codes used for extraction with get_data()
    date     = "",       # Date variable
    select   = ""        # Default minimal list of variables being extracted
) {
  if (missing(head) || missing(source) || missing(keytbl)) {
    stop("head, source, and keytbl must be specified")
  }
  
  src_v   <- normalize_vec(source)
  key_tbl_v <- normalize_vec(keytbl)
  data_tbl_v  <- normalize_vec(datatbl)
  data_tbl2_v <- normalize_vec(datatbl2)
  select_v <- normalize_vec(select)
  
  # keytbl, datatbl and datatbl2: one table, or one per source

  check_len(key_tbl_v,   "keytbl", length(src_v))
  if (!missing(datatbl)){
    check_len(data_tbl_v,  "datatbl", length(key_tbl_v))
  } 
  if (!missing(datatbl2)){
    check_len(data_tbl2_v,  "datatbl2", length(key_tbl_v))
  } 
  
  new_row <- tibble::tibble(
    head     = as.character(head),
    source   = list(src_v),
    keytbl   = list(key_tbl_v),
    datatbl  = list(data_tbl_v),
    datatbl2 = list(data_tbl2_v),
    key      = as.character(key),
    code     = as.character(code),
    date     = as.character(date),
    select   = list(select_v)
  )
  
  existing_idx <- which(datasources$head == head)
  if (length(existing_idx) > 0) {
    datasources <<- dplyr::bind_rows(
      datasources[-existing_idx, ],
      new_row
    )
  } else {
    datasources <<- dplyr::bind_rows(datasources, new_row)
  }
  
  invisible(new_row)
}
