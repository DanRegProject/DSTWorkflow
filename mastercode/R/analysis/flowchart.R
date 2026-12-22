# ============================================================================
# DST Workflow - flowchart()
# Sequential exclusions with a flowchart table (Stata: genFlowline)
# Help: mastercode/R/help/flowchart.md
# ============================================================================

#' Apply exclusion criteria in sequence and keep the flowchart (Stata: genFlowline)
#'
#' Each criterion is a named condition; persons fulfilling it (and not
#' excluded by an earlier criterion) are excluded. Missing values in a
#' condition do not exclude.
#'
#' @param data Study data.
#' @param ...  Exclusion criteria as "text" = condition, e.g.
#'             "Death before index" = deathdate < idate.
#' @param by   Optional grouping variable(s) for counts per group (e.g. the exposure).
#' @return The remaining data, with the flowchart table as attribute "flowchart"
#'         (get it with flow_table()).
flowchart <- function(data, ..., by = NULL) {
  crit <- rlang::enquos(...)
  if (length(crit) == 0 || any(names(crit) == "")) stop("flowchart: give criteria as \"text\" = condition.")
  grp <- .strata_label(data, by)
  count <- function(keep) table(factor(grp[keep], levels = unique(grp)))
  keep <- rep(TRUE, nrow(data))
  rows <- list(tibble::tibble(step = 0L, text = "Study population before exclusions",
                              group = names(count(keep)), excluded = NA_integer_,
                              n = as.integer(count(keep))))
  for (i in seq_along(crit)) {
    hit <- rlang::eval_tidy(crit[[i]], data) %in% TRUE & keep
    ex <- count(hit)
    keep <- keep & !hit
    rows[[i + 1]] <- tibble::tibble(step = i, text = names(crit)[i], group = names(ex),
                                    excluded = as.integer(ex), n = as.integer(count(keep)))
  }
  out <- data[keep, , drop = FALSE]
  attr(out, "flowchart") <- .as_result(dplyr::bind_rows(rows), "flow")
  message(sprintf("flowchart: %d of %d remain", sum(keep), length(keep)))
  out
}

#' The flowchart table of data made with flowchart()
flow_table <- function(data) attr(data, "flowchart")
