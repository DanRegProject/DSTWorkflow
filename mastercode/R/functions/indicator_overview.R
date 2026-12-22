# ============================================================================
# DST Workflow - indicator_overview()
# Overview of the indicators in 'indicators', optionally written to Excel
# Help: mastercode/R/help/indicator_overview.md
# Internal helper functions are in utilities.R
# ============================================================================

#' Overview of the defined indicators
#'
#' @param type    NULL (all) or vector of types, e.g. "DIAG" or c("DIAG","LMDB").
#' @param name    NULL or a regular expression on the name, e.g. "^LIB_" or "BLEED".
#' @param code    NULL or a regular expression on the codes, e.g. "^DI6" (indicators
#'                with at least one matching code).
#' @param long    FALSE: one row per indicator with the codes in one cell;
#'                TRUE: one row per code (handy for filtering in Excel; needs tidyr).
#' @param file    NULL or path of an .xlsx file to write.
#' @param by_type TRUE: one sheet per type in the Excel file (plus one with all).
#' @param ind     The indicator table (default the global object 'indicators').
#'
#' @return tibble with the overview (invisibly when written to file).
indicator_overview <- function(type    = NULL,
                               name    = NULL,
                               code    = NULL,
                               long    = FALSE,
                               file    = NULL,
                               by_type = TRUE,
                               ind     = indicators) {

  x <- ind

  # the arguments have the same names as the columns; copy them to avoid data masking mix-ups
  sel_type <- if (is.null(type)) NULL else toupper(type)
  sel_name <- name

  if (!is.null(sel_type)) {
    x <- dplyr::filter(x, .data$type %in% .env$sel_type)
  }
  if (!is.null(sel_name)) {
    x <- dplyr::filter(x, stringr::str_detect(.data$name,
                                              stringr::regex(.env$sel_name, ignore_case = TRUE)))
  }
  if (!is.null(code)) {
    hit <- vapply(x$codes, function(v) any(stringr::str_detect(v, stringr::regex(code, ignore_case = TRUE))),
                  logical(1))
    x <- x[hit, ]
  }

  if (nrow(x) == 0L) {
    message("No indicators match the selection.")
    return(invisible(x))
  }

  collapse <- function(v) if (length(v) == 0L) "" else paste(v, collapse = " ")

  if (!long) {
    out <- x %>%
      dplyr::transmute(
        type,
        name,
        short_txt,
        n_codes = lengths(codes),
        codes   = vapply(codes, collapse, character(1)),
        icd8    = vapply(icd8,  collapse, character(1)),
        w,
        wdays,
        crit
      )
  } else {
    out <- x %>%
      dplyr::select(type, name, short_txt, codes, icd8, w, wdays, crit) %>%
      dplyr::mutate(
        icd8  = vapply(icd8, collapse, character(1)),
        codes = lapply(codes, function(v) if (length(v) == 0L) NA_character_ else v)
      ) %>%
      tidyr::unnest_longer(codes, values_to = "code") %>%
      dplyr::relocate(code, .after = short_txt)
  }

  out <- dplyr::arrange(out, .data$type, .data$name)

  if (!is.null(file)) {
    write_indicator_xlsx(out, file = file, by_type = by_type)
    return(invisible(out))
  }

  out
}

# ---------------------------------------------------------------------------
# Examples
# ---------------------------------------------------------------------------
# indicator_overview()                                  # all indicators in the console
# indicator_overview(type = "DIAG")                     # diagnoses only
# indicator_overview(type = c("LMDB", "LAB"), name = "^LIB_")
# indicator_overview(code = "^DI6")                     # all with a code starting with DI6
# indicator_overview(type = "DIAG", long = TRUE)        # one row per code
#
# indicator_overview(file = "indicators_all.xlsx")      # all, one sheet per type
# indicator_overview(name = "^LIB_", long = TRUE,
#                    file = "p006_indicator_codes.xlsx")
