# ============================================================================
# DST Workflow - get_datasource()
# Look up the definition of a datasource in 'datasources'
# Help: mastercode/R/help/get_datasource.md
# Internal helper functions are in utilities.R
# ============================================================================

#' Definition of a datasource as a list (head, source, keytbl, datatbl, datatbl2,
#' key, code, date, select); head is matched case-insensitively.
get_datasource <- function(head) {
  ds <- dplyr::filter(datasources, toupper(.data$head) == !!toupper(head))
  if (nrow(ds) == 0L) stop("No datasource found for head = '", head, "'.")
  if (nrow(ds) > 1L)  stop("Several datasources found for head = '", head, "'; metadata should be unique.")

  list(
    head       = ds$head[1],      # Short identifier used throughout
    source     = ds$source[1],    # Main data source(s), primarily used to distinguish hospital data sources
    keytbl     = ds$keytbl[1],    # Data file with person id 
    datatbl    = ds$datatbl[1],   # Suppl data file, optional
    datatbl2   = ds$datatbl2[1],  # Additional suppl data file, optional
    key        = ds$key[1],       # Key to link keytbl, datatbl and datatbl2
    code       = ds$code[1],      # Variable with the codes used for extraction with get_data()
    date       = ds$date[1],      # Date variable
    select     = ds$select[1]     # Default minimal list of variables being extracted
  )
}
