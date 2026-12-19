# ============================================================================
# DST Workflow - get_datasource()
# Look up the definition of a datasource in 'datasources'
# Help: mastercode/R/help/get_datasource.md
# Internal helper functions are in utilities.R
# ============================================================================

get_datasource <- function(head){
ds <- datasources %>%
   filter(toupper(.data$head) == !!toupper(head))

if (nrow(ds)==0L){
   stop("No datasource found for head = '", head, "'.")
   }
   
if (nrow(ds)>1L){
   stop("More datasource found for head = '", head, "'.\n Meta data sould be unique.")
   }

list(
    head       = ds$head[1],      # Short identifier used throughout
    source     = ds$source[1],    # Main data source, primarily used to distinquish hospital data sources 
    keytbl     = ds$keytbl[1],    # Data file with person id 
    datatbl    = ds$datatbl[1],   # Suppl data file, optional
    datatbl2   = ds$datatbl2[1],  # Additional suppl data file, optional
    key        = ds$key[1],       # Key to link keytbl, datatbl and datatbl2
    code       = ds$code[1],      # Variable with code used for dataextract with get()
    date       = ds$date[1],      # Date variable
    select     = ds$select[1]     # Default minimal list of variables being extracted
)
}
