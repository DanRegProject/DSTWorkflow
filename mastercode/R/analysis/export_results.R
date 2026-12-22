# ============================================================================
# DST Workflow - export_results()
# Masked download file with the results needed for the paper's tables
# Help: mastercode/R/help/export_results.md
# ============================================================================

#' Write results to a download file for export from the data environment
#'
#' One Excel sheet per result with small counts masked (as report()), plus a
#' sheet with information on the analysis (settings, date, masking rule).
#' Only aggregated results are written - never person level data.
#'
#' @param ...     Named results, e.g. table1 = t1, rates = rates, hr = hr.
#' @param file    Excel file (default <outdir>/<name>_export.xlsx).
#' @param few     Masking limit (default from analysis_setup()).
#' @param figures Optional file names of figures to list in the information sheet.
#' @return The file name (invisibly).
export_results <- function(..., file = NULL, few = setting("few"), figures = NULL) {
  res <- list(...)
  if (is.null(names(res)) || any(names(res) == "")) stop("export_results: give results as name = result.")
  if (is.null(file)) file <- file.path(setting("outdir"), paste0(setting("name"), "_export.xlsx"))
  sheets <- lapply(res, function(x) {
    if (inherits(x, "dstw_table1")) x$smd <- if ("smd" %in% names(x)) round(x$smd, 3) else NULL
    as.data.frame(.mask_result(x, few))
  })
  info <- data.frame(
    item = c("Analysis", "Created", "R version", "Masking", "Index date", "Exposure", "Reference",
             "Follow-up", "Weights", "Results", "Figures"),
    value = c(setting("name") %||% "", format(Sys.time(), "%Y-%m-%d %H:%M"), R.version.string,
              sprintf("Counts 1-%d shown as '<%d'; dependent numbers removed", few - 1, few),
              setting("index") %||% "", setting("exposure") %||% "", as.character(setting("ref") %||% ""),
              paste(setting("fup"), collapse = " "), setting("weights") %||% "none",
              paste(names(res), collapse = ", "), paste(figures, collapse = ", ")))
  sheets <- c(list(info = info), sheets)
  if (requireNamespace("openxlsx", quietly = TRUE)) {
    openxlsx::write.xlsx(sheets, file, overwrite = TRUE)
  } else writexl::write_xlsx(sheets, file)
  message("export_results: ", file)
  invisible(file)
}

`%||%` <- function(a, b) if (is.null(a)) b else a
