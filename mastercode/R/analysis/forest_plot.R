# ============================================================================
# DST Workflow - forest_plot()
# Forest plot of hazard ratios (Stata: forestplot / makeforestplot.r)
# Help: mastercode/R/help/forest_plot.md
# ============================================================================

#' Forest plot of estimates from gen_hr() or gen_risk()
#'
#' Hazard ratios and risk ratios are shown on a log scale around 1, risk
#' differences (in %-points) on a linear scale around 0.
#'
#' @param hr      Result from gen_hr() or gen_risk() (several analyses can be stacked with dplyr::bind_rows()).
#' @param rows    Variable shown as rows, e.g. "endpoint".
#' @param cols    Variable shown as panels, e.g. "analysis" or "fup"; NULL = one panel.
#' @param colour  Optional variable for colour, e.g. "level".
#' @param xlab    Axis title (default after the type of estimate).
#' @param ticks   Axis ticks (Stata: $ticklist); default 0.5-2 for ratios.
#' @param file    Optional file name for .png/.pdf in the output folder.
#' @param width,height Size in cm when saved.
#' @return ggplot object.
forest_plot <- function(hr, rows = "endpoint", cols = "analysis", colour = NULL,
                        xlab = NULL, ticks = NULL, file = NULL, width = 16, height = 8) {
  d <- dplyr::filter(as.data.frame(hr), !is.na(lower))
  rd <- FALSE
  if (!"hr" %in% names(d)) {                      # result from gen_risk()
    if (length(unique(d$measure)) > 1) stop("forest_plot: plot RD and RR separately.")
    rd <- d$measure[1] == "RD"
    d$hr <- d$estimate
    if (rd) { d$hr <- 100 * d$hr; d$lower <- 100 * d$lower; d$upper <- 100 * d$upper }
    if (is.null(xlab)) xlab <- if (rd) "Risk difference, %-points (95% CI)" else "Risk ratio (95% CI)"
  }
  if (is.null(xlab)) xlab <- "Hazard ratio (95% CI)"
  if (is.null(ticks) && !rd) ticks <- c(0.5, 0.75, 1, 1.5, 2)
  d$.row <- factor(d[[rows]], levels = rev(unique(d[[rows]])))
  if (!is.null(cols)) d[[cols]] <- factor(d[[cols]], levels = unique(d[[cols]]))   # order as in the results
  d$.lab <- .fmt_ci(d$hr, d$lower, d$upper)
  aes_c <- if (is.null(colour)) ggplot2::aes() else ggplot2::aes(colour = factor(.data[[colour]]))
  pd <- ggplot2::position_dodge(width = if (is.null(colour)) 0 else 0.5)
  p <- ggplot2::ggplot(d, ggplot2::aes(hr, .row, xmin = lower, xmax = upper)) + aes_c +
    ggplot2::geom_vline(xintercept = if (rd) 0 else 1, linetype = 2, colour = "grey50") +
    ggplot2::geom_pointrange(position = pd) +
    (if (rd) ggplot2::scale_x_continuous(breaks = if (is.null(ticks)) ggplot2::waiver() else ticks,
                                         expand = ggplot2::expansion(mult = 0.25))
     else ggplot2::scale_x_log10(breaks = ticks, labels = function(x) format(x, drop0trailing = TRUE),
                                 expand = ggplot2::expansion(mult = 0.25))) +
    ggplot2::labs(x = xlab, y = NULL, colour = NULL) +
    ggplot2::theme_bw() + ggplot2::theme(panel.grid.minor = ggplot2::element_blank())
  if (is.null(colour)) p <- p + ggplot2::geom_text(ggplot2::aes(label = .lab), vjust = -1.1, size = 3)
  if (!is.null(cols)) p <- p + ggplot2::facet_wrap(stats::as.formula(paste("~", cols)))
  .save_plot(p, file, width, height)
  p
}
