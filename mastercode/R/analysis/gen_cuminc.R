# ============================================================================
# DST Workflow - gen_cuminc()
# Cumulative incidence (risk) curves and risks at follow-up times (Stata: genCuminc)
# Help: mastercode/R/help/gen_cuminc.md
# ============================================================================

#' Cumulative incidence (Stata: genCuminc)
#'
#' Without competing events: 1 - Kaplan-Meier (Stata: type(km)). With
#' competing events: Aalen-Johansen estimator (Stata: type(stcompet/stcuminc)),
#' using survival::survfit.
#'
#' @param data      Study data with <endpoint>EndDate and <endpoint>Status.
#' @param endpoints Endpoint names.
#' @param compete   Competing endpoints, e.g. "death"; NULL = none (Kaplan-Meier).
#' @param by        Strata variable(s); NULL = all.
#' @param times     Times at which risks are tabulated (default the fup times).
#' @param maxt      Follow-up is truncated at maxt (default the largest time).
#' @param weights   Weight variable; NULL = unweighted.
#' @param risk_times Times for the at-risk table under plots (default pretty breaks up to maxt).
#' @param index,scale Index date and days per time unit.
#' @return Result table of risks at 'times': endpoint, method, strata, time,
#'         risk, lower, upper, n_risk, events. The curves are in attribute
#'         "curves" and the (unweighted) numbers at risk at 'risk_times' in
#'         attribute "atrisk" (for plot_cuminc()).
gen_cuminc <- function(data, endpoints, compete = NULL, by = NULL, times = setting("fup"),
                       maxt = max(times), weights = setting("weights"),
                       risk_times = NULL,
                       index = setting("index"), scale = setting("scale")) {
  if (is.null(risk_times)) risk_times <- pretty(c(0, maxt))
  risk_times <- risk_times[risk_times <= maxt]
  tabs <- list(); curves <- list(); atrisk <- list(); clip <- list()
  for (e in endpoints) {
    cmp <- setdiff(compete, e)
    d <- data[!is.na(data[[paste0(e, "EndDate")]]) & !is.na(data[[index]]), , drop = FALSE]
    if (length(cmp)) {
      cs <- .competing_status(d, e, cmp, index, scale, maxt)
      d$.time <- cs$time; d$.state <- factor(cs$status, levels = 0:2, labels = c("censor", "event", "compete"))
      method <- "Aalen-Johansen"
    } else {
      d <- .surv_data(d, e, maxt, index, scale); d$.state <- d$.status
      method <- "Kaplan-Meier"
    }
    d <- d[d$.time > 0, , drop = FALSE]
    d$.strata <- .strata_label(d, by)
    # groups in the order of the factor levels of the by-variable (else alphabetical)
    slev <- if (length(by) == 1 && is.factor(d[[by]])) levels(d[[by]]) else sort(unique(d$.strata))
    d$.strata <- factor(d$.strata, levels = intersect(slev, unique(d$.strata)))
    w <- .weights(d, weights)
    fit <- survival::survfit(survival::Surv(.time, .state) ~ .strata, data = d, weights = w)
    est <- function(s, kind) {
      if (method == "Kaplan-Meier") {
        switch(kind, est = 1 - s$surv, lo = 1 - s$upper, hi = 1 - s$lower)
      } else {
        j <- which(s$states == "event")[1]
        switch(kind, est = s$pstate[, j], lo = s$lower[, j], hi = s$upper[, j])
      }
    }
    st <- function(s) if (is.null(s$strata)) rep("All", length(s$time)) else sub("^\\.strata=", "", as.character(s$strata))
    s_all <- summary(fit, censored = TRUE)
    curves[[e]] <- tibble::tibble(endpoint = e, method = method, strata = st(s_all), time = s_all$time,
                                  risk = est(s_all, "est"), lower = est(s_all, "lo"), upper = est(s_all, "hi"),
                                  n_risk = if (is.matrix(s_all$n.risk)) s_all$n.risk[, 1] else s_all$n.risk)
    ev_s <- split(d$.time[as.character(d$.state) %in% c("1", "event")],
                  d$.strata[as.character(d$.state) %in% c("1", "event")])
    curves[[e]]$cum_events <- 0L                   # unweighted events up to each time
    for (s in names(ev_s)) {
      r <- curves[[e]]$strata == s
      curves[[e]]$cum_events[r] <- findInterval(curves[[e]]$time[r], sort(ev_s[[s]]))
    }
    s_t <- summary(fit, times = times[times <= maxt], extend = TRUE)
    tb <- tibble::tibble(endpoint = e, method = method, strata = st(s_t), time = s_t$time,
                         risk = est(s_t, "est"), lower = est(s_t, "lo"), upper = est(s_t, "hi"),
                         n_risk = if (is.matrix(s_t$n.risk)) s_t$n.risk[, 1] else s_t$n.risk)
    is_ev <- as.character(d$.state) %in% c("1", "event")
    tb$events <- mapply(function(s, t) sum(is_ev & d$.strata == s & d$.time <= t), tb$strata, tb$time)
    tabs[[e]] <- tb
    # unweighted numbers at risk and cumulative events (risk table under plots)
    ar <- expand.grid(strata = levels(d$.strata), time = risk_times, stringsAsFactors = FALSE)
    ar$n_risk <- mapply(function(s, t) sum(as.character(d$.strata) == s & d$.time >= t), ar$strata, ar$time)
    ar$events <- mapply(function(s, t) sum(is_ev & as.character(d$.strata) == s & d$.time <= t), ar$strata, ar$time)
    atrisk[[e]] <- tibble::tibble(endpoint = e, ar)
    # time from which fewer than k persons are at risk (k = 1..50) and the number
    # of events up to then (aggregated; used by plot_cuminc() for the 'few' rules)
    clip[[e]] <- dplyr::bind_rows(lapply(levels(d$.strata), function(s) {
      in_s <- d$.strata == s
      tt <- sort(d$.time[in_s], decreasing = TRUE)
      ev <- d$.time[in_s & is_ev]
      k <- seq_len(min(50, length(tt)))
      tibble::tibble(endpoint = e, strata = s, k = k, time = tt[k],
                     events = vapply(k, function(j) sum(ev <= tt[j]), 0L))
    }))
  }
  out <- .as_result(dplyr::bind_rows(tabs), "cuminc")
  attr(out, "curves") <- dplyr::bind_rows(curves)
  attr(out, "atrisk") <- dplyr::bind_rows(atrisk)
  attr(out, "clip")   <- dplyr::bind_rows(clip)
  out
}
