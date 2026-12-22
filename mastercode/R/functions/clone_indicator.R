# ============================================================================
# DST Workflow - clone_indicator()
# Copy an indicator to a new type and/or name
# Help: mastercode/R/help/clone_indicator.md
# Internal helper functions are in utilities.R
# ============================================================================

#' Copy an indicator to a new type and/or name, optionally with new short_txt,
#' w, wdays or crit (codes and ICD-8 codes are kept).
clone_indicator <- function(
    from_type,
    from_name,
    to_type  = from_type,
    to_name,
    short_txt = NULL,  # NULL: as the original
    w        = NULL,   # NULL: as the original
    wdays    = NULL,   # NULL: as the original
    crit     = NULL    # NULL: as the original
) {
  orig <- get_indicator(from_type, from_name)
  
  if (is.null(short_txt)) short_txt <- orig$short_txt
  if (is.null(w))        w        <- orig$w
  if (is.null(wdays))    wdays    <- orig$wdays
  if (is.null(crit))     crit     <- orig$crit
  
  # codes/icd8 passed to add_indicator() as one space separated string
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
