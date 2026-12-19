# ============================================================================
# DST Workflow - score_sets()
# Indicators needed to compute one or more scores with multico_score()
# Help: mastercode/R/help/score_sets.md
# ============================================================================

#' Indicators that must be extracted for the given scores, by datasource type
#'
#' Collects the components of each score (<score>1, <score>2, ...) and,
#' through crit of CPR/OTH components, the components of other scores they
#' refer to (e.g. charlson in segal, HeartFailDiag in cha2ds2vasc).
#'
#' @param scores Score names, e.g. c("charlson", "cha2ds2vasc") or "charlson segal".
#' @return Named list by type (e.g. DIAG, LMDB) of indicator names, suitable for
#'         get_data(type, indicators = ...).
score_sets <- function(scores) {
  todo <- toupper(normalize_vec(scores))
  done <- character(0)
  hits <- indicators[0, ]
  while (length(todo) > 0L) {
    sc <- todo[1]; todo <- todo[-1]
    if (sc %in% done) next
    done <- c(done, sc)
    comp <- .score_components(sc)
    if (nrow(comp) == 0L) {
      warning("score_sets: no indicators found for score '", sc, "'.")
      next
    }
    hits <- dplyr::bind_rows(hits, comp)
    # other scores referred to in crit of CPR/OTH components
    crits <- comp$crit[!comp$type %in% toupper(datasources$head) & !is.na(comp$crit) & nzchar(comp$crit)]
    vars  <- unique(toupper(unlist(lapply(crits, function(cr)
      tryCatch(all.vars(rlang::parse_expr(cr)), error = function(e) character(0))))))
    for (v in setdiff(vars, done))
      if (nrow(.score_components(v)) > 0L) todo <- c(todo, v)
  }
  hits <- hits[hits$type %in% toupper(datasources$head), ]
  hits <- hits[!duplicated(hits[, c("type", "name")]), ]
  lapply(split(hits$name, hits$type), unique)
}
