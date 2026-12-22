# ============================================================================
# DST Workflow - table1()
# Baseline characteristics by group (Stata: table1)
# Help: mastercode/R/help/table1.md
# ============================================================================

#' Table of baseline characteristics (Stata: table1)
#'
#' Variable types follow from the data unless given with a suffix:
#'   0/1 or logical -> binary: n (%)          ":bin"
#'   factor/text    -> categorical: n (%)     ":cat"
#'   numeric        -> mean (sd)              ":mean"
#'                     median (q1-q3)         ":median"
#' e.g. vars = c("sex", "age:mean", "age:median", "agegrp", "hf").
#'
#' @param data    Study data.
#' @param vars    Variables with optional type suffix.
#' @param by      Grouping variable (default the exposure from analysis_setup()); NULL = none.
#' @param weights Weight variable (e.g. after IPW); NULL = unweighted.
#' @param labels  Optional named vector of labels for variables.
#' @param overall TRUE: also a column for all.
#' @param smd     TRUE: standardized mean difference when by has two groups.
#' @return Result table with raw numbers per group (n, pct, mean, sd, median,
#'         q1, q3) and the standardized difference; format with report().
table1 <- function(data, vars, by = setting("exposure"), weights = setting("weights"),
                   labels = NULL, overall = TRUE, smd = TRUE) {
  spec <- strsplit(vars, ":", fixed = TRUE)
  var  <- vapply(spec, `[`, "", 1)
  type <- vapply(spec, function(s) if (length(s) > 1) s[2] else NA_character_, "")
  miss <- setdiff(var, names(data))
  if (length(miss)) stop("table1: variables not in data: ", paste(miss, collapse = ", "))
  w <- .weights(data, weights)
  g <- if (is.null(by)) rep("All", nrow(data)) else as.character(data[[by]])
  lev <- if (is.null(by)) "All" else {
    x <- data[[by]]; if (is.factor(x)) levels(x) else sort(unique(stats::na.omit(as.character(x))))
  }
  groups <- c(if (overall && !is.null(by)) "All", lev)
  idx <- lapply(groups, function(gr) if (gr == "All" && (overall || is.null(by))) rep(TRUE, nrow(data)) else g %in% gr)
  names(idx) <- groups

  rows <- list()
  for (i in seq_along(var)) {
    v <- var[i]; x <- data[[v]]
    tp <- type[i]
    if (is.na(tp)) tp <- if (is.logical(x) || (is.numeric(x) && all(stats::na.omit(x) %in% 0:1))) "bin"
                         else if (is.factor(x) || is.character(x)) "cat" else "mean"
    lab <- if (!is.null(labels) && v %in% names(labels)) labels[[v]] else v
    if (tp %in% c("bin", "cat")) {
      lv <- if (tp == "bin") "1" else if (is.factor(x)) levels(x) else sort(unique(stats::na.omit(as.character(x))))
      xs <- if (tp == "bin") as.character(as.integer(as.logical(x))) else as.character(x)
      for (l in lv) {
        r <- tibble::tibble(variable = lab, level = if (tp == "bin") "" else l, type = tp)
        for (gr in groups) {
          k <- idx[[gr]] & !is.na(xs)
          r[[paste0("n_", gr)]]   <- sum(xs[k] == l)
          r[[paste0("pct_", gr)]] <- 100 * sum(w[k] * (xs[k] == l)) / sum(w[k])
        }
        rows[[length(rows) + 1]] <- r
      }
    } else {
      r <- tibble::tibble(variable = lab, level = "", type = tp)
      for (gr in groups) {
        k <- idx[[gr]] & !is.na(x); xx <- as.numeric(x[k]); ww <- w[k]
        m <- sum(ww * xx) / sum(ww)
        r[[paste0("n_", gr)]]      <- length(xx)
        r[[paste0("mean_", gr)]]   <- m
        r[[paste0("sd_", gr)]]     <- sqrt(sum(ww * (xx - m)^2) / sum(ww))
        q <- .wquantile(xx, ww, c(0.5, 0.25, 0.75))
        r[[paste0("median_", gr)]] <- q[1]; r[[paste0("q1_", gr)]] <- q[2]; r[[paste0("q3_", gr)]] <- q[3]
      }
      rows[[length(rows) + 1]] <- r
    }
  }
  out <- dplyr::bind_rows(rows)

  # standardized difference between the two groups (second vs first level)
  if (smd && length(lev) == 2) {
    a <- lev[1]; b <- lev[2]
    out$smd <- ifelse(out$type %in% c("bin", "cat"), {
      p1 <- out[[paste0("pct_", a)]] / 100; p2 <- out[[paste0("pct_", b)]] / 100
      (p2 - p1) / sqrt((p1 * (1 - p1) + p2 * (1 - p2)) / 2)
    }, {
      (out[[paste0("mean_", b)]] - out[[paste0("mean_", a)]]) /
        sqrt((out[[paste0("sd_", a)]]^2 + out[[paste0("sd_", b)]]^2) / 2)
    })
  }
  out <- .as_result(out, "table1")
  attr(out, "groups") <- groups
  attr(out, "by") <- by
  attr(out, "weighted") <- !is.null(weights)
  out
}
