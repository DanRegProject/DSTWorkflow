# ============================================================================
# DST Workflow - plot_cuminc()
# Plot of cumulative incidence curves (Stata: plotCuminc)
# Help: mastercode/R/help/plot_cuminc.md
# ============================================================================

#' Cumulative incidence curves (Stata: plotCuminc)
#'
#' By default the curves are smoothed (DST rule for figures leaving the data
#' environment): the estimate is kept at a set of knots and joined by a
#' monotone curve (monotone cubic Hermite spline), so the curve never
#' decreases and the times of single events cannot be read off.
#' Knots are placed at least 'window' apart and, with clip = TRUE, so that
#' every stretch between two knots holds at least 'few' events. Large groups
#' get knots every 'window'; small groups fewer knots. smooth = FALSE gives
#' step curves.
#'
#' The 'few' rules (clip = TRUE, default), as for masking of table cells:
#'   - a curve stops where fewer than 'few' persons are at risk;
#'   - a curve with fewer than 'few' events (up to that point) is not drawn;
#'   - each rise of a smoothed curve rests on at least 'few' events.
#' clip = FALSE draws all curves in full (internal use).
#' The at-risk table counts persons at risk (unweighted) and is masked as
#' the tables (counts below 'few' are shown as "<few").
#'
#' @param ci        Result from gen_cuminc().
#' @param endpoints Endpoints to plot (default all); one panel per endpoint.
#' @param ci_band   TRUE: 95% confidence bands.
#' @param smooth    TRUE (default): smoothed curves; FALSE: step curves.
#' @param window    Smallest distance between knots of smoothed curves, in time units (default 1/20 of the follow-up).
#' @param clip      TRUE (default): apply the 'few' rules above.
#' @param risk_table TRUE: table of numbers at risk under each panel (times from gen_cuminc(risk_times =)).
#' @param few       Limit for clipping curves and masking the at-risk table (default from analysis_setup()).
#' @param colours   Colours per group, e.g. c(Standard = "grey40", New = "firebrick").
#' @param linetypes Line types per group, e.g. c(Standard = "dashed", New = "solid");
#'                  NULL = solid lines.
#' @param legend_title Title of the legend (default none).
#' @param legend_position "bottom", "top", "right", "none" or c(x, y) inside the panel (0-1).
#' @param xlab,ylab Axis titles.
#' @param ylim      Optional upper limit of the y axis, e.g. 0.2.
#' @param titles    Optional named vector of panel titles per endpoint.
#' @param file      Optional file name (without extension) in the output folder;
#'                  the plot is saved as .png and .pdf (Stata: savingpath()).
#' @param width,height Size in cm when saved.
#' @return ggplot object (with risk_table a patchwork object); both can be
#'         extended with ggplot2 functions, e.g. + annotate(...).
plot_cuminc <- function(ci, endpoints = NULL, ci_band = FALSE, smooth = TRUE, window = NULL,
                        clip = TRUE, risk_table = FALSE, few = setting("few"),
                        colours = NULL, linetypes = NULL, legend_title = NULL,
                        legend_position = "bottom",
                        xlab = "Years since index", ylab = "Cumulative incidence", ylim = NULL,
                        titles = NULL, file = NULL, width = 16, height = 10) {
  cv <- attr(ci, "curves")
  if (is.null(cv)) stop("plot_cuminc: give a result from gen_cuminc() (not stacked with bind_rows).")
  if (is.null(endpoints)) endpoints <- unique(cv$endpoint)
  cv <- cv[cv$endpoint %in% endpoints, ]
  maxt <- max(cv$time)
  slev <- unique(attr(ci, "atrisk")$strata)              # group order from gen_cuminc()
  slev <- c(intersect(slev, unique(cv$strata)), setdiff(unique(cv$strata), slev))
  w0 <- if (is.null(window)) maxt / 20 else window
  kfew <- if (clip && few > 0) few else 1
  if (clip && few > 0) {
    cl <- attr(ci, "clip")
    cl <- cl[cl$k == few, c("endpoint", "strata", "time", "events")]
    names(cl)[3:4] <- c(".tclip", ".nev")
    cv <- dplyr::left_join(cv, cl, by = c("endpoint", "strata"))
    drop <- is.na(cv$.tclip) | is.na(cv$.nev) | cv$.nev < few
    gone <- unique(cv[drop, c("endpoint", "strata")])
    if (nrow(gone)) message("plot_cuminc: not drawn (fewer than ", few, " persons or events): ",
                            paste(gone$endpoint, gone$strata, collapse = ", "))
    cv <- cv[!drop & cv$time <= cv$.tclip, ]
    cv$.tclip <- cv$.nev <- NULL
  }
  # start each curve at 0
  start <- dplyr::distinct(cv, endpoint, method, strata) %>%
    dplyr::mutate(time = 0, risk = 0, lower = 0, upper = 0, cum_events = 0L)
  cv <- dplyr::bind_rows(start, cv) %>% dplyr::arrange(endpoint, strata, time)
  if (smooth) cv <- .smooth_curves(cv, w0, kfew)
  cv$strata <- factor(cv$strata, levels = slev)
  lev_draw <- slev[slev %in% cv$strata]
  ptitle <- function(e) if (!is.null(titles) && e %in% names(titles)) titles[[e]] else e
  cv$panel <- factor(vapply(cv$endpoint, ptitle, ""), levels = vapply(endpoints, ptitle, ""))
  one_group <- length(lev_draw) == 1

  curve_plot <- function(dd) {
    p <- ggplot2::ggplot(dd, ggplot2::aes(time, risk, colour = strata, fill = strata, linetype = strata))
    if (ci_band) p <- p + ggplot2::geom_ribbon(ggplot2::aes(ymin = lower, ymax = upper),
                                               alpha = 0.15, colour = NA, show.legend = FALSE)
    p <- p + (if (smooth) ggplot2::geom_line(linewidth = 0.7) else ggplot2::geom_step(linewidth = 0.7)) +
      ggplot2::facet_wrap(~ panel) +
      ggplot2::scale_y_continuous(labels = function(x) paste0(round(100 * x), "%")) +
      ggplot2::scale_x_continuous(limits = c(0, maxt), expand = ggplot2::expansion(mult = 0.06)) +
      ggplot2::labs(x = xlab, y = ylab, colour = legend_title, fill = legend_title, linetype = legend_title) +
      ggplot2::theme_bw() + .legend_theme(legend_position)
    if (!is.null(ylim)) p <- p + ggplot2::coord_cartesian(ylim = c(0, ylim))
    # the same groups in all panels, so the legends can be collected into one
    p <- p + if (is.null(colours)) ggplot2::scale_colour_hue(limits = lev_draw, aesthetics = c("colour", "fill"))
             else ggplot2::scale_colour_manual(values = colours, limits = lev_draw, aesthetics = c("colour", "fill"))
    p <- p + if (is.null(linetypes)) ggplot2::scale_linetype_manual(values = rep("solid", length(lev_draw)),
                                                                     limits = lev_draw, guide = "none")
             else ggplot2::scale_linetype_manual(values = linetypes, limits = lev_draw)
    if (one_group) p <- p + ggplot2::guides(colour = "none", fill = "none", linetype = "none")
    p
  }

  if (!risk_table) {
    p <- curve_plot(cv)
  } else {
    if (!requireNamespace("patchwork", quietly = TRUE)) stop("risk_table = TRUE needs the package patchwork.")
    ar <- attr(ci, "atrisk")
    ar <- ar[ar$endpoint %in% endpoints, ]
    ar$label <- .mask(ar, few, "n_risk")$n_risk
    ar$strata <- factor(ar$strata, levels = rev(levels(cv$strata)))
    parts <- list()
    for (e in endpoints) {
      pc <- curve_plot(cv[cv$endpoint == e, ]) + ggplot2::labs(x = NULL)
      if (e != endpoints[1]) pc <- pc + ggplot2::labs(y = NULL)
      pt <- ggplot2::ggplot(ar[ar$endpoint == e, ], ggplot2::aes(time, strata, label = label)) +
        ggplot2::geom_text(size = 3) + ggplot2::coord_cartesian(clip = "off") +
        ggplot2::scale_x_continuous(limits = c(0, maxt), expand = ggplot2::expansion(mult = 0.06)) +
        ggplot2::labs(x = xlab, y = if (e == endpoints[1]) "At risk" else NULL) +
        ggplot2::theme_bw() +
        ggplot2::theme(panel.grid = ggplot2::element_blank(), panel.border = ggplot2::element_blank(),
                       axis.ticks.y = ggplot2::element_blank(),
                       axis.text.y = if (e == endpoints[1]) ggplot2::element_text() else ggplot2::element_blank())
      parts[[e]] <- pc / pt + patchwork::plot_layout(heights = c(4, 1 + 0.25 * nlevels(cv$strata)))
    }
    p <- patchwork::wrap_plots(parts, nrow = 1) + patchwork::plot_layout(guides = "collect") &
      .legend_theme(legend_position)
  }
  .save_plot(p, file, width, height)
  p
}

.legend_theme <- function(pos) {
  if (is.numeric(pos)) {
    bg <- ggplot2::element_rect(fill = "white", colour = NA)
    if (utils::packageVersion("ggplot2") >= "3.5.0")
      ggplot2::theme(legend.position = "inside", legend.position.inside = pos, legend.background = bg)
    else ggplot2::theme(legend.position = pos, legend.background = bg)
  }
  else ggplot2::theme(legend.position = pos)
}

# Smoothed curves: the estimate at knots joined by a monotone cubic Hermite
# spline. Knots: time 0, then the first curve time at least 'window' after the
# previous knot with at least 'kfew' events since it, and the end of the curve.
# If the last stretch holds 1 to kfew-1 events, it is merged with the one
# before, so every rise rests on at least kfew events.
.smooth_curves <- function(cv, window, kfew = 1, npoints = 400) {
  grp <- split(cv, list(cv$endpoint, cv$strata), drop = TRUE)
  out <- lapply(grp, function(g) {
    g <- g[order(g$time), ]
    g$cum_events[is.na(g$cum_events)] <- 0L
    for (v in c("risk", "lower", "upper")) {      # carry last value over gaps (NA in CI)
      x <- g[[v]]; ok <- !is.na(x)
      g[[v]] <- if (any(ok)) x[ok][pmax(1, cumsum(ok))] else 0
    }
    n <- nrow(g); knots <- 1L; last <- 1L
    for (i in seq_len(n)[-1]) {
      if (g$cum_events[i] - g$cum_events[last] >= kfew && g$time[i] - g$time[last] >= window) {
        knots <- c(knots, i); last <- i
      }
    }
    rest <- g$cum_events[n] - g$cum_events[last]
    if (rest > 0 && rest < kfew && length(knots) > 1) knots <- knots[-length(knots)]
    knots <- unique(c(knots, n))
    grid <- seq(0, g$time[n], length.out = npoints + 1)
    interp <- function(y) {
      x <- g$time[knots]; yk <- y[knots]
      if (length(knots) < 3 || any(diff(yk) < 0)) return(stats::approx(x, yk, xout = grid, rule = 2)$y)
      stats::splinefun(x, yk, method = "monoH.FC")(grid)
    }
    tibble::tibble(endpoint = g$endpoint[1], method = g$method[1], strata = g$strata[1],
                   time = grid, risk = interp(g$risk), lower = interp(g$lower), upper = interp(g$upper))
  })
  dplyr::bind_rows(out)
}
