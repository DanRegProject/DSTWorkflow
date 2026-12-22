# ============================================================================
# DST Workflow - analysis/utilities_analysis.R
# Internal helper functions for the analysis functions (one file per user
# function in this folder). Loaded by analysis.R.
# ============================================================================

library(dplyr)
library(survival)
library(ggplot2)

# Study settings (SAS/Stata: globals) - set with analysis_setup()
.dstw_settings <- new.env()

#' Value of an analysis setting (see analysis_setup()); NULL if not set
setting <- function(name) {
  if (exists(name, envir = .dstw_settings, inherits = FALSE)) get(name, envir = .dstw_settings) else NULL
}

# Survival data for one endpoint truncated at fup (Stata: stset ... exit(origin + fup*scale)).
# Returns data with .time (in fup units, e.g. years) and .status (0/1); records
# with missing end date or no time at risk are dropped (as stset).
.surv_data <- function(data, endpoint, fup, index, scale) {
  ed <- paste0(endpoint, "EndDate"); st <- paste0(endpoint, "Status")
  if (!all(c(ed, st) %in% names(data)))
    stop("Endpoint '", endpoint, "' needs the variables ", ed, " and ", st, " (see gen_endpoints()).")
  d <- data[!is.na(data[[ed]]) & !is.na(data[[index]]), , drop = FALSE]
  t_end <- as.numeric(as.Date(d[[ed]]) - as.Date(d[[index]]))
  t_max <- if (is.finite(fup)) fup * scale else Inf
  d$.time   <- pmin(t_end, t_max) / scale
  d$.status <- as.integer(d[[st]] %in% 1 & t_end <= t_max)
  d[d$.time > 0, , drop = FALSE]
}

# Weights as a vector (NULL = 1)
.weights <- function(data, weights) {
  if (is.null(weights)) rep(1, nrow(data)) else as.numeric(data[[weights]])
}

# Label of strata: values of the by-variables pasted together ("All" without by)
.strata_label <- function(data, by) {
  if (is.null(by) || length(by) == 0) return(rep("All", nrow(data)))
  do.call(paste, c(lapply(by, function(v) {
    x <- data[[v]]
    if (is.factor(x)) as.character(x) else as.character(x)
  }), sep = " "))
}

# Exact Poisson confidence interval for a rate (Stata: strate)
.poisson_ci <- function(d, y, level = 0.95) {
  a <- (1 - level) / 2
  lo <- ifelse(d == 0, 0, stats::qchisq(a, 2 * d) / 2) / y
  hi <- stats::qchisq(1 - a, 2 * (d + 1)) / 2 / y
  list(lower = lo, upper = hi)
}

# Weighted quantile
.wquantile <- function(x, w, probs) {
  ok <- !is.na(x) & !is.na(w); x <- x[ok]; w <- w[ok]
  if (!length(x)) return(rep(NA_real_, length(probs)))
  o <- order(x); x <- x[o]; cw <- cumsum(w[o]) / sum(w)
  vapply(probs, function(p) x[which(cw >= p)[1]], numeric(1))
}

# Mask small counts for export/report: counts 0 < n < few. Returns the data
# frame with masked count columns as text ("<few") and dependent columns as NA.
.mask <- function(df, few = setting("few"), counts = NULL, dependent = list()) {
  if (is.null(few) || few <= 0 || nrow(df) == 0) return(df)
  if (is.null(counts))
    counts <- grep("^(n|events|n_risk|count)($|_)", names(df), value = TRUE)
  for (cn in counts) {
    x <- df[[cn]]
    small <- !is.na(x) & x > 0 & x < few
    for (dep in dependent[[cn]]) if (dep %in% names(df)) df[[dep]][small] <- NA
    df[[cn]] <- ifelse(small, paste0("<", few), format(x, trim = TRUE, scientific = FALSE))
    df[[cn]][is.na(x)] <- NA
  }
  df
}

# Number formatting for report tables
.fmt <- function(x, digits = 2) ifelse(is.na(x), "", formatC(x, format = "f", digits = digits))
.fmt_ci <- function(est, lo, hi, digits = 2)
  ifelse(is.na(est), "", paste0(.fmt(est, digits), " (", .fmt(lo, digits),
                                ifelse(!is.na(lo) & lo < 0, " to ", "-"), .fmt(hi, digits), ")"))

# Result class: tibble with a dstw class, used by report()/store/export
.as_result <- function(x, type) {
  x <- tibble::as_tibble(x)
  class(x) <- unique(c(paste0("dstw_", type), "dstw_result", class(x)))
  x
}

# Variables for one endpoint as status factor for competing risks (Aalen-Johansen):
# 0 = censored, 1 = endpoint, 2 = competing event before or at the end date
.competing_status <- function(d, endpoint, compete, index, scale, fup) {
  t_max <- if (is.finite(fup)) fup * scale else Inf
  t_e <- as.numeric(as.Date(d[[paste0(endpoint, "EndDate")]]) - as.Date(d[[index]]))
  s_e <- d[[paste0(endpoint, "Status")]] %in% 1
  t_c <- rep(Inf, nrow(d))
  for (cmp in compete) {
    tc <- as.numeric(as.Date(d[[paste0(cmp, "EndDate")]]) - as.Date(d[[index]]))
    hit <- d[[paste0(cmp, "Status")]] %in% 1 & !is.na(tc)
    t_c[hit] <- pmin(t_c[hit], tc[hit])
  }
  event <- s_e & t_e <= t_c                       # endpoint first (ties: endpoint)
  comp  <- !event & is.finite(t_c) & t_c <= t_e
  t <- ifelse(event, t_e, ifelse(comp, t_c, t_e))
  status <- ifelse(event, 1L, ifelse(comp, 2L, 0L))
  status[t > t_max] <- 0L
  list(time = pmin(t, t_max) / scale, status = status)
}

# Save a ggplot as .png and .pdf in the output folder (Stata: graph export)
.save_plot <- function(p, file, width, height) {
  if (is.null(file)) return(invisible(NULL))
  dir <- setting("outdir"); if (is.null(dir)) dir <- getwd()
  for (ext in c("png", "pdf"))
    ggplot2::ggsave(file.path(dir, paste0(file, ".", ext)), p, width = width, height = height, units = "cm", dpi = 300)
  invisible(file.path(dir, paste0(file, ".png")))
}

# Masking rules per result type: counts below 'few' and the numbers that
# would reveal them (Stata: fewdata in reportRates/table1)
.mask_result <- function(x, few) {
  if (inherits(x, "dstw_rates"))  return(.mask(x, few, c("n", "events"), list(events = "pyears")))
  if (inherits(x, "dstw_hr"))     return(.mask(x, few, c("n", "events")))
  if (inherits(x, "dstw_risk"))   return(.mask(x, few, c("n", "events")))
  if (inherits(x, "dstw_cuminc")) return(.mask(x, few, c("n_risk", "events")))
  if (inherits(x, "dstw_flow"))   return(.mask(x, few, c("excluded", "n")))
  if (inherits(x, "dstw_table1")) {
    ncols <- grep("^n_", names(x), value = TRUE)
    dep <- lapply(ncols, function(cn) {
      g <- sub("^n_", "", cn); paste0(c("pct_", "mean_", "sd_", "median_", "q1_", "q3_"), g)
    })
    names(dep) <- ncols
    return(.mask(x, few, ncols, dep))
  }
  x
}
