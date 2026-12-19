# ============================================================================
# DST Workflow - clone_indicator()
# Copy an indicator to a new type and/or name
# Help: mastercode/R/help/clone_indicator.md
# Internal helper functions are in utilities.R
# ============================================================================

clone_indicator <- function(
    from_type,
    from_name,
    to_type  = from_type,
    to_name,
    short_txt = NULL,  # hvis NULL: brug original short_txt
    w        = NULL,   # hvis NULL: brug original w
    wdays    = NULL,   # hvis NULL: brug original wdays
    crit     = NULL    # hvis NULL: brug original crit
) {
  orig <- get_indicator(from_type, from_name)
  
  # brug original short_txt hvis ikke andet er angivet
  if (is.null(short_txt)) short_txt <- orig$short_txt
  if (is.null(w))        w        <- orig$w
  if (is.null(wdays))    wdays    <- orig$wdays
  if (is.null(crit))     crit     <- orig$crit
  
  # codes/icd8 skal ind som streng til add_indicator (hvis din add_indicator forventer én streng)
  # Vi samler vektoren til én streng med mellemrum
  codes_str <- paste(orig$codes, collapse = " ")
  icd8_str  <- if (is.null(orig$icd8)) "" else paste(orig$icd8, collapse = " ")
  
  add_indicator(
    type      = to_type,
    name      = to_name,
    short_txt = short_txt,
    code      = codes_str,
    icd8      = icd8_str,
    w         = w,
    wdays     = wdays,
    crit      = crit
  )
}
