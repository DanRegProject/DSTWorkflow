# ============================================================================
# DST Workflow - store_results()
# Keep results in the study's result database (Stata: storeRates, storeHR, storeGLM)
# Help: mastercode/R/help/store_results.md
# ============================================================================

#' Store results in the study's result database (Stata: storeRates, storeHR ...)
#'
#' The database is one .rds file with a table per result name. Rows from an
#' earlier run of the same analysis (id) are replaced, so results from several
#' reports (e.g. main and sensitivity analyses) can be kept side by side.
#'
#' @param ...  Named results, e.g. rates = rates, hr = bind_rows(hr_crude, hr_adj).
#' @param id   Identifier of the analysis/report (default the name from analysis_setup()).
#' @param file The database file (default the 'store' setting).
#' @return The updated database (invisibly).
store_results <- function(..., id = setting("name"), file = setting("store")) {
  res <- list(...)
  if (is.null(file)) stop("store_results: no file (set analysis_setup(store = ...)).")
  if (is.null(names(res)) || any(names(res) == "")) stop("store_results: give results as name = result.")
  db <- if (file.exists(file)) readRDS(file) else list()
  for (nm in names(res)) {
    new <- tibble::as_tibble(res[[nm]]); new <- dplyr::mutate(new, id = id, .before = 1)
    old <- db[[nm]]
    db[[nm]] <- dplyr::bind_rows(if (!is.null(old)) old[old$id != id, , drop = FALSE], new)
  }
  saveRDS(db, file)
  message("store_results: ", paste(names(res), collapse = ", "), " stored for '", id, "' in ", file)
  invisible(db)
}

#' Read the study's result database (all results, or one by name)
read_results <- function(name = NULL, file = setting("store")) {
  db <- readRDS(file)
  if (is.null(name)) db else db[[name]]
}
