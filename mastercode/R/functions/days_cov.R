# ============================================================================
# DST Workflow - days_cov()
# Days covered by treatment in a window before or after an index date (SAS: %DaysCov)
# Help: mastercode/R/help/days_cov.md
# ============================================================================

#' Days covered by treatment periods and proportion of days covered (SAS: %DaysCov)
#'
#' Sums, per pnr and index date, the days covered by treatment periods in the
#' window [indexdate + days, indexdate] (days < 0) or [indexdate,
#' min(indexdate + days, censor)] (days > 0). Days are counted as end - start,
#' as in SAS. The proportion of days covered (PDC) is the sum divided by the
#' length of the window.
#'
#' @param basedata  Study population with pnr and the index date.
#' @param perdata   Periods with pnr, <pervar>start, <pervar>end. Overlapping
#'                  periods are counted twice - join them first with join_trt_periods().
#' @param indexdate Name of the index date in basedata.
#' @param days      Window length in days: negative = before, positive = after.
#' @param pervar    Prefix of the period variables in perdata.
#' @param outvar    Name of the new variable with days covered.
#' @param censor    For days > 0: optional date variable in basedata ending the
#'                  window (SAS: pop_out), e.g. end of follow-up.
#' @param pdc       TRUE: also <outvar>_pdc = days covered / window length.
#' @param merge     TRUE: return basedata with the new variables (SAS: join=TRUE);
#'                  FALSE: only keys and new variables.
#' @return data frame, see 'merge'. Persons without periods in the window get 0.
days_cov <- function(basedata, perdata, indexdate, days, pervar, outvar,
                     censor = NULL, pdc = TRUE, merge = TRUE) {
  if (days == 0) stop("days_cov: days must be different from 0.")
  cols <- .period_cols(perdata, pervar)
  keys <- dplyr::distinct(as.data.frame(basedata)[, c("pnr", indexdate, censor), drop = FALSE])
  keys$idx_ <- as.Date(keys[[indexdate]])
  if (days < 0) {
    keys$win_s_ <- keys$idx_ + days; keys$win_e_ <- keys$idx_
  } else {
    keys$win_s_ <- keys$idx_
    keys$win_e_ <- keys$idx_ + days
    if (!is.null(censor)) keys$win_e_ <- pmin(keys$win_e_, as.Date(keys[[censor]]), na.rm = TRUE)
  }
  p <- tibble::tibble(pnr = perdata$pnr, per_s_ = as.Date(perdata[[cols[1]]]), per_e_ = as.Date(perdata[[cols[2]]]))
  cov <- keys %>%
    dplyr::inner_join(p, by = "pnr", relationship = "many-to-many") %>%
    dplyr::filter(per_s_ <= win_e_, per_e_ >= win_s_) %>%                    # SAS: overlap with window
    dplyr::mutate(d_ = as.numeric(pmin(per_e_, win_e_) - pmax(per_s_, win_s_))) %>%
    dplyr::group_by(pnr, .data[[indexdate]]) %>%
    dplyr::summarise(days_ = sum(d_), .groups = "drop")
  out <- dplyr::left_join(keys, cov, by = c("pnr", indexdate))
  out[[outvar]] <- dplyr::coalesce(out$days_, 0)
  attr(out[[outvar]], "label") <- sprintf("Days covered by %s, %s %d days", pervar,
                                          if (days < 0) "before" else "after", abs(days))
  new <- outvar
  if (pdc) {
    len <- as.numeric(out$win_e_ - out$win_s_)
    out[[paste0(outvar, "_pdc")]] <- ifelse(len > 0, out[[outvar]] / len, NA_real_)
    attr(out[[paste0(outvar, "_pdc")]], "label") <- paste("Proportion of days covered,", outvar)
    new <- c(new, paste0(outvar, "_pdc"))
  }
  out <- out[, c("pnr", indexdate, new)]
  if (!merge) return(tibble::as_tibble(out))
  basedata %>%
    dplyr::select(-dplyr::any_of(new)) %>%
    dplyr::left_join(out, by = c("pnr", indexdate))
}
