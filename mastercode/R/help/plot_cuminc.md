# plot_cuminc()

Cumulative incidence curves (Stata: plotCuminc)

By default the curves are smoothed (DST rule for figures leaving the data
environment): the estimate is kept at a set of knots and joined by a
monotone curve (monotone cubic Hermite spline), so the curve never
decreases and the times of single events cannot be read off.
Knots are placed at least 'window' apart and, with clip = TRUE, so that
every stretch between two knots holds at least 'few' events. Large groups
get knots every 'window'; small groups fewer knots. smooth = FALSE gives
step curves.

The 'few' rules (clip = TRUE, default), as for masking of table cells:
  - a curve stops where fewer than 'few' persons are at risk;
  - a curve with fewer than 'few' events (up to that point) is not drawn;
  - each rise of a smoothed curve rests on at least 'few' events.
clip = FALSE draws all curves in full (internal use).
The at-risk table counts persons at risk (unweighted) and is masked as
the tables (counts below 'few' are shown as "<few").

**Usage**

```r
plot_cuminc(ci, endpoints = NULL, ci_band = FALSE, smooth = TRUE, window = NULL, clip = TRUE, risk_table = FALSE, few = setting("few"), colours = NULL, linetypes = NULL, legend_title = NULL, legend_position = "bottom", xlab = "Years since index", ylab = "Cumulative incidence", ylim = NULL, titles = NULL, file = NULL, width = 16, height = 10)
```

**Arguments**

| Argument | Description |
|---|---|
| `ci` | Result from gen_cuminc(). |
| `endpoints` | Endpoints to plot (default all); one panel per endpoint. |
| `ci_band` | TRUE: 95% confidence bands. |
| `smooth` | TRUE (default): smoothed curves; FALSE: step curves. |
| `window` | Smallest distance between knots of smoothed curves, in time units (default 1/20 of the follow-up). |
| `clip` | TRUE (default): apply the 'few' rules above. |
| `risk_table` | TRUE: table of numbers at risk under each panel (times from gen_cuminc(risk_times =)). |
| `few` | Limit for clipping curves and masking the at-risk table (default from analysis_setup()). |
| `colours` | Colours per group, e.g. c(Standard = "grey40", New = "firebrick"). |
| `linetypes` | Line types per group, e.g. c(Standard = "dashed", New = "solid"); NULL = solid lines. |
| `legend_title` | Title of the legend (default none). |
| `legend_position` | "bottom", "top", "right", "none" or c(x, y) inside the panel (0-1). |
| `xlab, ylab` | Axis titles. |
| `ylim` | Optional upper limit of the y axis, e.g. 0.2. |
| `titles` | Optional named vector of panel titles per endpoint. |
| `file` | Optional file name (without extension) in the output folder; the plot is saved as .png and .pdf (Stata: savingpath()). |
| `width, height` | Size in cm when saved. |

**Value**

ggplot object (with risk_table a patchwork object); both can be extended with ggplot2 functions, e.g. + annotate(...).

**Example**

```r
ci <- gen_cuminc(d, c("stroke", "bleed"), compete = "death", by = "trt")
plot_cuminc(ci, file = "cuminc")                       # smoothed curves (default)
plot_cuminc(ci, smooth = FALSE)                        # step curves (internal use)
plot_cuminc(ci, ci_band = TRUE, risk_table = TRUE,
            colours = c(Standard = "grey40", New = "firebrick"),
            linetypes = c(Standard = "dashed", New = "solid"), legend_title = "Treatment",
            titles = c(stroke = "Ischaemic stroke", bleed = "Major bleeding"),
            file = "cuminc_risktable", height = 12)
# further changes with ggplot2 (without risk table)
plot_cuminc(ci, legend_position = c(0.2, 0.8), ylim = 0.2) +
  ggplot2::annotate("text", x = 4, y = 0.15, label = "HR 0.70 (0.58-0.85)")
```

Defaults marked `setting(...)` come from `analysis_setup()`. Load the functions with
`source(file.path(analysismacropath, "analysis.R"))`.
