# ============================================================================
# DST Workflow - get_full()
# Full extract of a datasource for a population (SAS: %subsetdata)
# Help: mastercode/R/help/get_full.md
# Internal helper functions are in utilities.R
# ============================================================================

#' Full extract of a datasource for a population (SAS: %subsetdata)
#'
#' Uses get_data() with an indicator FULL without codes and all variables, so
#' key table and data tables are joined as defined with add_datasource().
#' @return list with one tibble named <TYPE>_FULL_ALL.
get_full <- function(type, in_data = NULL, ...) {
  type <- toupper(type)
  add_indicator(type = type, name = "FULL", short_txt = "Full extract", code = "")
  get_data(type = type, indicators = "FULL", in_data = in_data, getvar = "*", ...)
}
