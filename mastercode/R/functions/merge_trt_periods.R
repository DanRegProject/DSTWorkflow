# ============================================================================
# DST Workflow - merge_trt_periods()
# Treatment periods before, at and after an index date (SAS: %mergetrtPeriods)
# Help: mastercode/R/help/merge_trt_periods.md
# ============================================================================

#' Merge treatment periods onto a study population (SAS: %mergetrtPeriods)
#'
#' For each pnr and index date the last period ending before the index date,
#' the period covering the index date and the first period starting after it.
#'
#' @param basedata  Study population with pnr and the index date (several rows
#'                  per pnr allowed).
#' @param perdata   Periods with pnr, <pervar>start and <pervar>end, e.g. from
#'                  trt_periods() or join_trt_periods().
#' @param indexdate Name of the index date in basedata.
#' @param pervar    Prefix of the period variables in perdata.
#' @param postfix   Text added to the new variable names.
#' @return basedata with <pervar>stbe/enbe, stdu/endu and staf/enaf<indexdate><postfix>.
merge_trt_periods <- function(basedata, perdata, indexdate, pervar, postfix = "") {
  cols <- .period_cols(perdata, pervar)
  keys <- dplyr::distinct(as.data.frame(basedata)[, c("pnr", indexdate), drop = FALSE])
  p <- tibble::tibble(pnr = perdata$pnr, .s = as.Date(perdata[[cols[1]]]), .e = as.Date(perdata[[cols[2]]]))
  j <- dplyr::inner_join(keys, p, by = "pnr", relationship = "many-to-many")
  j$.i <- as.Date(j[[indexdate]])
  nm <- function(x) paste0(pervar, x, indexdate, postfix)

  pick <- function(d, which) d %>%
    dplyr::arrange(pnr, .data[[indexdate]], .s) %>%
    dplyr::group_by(pnr, .data[[indexdate]]) %>%
    dplyr::slice(if (which == "last") dplyr::n() else 1L) %>%
    dplyr::ungroup()
  be <- pick(dplyr::filter(j, .e < .i), "last")                  # last period ending before
  du <- pick(dplyr::filter(j, .s <= .i & .i <= .e), "first")     # period covering the index date
  af <- pick(dplyr::filter(j, .s > .i), "first")                 # first period starting after
  if (anyDuplicated(dplyr::filter(j, .s <= .i & .i <= .e)[, c("pnr", indexdate)]))
    warning("merge_trt_periods: overlapping periods cover the index date; the earliest is used ",
            "(join overlapping periods with join_trt_periods()).")

  lab <- c(stbe = "Startdate last %s period before %s",  enbe = "Enddate last %s period before %s",
           stdu = "Startdate current %s period covering %s", endu = "Enddate current %s period covering %s",
           staf = "Startdate first %s period after %s",  enaf = "Enddate first %s period after %s")
  out <- keys
  for (part in list(list(be, "stbe", "enbe"), list(du, "stdu", "endu"), list(af, "staf", "enaf"))) {
    d <- part[[1]][, c("pnr", indexdate, ".s", ".e")]
    names(d)[3:4] <- c(nm(part[[2]]), nm(part[[3]]))
    out <- dplyr::left_join(out, d, by = c("pnr", indexdate))
    attr(out[[nm(part[[2]])]], "label") <- sprintf(lab[[part[[2]]]], pervar, indexdate)
    attr(out[[nm(part[[3]])]], "label") <- sprintf(lab[[part[[3]]]], pervar, indexdate)
  }
  basedata %>%
    dplyr::select(-dplyr::any_of(setdiff(names(out), c("pnr", indexdate)))) %>%
    dplyr::left_join(out, by = c("pnr", indexdate))
}
