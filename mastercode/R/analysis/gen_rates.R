# ============================================================================
# DST Workflow - gen_rates()
# Incidence rates for several endpoints and follow-up times (Stata: genRates)
# Help: mastercode/R/help/gen_rates.md
# ============================================================================

#' Incidence rates (Stata: genRates)
#'
#' For each endpoint and follow-up time: number of events, person-time and
#' rate per 'per' time units with exact Poisson 95% CI, overall or by strata.
#'
#' @param data      Study data with <endpoint>EndDate and <endpoint>Status.
#' @param endpoints Endpoint names, e.g. c("stroke", "death").
#' @param fup       Follow-up times (default from analysis_setup()).
#' @param by        Strata variable(s); NULL = all.
#' @param label     Analysis label (e.g. "All", "By exposure").
#' @param per       Rate per 'per' time units.
#' @param weights   Weight variable; NULL = unweighted.
#' @param index,scale Index date and days per time unit.
#' @return Result table: analysis, endpoint, fup, strata (+ by variables),
#'         events, pyears, rate, lower, upper.
gen_rates <- function(data, endpoints, fup = setting("fup"), by = NULL, label = "",
                      per = setting("per"), weights = setting("weights"),
                      index = setting("index"), scale = setting("scale")) {
  res <- list()
  for (e in endpoints) for (t in fup) {
    d <- .surv_data(data, e, t, index, scale)
    w <- .weights(d, weights)
    d$.strata <- .strata_label(d, by)
    r <- d %>%
      dplyr::mutate(.w = w) %>%
      dplyr::group_by(dplyr::across(dplyr::all_of(c(by, ".strata")))) %>%
      dplyr::summarise(events = sum(.status), wevents = sum(.w * .status),
                       w2events = sum(.w^2 * .status), pyears = sum(.w * .time),
                       n = dplyr::n(), .groups = "drop")
    if (is.null(weights)) {
      ci <- .poisson_ci(r$events, r$pyears)
      r$rate <- r$events / r$pyears * per; r$lower <- ci$lower * per; r$upper <- ci$upper * per
    } else {   # weighted: log-normal interval with effective number of events
      r$rate <- r$wevents / r$pyears * per
      se <- sqrt(r$w2events) / r$wevents
      r$lower <- r$rate * exp(-1.96 * se); r$upper <- r$rate * exp(1.96 * se)
    }
    res[[length(res) + 1]] <- dplyr::mutate(r, analysis = label, endpoint = e, fup = t)
  }
  out <- dplyr::bind_rows(res) %>%
    dplyr::rename(strata = .strata) %>%
    dplyr::select(analysis, endpoint, fup, strata, dplyr::any_of(by), n, events, pyears, rate, lower, upper)
  .as_result(out, "rates")
}
