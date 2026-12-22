# ============================================================================
# DST Workflow - analysis_setup()
# Study settings used as defaults by all analysis functions (Stata: globals.do)
# Help: mastercode/R/help/analysis_setup.md
# ============================================================================

#' Set the analysis settings of the study (Stata: globals)
#'
#' The analysis functions take their defaults from these settings, so the
#' calls in the report only state what differs. Settings not given keep
#' their current value; call without arguments to see the settings.
#'
#' @param index    Index date variable (Stata: $index).
#' @param exposure Exposure / grouping variable (Stata: $BGRP).
#' @param ref      Reference level of the exposure (Stata: $Ref).
#' @param fup      Follow-up times, in units of 'scale' (Stata: $FUP), e.g. c(1, 2.5, 5).
#' @param scale    Days per time unit: 365.25 = years.
#' @param per      Rates per 'per' time units (e.g. 100 person-years).
#' @param adjust   Covariates for adjusted analyses (Stata: $ADJ).
#' @param weights  Weight variable, e.g. "ipw" (Stata: $weight); NULL = none.
#' @param few      Counts below this are masked in reports and exports (Stata: $fewdata).
#' @param name     Name of the analysis/report, used in stored results (Stata: $repname).
#' @param outdir   Folder for figures and export files (Stata: $LocalOutDir).
#' @param store    File for stored results (Stata: rates.dta, cox.dta ...), .rds.
#' @return The settings (invisibly).
analysis_setup <- function(index, exposure, ref, fup, scale, per, adjust, weights,
                           few, name, outdir, store) {
  defaults <- list(index = "idate", exposure = NULL, ref = NULL, fup = c(1, 5),
                   scale = 365.25, per = 100, adjust = NULL, weights = NULL,
                   few = 5, name = "analysis", outdir = getwd(), store = NULL)
  for (nm in names(defaults))
    if (!exists(nm, envir = .dstw_settings, inherits = FALSE))
      assign(nm, defaults[[nm]], envir = .dstw_settings)
  args <- as.list(match.call())[-1]
  for (nm in names(args)) assign(nm, eval(args[[nm]], parent.frame()), envir = .dstw_settings)
  s <- mget(names(defaults), envir = .dstw_settings)
  if (length(args) == 0) print(utils::str(s))
  invisible(s)
}
