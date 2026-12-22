# ============================================================================
# DST Workflow - get_indicator()
# Look up the definition of an indicator in 'indicators'
# Help: mastercode/R/help/get_indicator.md
# Internal helper functions are in utilities.R
# ============================================================================

#' Definition of an indicator as a list (type, name, short_txt, codes, icd8, w,
#' wdays, crit); type and name are matched case-insensitively.
get_indicator <- function(type, name) {
  ind <- indicators %>%
    dplyr::filter(.data$type == !!toupper(type), .data$name == !!toupper(name))
  
  if (nrow(ind) == 0L) {
    stop("No indicator found for type = '", type, "' and name = '", name, "'.")
  }
  if (nrow(ind) > 1L) {
    stop("Several indicators found for type = '", type, "' and name = '", name, "'; metadata should be unique.")
  }
  
  list(
    type      = ind$type[1],
    name      = ind$name[1],
    short_txt = ind$short_txt[1],
    codes     = ind$codes[[1]],   # vector
    icd8      = ind$icd8[[1]],    # vector (possibly empty)
    w         = ind$w[1],
    wdays     = ind$wdays[1],
    crit      = ind$crit[1]
  )
}
