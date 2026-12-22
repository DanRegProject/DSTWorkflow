# ============================================================================
# DST Workflow - gen_ipw()
# Propensity score and inverse probability of treatment weights (Stata: PropenLogistic/propenTjek)
# Help: mastercode/R/help/gen_ipw.md
# ============================================================================

#' Propensity score and IPT weights for a binary exposure
#'
#' The propensity score is estimated by logistic regression of the exposure
#' (not the reference level) on the covariates.
#'
#' @param data       Study data.
#' @param covariates Covariates of the propensity model (Stata: $PVAR), e.g.
#'                   c("age", "sex", "hf", "diabetes").
#' @param exposure   Exposure variable with two levels.
#' @param ref        Reference (untreated) level.
#' @param estimand   "ATE" (average treatment effect) or "ATT" (on the treated).
#' @param stabilize  TRUE: stabilized weights (mean about 1).
#' @param trim       Optional quantiles, e.g. c(0.01, 0.99), at which weights are truncated.
#' @param name       Name of the weight variable; the propensity score is <name>_ps.
#' @return data with the propensity score and the weights; the model in attribute "ps_model".
gen_ipw <- function(data, covariates, exposure = setting("exposure"), ref = setting("ref"),
                    estimand = c("ATE", "ATT"), stabilize = TRUE, trim = NULL, name = "ipw") {
  estimand <- match.arg(estimand)
  x <- factor(data[[exposure]])
  if (nlevels(x) != 2) stop("gen_ipw: the exposure must have two levels (use e.g. WeightIt for more).")
  if (!is.null(ref)) x <- stats::relevel(x, ref = as.character(ref))
  z <- as.integer(x != levels(x)[1])
  f <- stats::as.formula(paste(".z ~", paste(covariates, collapse = " + ")))
  d <- data; d$.z <- z
  m <- stats::glm(f, data = d, family = stats::binomial())
  ps <- stats::predict(m, newdata = d, type = "response")
  w <- if (estimand == "ATE") ifelse(z == 1, 1 / ps, 1 / (1 - ps)) else ifelse(z == 1, 1, ps / (1 - ps))
  if (stabilize) {
    pz <- mean(z)
    w <- if (estimand == "ATE") w * ifelse(z == 1, pz, 1 - pz) else w * ifelse(z == 1, 1, pz / (1 - pz))
  }
  if (!is.null(trim)) { q <- stats::quantile(w, trim, na.rm = TRUE); w <- pmin(pmax(w, q[1]), q[2]) }
  data[[paste0(name, "_ps")]] <- ps
  data[[name]] <- w
  attr(data, "ps_model") <- m
  message(sprintf("gen_ipw: %s weights, mean %.2f, range %.2f-%.2f", estimand, mean(w), min(w), max(w)))
  data
}

#' Distribution of propensity scores or weights by exposure group
#'
#' @param data     Data from gen_ipw().
#' @param var      Variable to plot, e.g. "ipw_ps" or "ipw".
#' @param exposure Exposure variable.
#' @param file     Optional file name for .png/.pdf in the output folder.
plot_ps <- function(data, var = "ipw_ps", exposure = setting("exposure"), file = NULL) {
  p <- ggplot2::ggplot(data, ggplot2::aes(.data[[var]], fill = factor(.data[[exposure]]))) +
    ggplot2::geom_density(alpha = 0.4) +
    ggplot2::labs(x = var, y = "Density", fill = exposure) +
    ggplot2::theme_bw() + ggplot2::theme(legend.position = "bottom")
  .save_plot(p, file, 14, 9)
  p
}
