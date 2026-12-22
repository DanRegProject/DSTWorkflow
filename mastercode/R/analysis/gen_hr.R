# ============================================================================
# DST Workflow - gen_hr()
# Cox regression for several endpoints and follow-up times (Stata: genHR)
# Help: mastercode/R/help/gen_hr.md
# ============================================================================

#' Hazard ratios from Cox regression (Stata: genHR)
#'
#' One Cox model per endpoint and follow-up time with the exposure (and
#' optional adjustment), using survival::coxph. With weights a robust
#' (sandwich) variance is used.
#'
#' @param data      Study data with <endpoint>EndDate and <endpoint>Status.
#' @param endpoints Endpoint names.
#' @param fup       Follow-up times.
#' @param exposure  Exposure variable; a factor/text variable gives one HR per level
#'                  versus 'ref', a numeric variable one HR per unit.
#' @param adjust    Adjustment terms, e.g. c("age", "sex", "strata(region)"); NULL = crude.
#' @param label     Analysis label, e.g. "Crude", "Adjusted".
#' @param ref       Reference level of the exposure.
#' @param weights   Weight variable; NULL = unweighted.
#' @param ph_test   TRUE: p-value of the test of proportional hazards for the exposure.
#' @param index,scale Index date and days per time unit.
#' @return Result table: analysis, endpoint, fup, exposure, level, n, events,
#'         hr, lower, upper, p (and p_ph). The models are in attribute "models".
gen_hr <- function(data, endpoints, fup = setting("fup"), exposure = setting("exposure"),
                   adjust = NULL, label = if (is.null(adjust)) "Crude" else "Adjusted",
                   ref = setting("ref"), weights = setting("weights"), ph_test = FALSE,
                   index = setting("index"), scale = setting("scale")) {
  res <- list(); models <- list()
  for (e in endpoints) for (t in fup) {
    d <- .surv_data(data, e, t, index, scale)
    x <- d[[exposure]]
    cat_exp <- !is.numeric(x)
    if (cat_exp) {
      x <- factor(x)
      if (!is.null(ref)) x <- stats::relevel(x, ref = as.character(ref))
      d[[exposure]] <- x
    }
    f <- stats::as.formula(paste("survival::Surv(.time, .status) ~", paste(c(exposure, adjust), collapse = " + ")))
    w <- if (is.null(weights)) NULL else d[[weights]]
    fit <- tryCatch(survival::coxph(f, data = d, weights = w, robust = !is.null(weights)),
                    error = function(err) { warning("gen_hr: ", e, " fup ", t, ": ", conditionMessage(err)); NULL })
    models[[paste(e, t, sep = "_")]] <- fit

    lv <- if (cat_exp) levels(x) else exposure
    base <- tibble::tibble(analysis = label, endpoint = e, fup = t, exposure = exposure, level = lv)
    if (cat_exp) {
      base$n      <- as.integer(table(x)[lv])
      base$events <- as.integer(tapply(d$.status, x, sum)[lv])
    } else {
      base$n <- nrow(d); base$events <- sum(d$.status)
    }
    base$hr <- NA_real_; base$lower <- NA_real_; base$upper <- NA_real_; base$p <- NA_real_
    if (!is.null(fit)) {
      cf <- summary(fit)$coefficients
      ci <- summary(fit)$conf.int
      terms <- if (cat_exp) paste0(exposure, lv) else exposure
      for (k in seq_along(lv)) {
        if (terms[k] %in% rownames(cf)) {
          base$hr[k] <- ci[terms[k], "exp(coef)"]
          base$lower[k] <- ci[terms[k], "lower .95"]; base$upper[k] <- ci[terms[k], "upper .95"]
          base$p[k] <- cf[terms[k], ncol(cf)]
        } else if (cat_exp && k == 1) base$hr[k] <- 1     # reference
      }
      if (ph_test) {
        z <- tryCatch(survival::cox.zph(fit)$table, error = function(err) NULL)
        base$p_ph <- if (!is.null(z) && exposure %in% rownames(z)) z[exposure, "p"] else NA_real_
      }
    }
    res[[length(res) + 1]] <- base
  }
  out <- .as_result(dplyr::bind_rows(res), "hr")
  attr(out, "models") <- models
  out
}
