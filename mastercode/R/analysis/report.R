# ============================================================================
# DST Workflow - report()
# Formatted table of a result for the analysis report (Stata: reportRates, reportHR, ...)
# Help: mastercode/R/help/report.md
# ============================================================================

#' Formatted table of a result (Stata: reportRates, reportHR, reportCuminc, table1)
#'
#' Works for results from gen_rates(), gen_hr(), gen_risk(), gen_cuminc(), table1() and
#' flow_table(). Counts below 'few' are masked as "<few" together with the
#' numbers that would reveal them.
#'
#' @param x      Result; may be filtered/stacked with dplyr first.
#' @param few    Masking limit (default from analysis_setup()); 0 = no masking.
#' @param digits Decimals.
#' @param ...    Passed to knitr::kable(), e.g. caption.
#' @return A knitr table (prints in the console and in R Markdown).
report <- function(x, few = setting("few"), digits = 2, ...) UseMethod("report")

.kable <- function(d, ...) {
  if (knitr::is_html_output())
    knitr::kable(d, format = "html", row.names = FALSE,
                 table.attr = "class='table table-condensed table-striped' style='width:auto'", ...)
  else knitr::kable(d, format = "pipe", row.names = FALSE, ...)
}

report.dstw_rates <- function(x, few = setting("few"), digits = 2, ...) {
  m <- .mask_result(x, few)
  d <- tibble::tibble(Analysis = m$analysis, Endpoint = m$endpoint, FUP = m$fup, Strata = m$strata,
                      Events = m$events, `Person-years` = ifelse(is.na(m$pyears), "-", .fmt(m$pyears, 1)),
                      `Rate (95% CI)` = .fmt_ci(x$rate, x$lower, x$upper, digits))
  .kable(d, ...)
}

report.dstw_hr <- function(x, few = setting("few"), digits = 2, ...) {
  m <- .mask_result(x, few)
  ref <- !is.na(x$hr) & x$hr == 1 & is.na(x$lower)
  d <- tibble::tibble(Analysis = m$analysis, Endpoint = m$endpoint, FUP = m$fup, Level = m$level,
                      N = m$n, Events = m$events,
                      `HR (95% CI)` = ifelse(ref, "1 (ref)", .fmt_ci(x$hr, x$lower, x$upper, digits)),
                      p = ifelse(is.na(x$p), "", formatC(x$p, format = "g", digits = 2)))
  if ("p_ph" %in% names(x)) d$`p (PH)` <- ifelse(is.na(x$p_ph), "", formatC(x$p_ph, format = "g", digits = 2))
  .kable(d, ...)
}

report.dstw_risk <- function(x, few = setting("few"), digits = 1, ...) {
  m <- .mask_result(x, few)
  ref <- is.na(x$lower)
  meas <- unique(x$measure)
  d <- tibble::tibble(Analysis = m$analysis, Endpoint = m$endpoint, FUP = m$fup, Level = m$level,
                      N = m$n, Events = m$events,
                      `Risk, % (95% CI)` = .fmt_ci(100 * x$risk, 100 * x$risk_lower, 100 * x$risk_upper, digits))
  contr <- ifelse(x$measure == "RD",
                  ifelse(ref, "0 (ref)", .fmt_ci(100 * x$estimate, 100 * x$lower, 100 * x$upper, digits)),
                  ifelse(ref, "1 (ref)", .fmt_ci(x$estimate, x$lower, x$upper, 2)))
  d[[if (identical(meas, "RD")) "RD, %-points (95% CI)" else if (identical(meas, "RR")) "RR (95% CI)" else "RD/RR (95% CI)"]] <- contr
  d$p <- ifelse(is.na(x$p), "", formatC(x$p, format = "g", digits = 2))
  .kable(d, ...)
}

report.dstw_cuminc <- function(x, few = setting("few"), digits = 1, ...) {
  m <- .mask_result(x, few)
  d <- tibble::tibble(Endpoint = m$endpoint, Method = m$method, Strata = m$strata, Time = m$time,
                      `At risk` = m$n_risk, Events = m$events,
                      `Risk, % (95% CI)` = .fmt_ci(100 * x$risk, 100 * x$lower, 100 * x$upper, digits))
  .kable(d, ...)
}

report.dstw_table1 <- function(x, few = setting("few"), digits = 1, ...) {
  m <- .mask_result(x, few)
  groups <- attr(x, "groups")
  d <- tibble::tibble(Variable = ifelse(x$level == "", x$variable, paste0("  ", x$level)))
  # categorical variables: a header line per variable
  for (g in groups) {
    n <- m[[paste0("n_", g)]]
    pct <- m[[paste0("pct_", g)]]
    val <- ifelse(x$type %in% c("bin", "cat"),
                  ifelse(is.na(pct), n,
                         if (isTRUE(attr(x, "weighted"))) paste0(.fmt(pct, digits), "%")   # weighted: % only
                         else paste0(n, " (", .fmt(pct, digits), "%)")),
                  ifelse(x$type == "median",
                         paste0(.fmt(m[[paste0("median_", g)]], digits), " (", .fmt(m[[paste0("q1_", g)]], digits),
                                "-", .fmt(m[[paste0("q3_", g)]], digits), ")"),
                         paste0(.fmt(m[[paste0("mean_", g)]], digits), " (", .fmt(m[[paste0("sd_", g)]], digits), ")")))
    d[[g]] <- val
  }
  lab <- ifelse(x$type == "median", " median (IQR)", ifelse(x$type == "mean", " mean (SD)", ""))
  d$Variable <- ifelse(x$level == "", paste0(x$variable, lab), d$Variable)
  if ("smd" %in% names(x)) d$SMD <- .fmt(x$smd, 2)
  if (isTRUE(attr(x, "weighted"))) names(d)[1] <- "Variable (weighted)"
  # header row for categorical variables
  hdr <- which(x$type == "cat" & !duplicated(x$variable))
  if (length(hdr)) {
    rows <- lapply(seq_len(nrow(d)), function(i) d[i, ])
    for (i in rev(hdr)) {
      h <- d[i, ]; h[1, ] <- ""; h$Variable <- x$variable[i]
      rows <- append(rows, list(h), after = i - 1)
    }
    d <- dplyr::bind_rows(rows)
  }
  N <- vapply(groups, function(g) {
    v <- m[[paste0("n_", g)]][x$type != "bin" & x$type != "cat"][1]; if (is.null(v) || is.na(v)) "" else as.character(v)
  }, "")
  .kable(d, ...)
}

report.dstw_flow <- function(x, few = setting("few"), digits = 0, ...) {
  m <- .mask_result(x, few)
  m$excluded[is.na(m$excluded)] <- ""
  wide <- tidyr::pivot_wider(m[, c("step", "text", "group", "excluded", "n")], names_from = group,
                             values_from = c(excluded, n), names_glue = "{group}: {.value}")
  wide$step <- NULL
  .kable(wide, ...)
}

report.default <- function(x, few = setting("few"), digits = 2, ...) .kable(as.data.frame(x), digits = digits, ...)
