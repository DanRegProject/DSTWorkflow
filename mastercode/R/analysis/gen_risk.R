# ============================================================================
# DST Workflow - gen_risk()
# Absolute risks and risk differences/ratios via pseudo-values (Stata: genPV + genGLM)
# Help: mastercode/R/help/gen_risk.md
# ============================================================================

#' Absolute risks, risk differences and risk ratios at fixed times (Stata: genPV, genGLM)
#'
#' For each endpoint and follow-up time, pseudo-values of the cumulative
#' incidence are computed (prodlim::jackknife; 1 - Kaplan-Meier without
#' competing events, Aalen-Johansen with competing events) and regressed on
#' the exposure (and optional adjustment) with a generalized linear model
#' and robust (sandwich) variance (Andersen & Pohar Perme 2010).
#' The result has, per exposure level, the standardized absolute risk (the
#' average predicted risk had everybody had that level, i.e. g-computation)
#' and the risk difference (link "identity") or risk ratio (link "log")
#' versus the reference.
#'
#' @param data      Study data with <endpoint>EndDate and <endpoint>Status.
#' @param endpoints Endpoint names.
#' @param compete   Competing endpoints, e.g. "death"; NULL = none (Kaplan-Meier).
#' @param fup       Follow-up times at which risks are estimated.
#' @param exposure  Exposure variable (factor/text).
#' @param adjust    Adjustment covariates; NULL = crude.
#' @param label     Analysis label, e.g. "Crude", "Adjusted".
#' @param ref       Reference level of the exposure.
#' @param link      "identity": risk differences; "log": risk ratios.
#' @param weights   Weight variable (e.g. "ipw"); used in the regression; NULL = unweighted.
#' @param index,scale Index date and days per time unit.
#' @return Result table: analysis, endpoint, fup, exposure, level, n, events,
#'         risk, risk_lower, risk_upper (standardized absolute risk), measure
#'         ("RD"/"RR"), estimate, lower, upper, p. The models are in attribute "models".
gen_risk <- function(data, endpoints, compete = NULL, fup = setting("fup"),
                     exposure = setting("exposure"), adjust = NULL,
                     label = if (is.null(adjust)) "Crude" else "Adjusted",
                     ref = setting("ref"), link = c("identity", "log"),
                     weights = setting("weights"),
                     index = setting("index"), scale = setting("scale")) {
  link <- match.arg(link)
  if (!requireNamespace("prodlim", quietly = TRUE) || !requireNamespace("sandwich", quietly = TRUE))
    stop("gen_risk needs the packages prodlim and sandwich.")
  res <- list(); models <- list()
  for (ep in endpoints) for (f in fup) {
    d <- .surv_data(data, ep, f, index, scale)
    vars <- c(exposure, adjust)
    d <- d[stats::complete.cases(d[, vars, drop = FALSE]), , drop = FALSE]
    if (!is.null(compete)) {
      cs <- .competing_status(d, ep, compete, index, scale, f)
      d$.time <- cs$time; d$.status <- cs$status
    }
    tt <- d$.time; ss <- d$.status
    fit_pl <- prodlim::prodlim(prodlim::Hist(tt, ss) ~ 1)
    d$.pv <- if (is.null(compete)) 1 - as.numeric(prodlim::jackknife(fit_pl, times = f))   # 1 - KM
             else as.numeric(prodlim::jackknife(fit_pl, times = f, cause = 1))             # Aalen-Johansen
    x <- factor(d[[exposure]])
    if (!is.null(ref)) x <- stats::relevel(x, ref = ref)
    d$.x <- x
    w <- .weights(d, weights)
    fml <- stats::as.formula(paste(".pv ~ .x", if (length(adjust)) paste("+", paste(adjust, collapse = " + "))))
    fam <- stats::gaussian(link = link)
    start <- if (link == "log") c(log(max(mean(d$.pv), 1e-4)), rep(0, ncol(stats::model.matrix(fml, d)) - 1)) else NULL
    fit <- suppressWarnings(stats::glm(fml, data = d, family = fam, weights = w, start = start,
                                       control = stats::glm.control(maxit = 100)))
    V <- sandwich::vcovHC(fit, type = "HC0")
    b <- stats::coef(fit)
    models[[paste(label, ep, f, sep = "|")]] <- fit

    # standardized risks (g-computation) with delta-method CI
    lev <- levels(x); z <- stats::qnorm(0.975)
    std <- lapply(lev, function(l) {
      dl <- d; dl$.x <- factor(l, levels = lev)
      X <- stats::model.matrix(stats::delete.response(stats::terms(fit)), dl)
      eta <- drop(X %*% b)
      wl <- w / sum(w)
      r <- sum(wl * fam$linkinv(eta))
      g <- colSums(wl * fam$mu.eta(eta) * X)
      list(risk = r, se = sqrt(drop(t(g) %*% V %*% g)), grad = g)
    })
    for (i in seq_along(lev)) {
      is_ref <- i == 1
      cf <- paste0(".x", lev[i])
      est <- if (is_ref) NA_real_ else b[cf]
      se  <- if (is_ref) NA_real_ else sqrt(V[cf, cf])
      tr  <- if (link == "log") exp else identity
      res[[length(res) + 1]] <- tibble::tibble(
        analysis = label, endpoint = ep, fup = f, exposure = exposure, level = lev[i],
        n = sum(x == lev[i]), events = sum(ss[x == lev[i]] == 1),
        risk = std[[i]]$risk,
        risk_lower = std[[i]]$risk - z * std[[i]]$se, risk_upper = std[[i]]$risk + z * std[[i]]$se,
        measure = if (link == "log") "RR" else "RD",
        estimate = if (is_ref) tr(0) else tr(est),
        lower = if (is_ref) NA_real_ else tr(est - z * se),
        upper = if (is_ref) NA_real_ else tr(est + z * se),
        p = if (is_ref) NA_real_ else 2 * stats::pnorm(-abs(est / se)))
    }
  }
  out <- .as_result(dplyr::bind_rows(res), "risk")
  attr(out, "models") <- models
  out
}
