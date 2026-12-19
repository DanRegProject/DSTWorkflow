# ============================================================================
# DST Workflow - save_data()
# Save extracted data (a named list of data frames) as parquet files
# Help: mastercode/R/help/save_data.md
# ============================================================================

#' Save a named list of data frames as parquet files
#'
#' @param data_list Named list of data frames, e.g. the result of get_data(),
#'                  or list(studie = studie).
#' @param dir       Folder (default getOption("dst_work_dir")).
#' @return data_list (invisibly). One file per element: <name in lower case>.parquet
save_data <- function(data_list, dir = getOption("dst_work_dir")) {
  if (is.null(dir)) stop("save_data: dir not given (or set options(dst_work_dir = ...)).")
  if (is.list(data_list) && !is.data.frame(data_list) && length(data_list) == 0L)
    return(invisible(data_list))   # nothing extracted
  if (is.data.frame(data_list) || is.null(names(data_list)) || any(!nzchar(names(data_list))))
    stop("save_data: data_list must be a named list, e.g. list(studie = studie).")
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  for (nm in names(data_list)) {
    f <- file.path(dir, paste0(tolower(nm), ".parquet"))
    arrow::write_parquet(data_list[[nm]], f)
    log_message(sprintf("Saved %s (%d rows)", basename(f), nrow(data_list[[nm]])))
  }
  invisible(data_list)
}
