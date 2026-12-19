# ============================================================================
# DST Workflow - get_indicator()
# Look up the definition of an indicator in 'indicators'
# Help: mastercode/R/help/get_indicator.md
# Internal helper functions are in utilities.R
# ============================================================================

get_indicator <- function(type, name) {
  # Filtrér den relevante indikator
  ind <- indicators %>%
    dplyr::filter(.data$type == !!toupper(type), .data$name == !!toupper(name))
  
  if (nrow(ind) == 0L) {
    stop("Ingen indikator fundet for type='", type, "' og name='", name, "'.")
  }
  if (nrow(ind) > 1L) {
    stop("Flere indikatorer fundet for type='", type, "' og name='", name, "'. Metadata bør være unikke.")
  }
  
  # Ekstrahér de centrale felter
  list(
    type      = ind$type[1],
    name      = ind$name[1],
    short_txt = ind$short_txt[1],
    codes     = ind$codes[[1]],   # vektor
    icd8      = ind$icd8[[1]],    # vektor eller NULL
    w         = ind$w[1],
    wdays     = ind$wdays[1],
    crit      = ind$crit[1]
  )
}
