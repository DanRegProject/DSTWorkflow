# ============================================================================
# DST Workflow - read_data()
# Read data saved with save_data()
# Help: mastercode/R/help/read_data.md
# ============================================================================

#' Read a parquet file saved with save_data()
#'
#' @param name Name without extension, e.g. "diag_hf_all" or "mypop" (case ignored).
#' @param dir  Folder (default getOption("dst_work_dir")).
#' @return tibble.
read_data <- function(name, dir = getOption("dst_work_dir")) {
  if (is.null(dir)) stop("read_data: dir not given (or set options(dst_work_dir = ...)).")
  f <- file.path(dir, paste0(tolower(name), ".parquet"))
  if (!file.exists(f)) stop("read_data: file not found: ", f)
  tibble::as_tibble(arrow::read_parquet(f))
}
