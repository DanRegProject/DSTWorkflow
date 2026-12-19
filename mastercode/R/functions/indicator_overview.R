# ============================================================================
# DST Workflow - indicator_overview()
# Overview of the indicators in 'indicators', optionally written to Excel
# Help: mastercode/R/help/indicator_overview.md
# Internal helper functions are in utilities.R
# ============================================================================

#' Lav en oversigt over indikatorer
#'
#' @param type    NULL (alle) eller vektor af typer, fx "DIAG" eller c("DIAG","LMDB")
#' @param name    NULL eller et regulært udtryk på navnet, fx "^LIB_" eller "BLEED"
#' @param code    NULL eller et regulært udtryk på koderne, fx "^DI6" (finder indikatorer med mindst én matchende kode)
#' @param long    FALSE: én række pr. indikator med koderne samlet i én celle
#'                TRUE:  én række pr. kode (godt til filtrering og opslag i Excel)
#' @param file    NULL eller sti til .xlsx-fil, der skrives
#' @param by_type TRUE: ét ark pr. type i Excel-filen (plus et samlet ark)
#' @param ind     indikatortabellen (standard: det globale objekt 'indicators')
#'
#' @return tibble med oversigten (usynligt, hvis der skrives til fil)
indicator_overview <- function(type    = NULL,
                               name    = NULL,
                               code    = NULL,
                               long    = FALSE,
                               file    = NULL,
                               by_type = TRUE,
                               ind     = indicators) {

  x <- ind

  # Argumenterne hedder det samme som kolonnerne; kopiér dem, så data masking ikke forveksler dem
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
    message("Ingen indikatorer matcher udvælgelsen.")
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
# Eksempler
# ---------------------------------------------------------------------------
# indicator_overview()                                  # alle indikatorer i konsollen
# indicator_overview(type = "DIAG")                     # kun diagnoser
# indicator_overview(type = c("LMDB", "LAB"), name = "^LIB_")
# indicator_overview(code = "^DI6")                     # alle med en kode der starter med DI6
# indicator_overview(type = "DIAG", long = TRUE)        # én række pr. kode
#
# indicator_overview(file = "indikatorer_alle.xlsx")    # alle, ét ark pr. type
# indicator_overview(name = "^LIB_", long = TRUE,
#                    file = "p006_indikatorer_koder.xlsx")
