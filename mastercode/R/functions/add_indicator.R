# ============================================================================
# DST Workflow - add_indicator()
# Define an indicator (SAS: %IndicatorDef); kept in the object 'indicators'
# Help: mastercode/R/help/add_indicator.md
# Internal helper functions are in utilities.R
# ============================================================================

# Metadata structure to define indicators from any datasource on Statistics Denmark
indicators <- tibble::tibble(
  type      = character(),
  name      = character(),
  short_txt = character(),
  codes     = list(),      # list column, e.g. c("DI48","DE10",...)
  icd8      = list(),      # list column, ICD-8 codes if relevant
  w         = numeric(),   # weight in scores (multico_score)
  wdays     = numeric(),   # window in days before the index date (multico_score)
  crit      = character()
)

#' Define (or redefine) an indicator (SAS: %IndicatorDef)
#'
#' type is the datasource head (DIAG, LMDB, ...) or CPR/OTH/LINK for score
#' definitions; codes are prefixes, given as "DI48 DE10" or a vector. Type,
#' name and codes are stored in upper case. A definition with an existing
#' type and name replaces the old one (e.g. local definitions after common.R).
#' @return The new row of 'indicators' (invisibly).
add_indicator <- function(
    type,
    name,
    short_txt = "",
    code,
    icd8   = NULL,
    w      = NA,
    wdays  = NA,
    crit   = ""
) {
  if (missing(type) || missing(name) || missing(code)) {
    stop("add_indicator: type, name and code must be given (code = \"\" for none).")
  }
 
  code_vec <- normalize_vec(code)
  icd8_vec <- normalize_vec(icd8)
  
  # w/wdays as numeric, NA if empty
  w_num     <- to_num_or_na(w)
  wdays_num <- to_num_or_na(wdays)
  
  new_row <- tibble::tibble(
    type      = toupper(as.character(type)),
    name      = toupper(as.character(name)),
    short_txt = as.character(short_txt),
    codes     = list(toupper(code_vec)),
    icd8      = list(toupper(icd8_vec)),
    w         = w_num,
    wdays     = wdays_num,
    crit      = as.character(crit)
  )
  
  # replace an existing definition (same type and name), as the SAS macros do
  existing_idx <- which(indicators$type == toupper(type) & indicators$name == toupper(name))
  if (length(existing_idx) > 0) {
    indicators <<- dplyr::bind_rows(
      indicators[-existing_idx, ],
      new_row
    )
  } else {
    indicators <<- dplyr::bind_rows(indicators, new_row)
  }
  
  invisible(new_row)
}
