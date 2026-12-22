# ============================================================================
# DST Workflow - join_trt_periods()
# Treatment periods with any of several drugs (SAS: %jointrtPeriods)
# Help: mastercode/R/help/join_trt_periods.md
# ============================================================================

#' Join treatment periods of several drugs (SAS: %jointrtPeriods)
#'
#' The union of the periods: a person is in treatment when treated with any of
#' the drugs. Overlapping periods are joined; a period starting the day after
#' another ends is kept separate (as in SAS).
#'
#' @param periods Named list of period data frames from trt_periods(); the name
#'                of each element is the prefix of its start/end variables
#'                (<name>start, <name>end), e.g. list(ace = ace_per, loop = loop_per).
#' @param name    Prefix of the joined period variables.
#' @return tibble with pnr, <name>start, <name>end.
join_trt_periods <- function(periods, name) {
  if (!is.list(periods) || is.data.frame(periods) || is.null(names(periods)))
    stop("join_trt_periods: periods must be a named list, e.g. list(ace = ace_per, loop = loop_per).")
  all <- dplyr::bind_rows(lapply(names(periods), function(pv) {
    d <- as.data.frame(periods[[pv]]); cols <- .period_cols(d, pv)
    tibble::tibble(pnr = d$pnr, .s = as.Date(d[[cols[1]]]), .e = as.Date(d[[cols[2]]]))
  }))
  out <- all %>%
    dplyr::filter(!is.na(.s)) %>%
    dplyr::arrange(pnr, .s, .e) %>%
    dplyr::group_by(pnr) %>%
    # new period when the start is after the end of all earlier periods
    dplyr::mutate(.prev_end = dplyr::lag(cummax(as.numeric(.e))),
                  .grp = cumsum(is.na(.prev_end) | as.numeric(.s) > .prev_end)) %>%
    dplyr::group_by(pnr, .grp) %>%
    dplyr::summarise(.s = min(.s), .e = max(.e), .groups = "drop") %>%
    dplyr::select(pnr, .s, .e)
  names(out) <- c("pnr", paste0(name, "start"), paste0(name, "end"))
  attr(out[[2]], "label") <- paste(name, "treatment period start (", paste(names(periods), collapse = ", "), ")")
  attr(out[[3]], "label") <- paste(name, "treatment period end (", paste(names(periods), collapse = ", "), ")")
  out
}
