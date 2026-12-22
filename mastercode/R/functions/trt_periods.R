# ============================================================================
# DST Workflow - trt_periods()
# Treatment periods from prescription data (SAS: %trtPeriods / %reduceMediPeriods)
# Help: mastercode/R/help/trt_periods.md
# Internal helper functions are in utilities.R
# ============================================================================

#' Treatment periods from prescription data (SAS: %trtPeriods)
#'
#' Prescriptions (e.g. from get_data("LMDB", ...)) are reduced to periods of
#' presumed continuous treatment per person and drug. The end of a period is
#' estimated by
#'   type 1: fixed dose - the number of tablets bought divided by tabs_per_day,
#'           tablets left over are carried forward;
#'   type 2: variable dose - an individual daily dose estimated from the
#'           purchases so far (between min_dosage and max_dosage);
#'   type 3: fixed period - inclusion_days from each purchase.
#' A new purchase continues the period if it is made before the end of the
#' period plus a grace period of min(slipdays, length * slipscale / 100) + 1 day.
#'
#' @param indata         Prescriptions with pnr, eksd and the drug variable;
#'                       type 1/2 also packsize, npack (and strnum for type 2).
#' @param drug           Variable identifying the drug, e.g. "indicator" or "atc".
#' @param type           1, 2 or 3, see above.
#' @param name           Prefix of the output variables (<name>start, <name>end, ...);
#'                       default the value of 'drug' (as in SAS).
#' @param bydrug         TRUE: periods per value of 'drug'. FALSE (default, as in
#'                       SAS): all drugs in indata form one treatment, named by the
#'                       drug values joined with "_".
#' @param indexdate      Optional index date: a variable in indata or a Date. Adds
#'                       Before/During/After indicators and the period number.
#' @param tabs_per_day   Type 1: number of tablets per day.
#' @param std_dosage     Type 2: initial daily dose (number or variable in dosedata/indata).
#' @param max_dosage     Type 2: upper limit of the daily dose (number or variable).
#' @param min_dosage     Type 2: lower limit of the daily dose (number or variable).
#' @param inclusion_days Type 3: days covered from each purchase.
#' @param slipdays       Max. extra days allowed between purchases.
#' @param slipscale      Extra days allowed in percent of the period length; NA:
#'                       only slipdays is used.
#' @param dosedata       Type 2: optional data frame with one row per pnr holding
#'                       individual std/min/max dosages (variables named as in the
#'                       arguments).
#' @param subset         Optional restriction of indata, R expression or string.
#' @param packsize,npack,strnum Names of the variables with tablets per pack, number
#'                       of packs and strength (WHO doses per tablet).
#' @return tibble with one row per treatment period.
trt_periods <- function(
    indata,
    drug,
    type,
    name           = drug,
    bydrug         = FALSE,
    indexdate      = NULL,
    tabs_per_day   = NULL,
    std_dosage     = NULL,
    max_dosage     = Inf,
    min_dosage     = 0.1,
    inclusion_days = NULL,
    slipdays       = 1,
    slipscale      = 1.5,
    dosedata       = NULL,
    subset         = NULL,
    packsize       = "packsize",
    npack          = "npack",
    strnum         = "strnum"
) {
  # -- 1. Validate inputs ------------------------------------------------
  type <- as.integer(type)
  if (!type %in% 1:3) stop("trt_periods: type must be 1, 2 or 3.")
  if (type == 1 && is.null(tabs_per_day)) stop("trt_periods: tabs_per_day must be specified if type = 1.")
  if (type == 2 && is.null(std_dosage))   stop("trt_periods: std_dosage must be specified if type = 2.")
  if (type == 3 && is.null(inclusion_days)) stop("trt_periods: inclusion_days must be specified if type = 3.")

  d <- as.data.frame(indata)
  need <- c("pnr", "eksd", drug, if (type %in% 1:2) c(packsize, npack), if (type == 2) strnum)
  miss <- setdiff(need, names(d))
  if (length(miss)) stop("trt_periods: variables not in indata: ", paste(miss, collapse = ", "),
                         " (extract them with get_data(..., getvar = ...)).")

  subset_q <- rlang::enquo(subset)
  if (!rlang::quo_is_null(subset_q)) {
    val  <- tryCatch(rlang::eval_tidy(subset_q), error = function(e) NULL)
    expr <- if (is.character(val) && length(val) == 1L) rlang::parse_expr(val) else rlang::quo_get_expr(subset_q)
    d <- dplyr::filter(d, !!expr)
  }

  # index date as variable or constant
  idx_name <- NULL
  if (!is.null(indexdate)) {
    if (is.character(indexdate) && length(indexdate) == 1L && indexdate %in% names(d)) {
      idx_name <- indexdate
    } else {
      idx_name <- "indexdate"
      d$indexdate <- as.Date(indexdate)
    }
    d[[idx_name]] <- as.Date(d[[idx_name]])
  }

  # all drugs as one treatment (SAS: bydrug=FALSE)
  d[[drug]] <- as.character(d[[drug]])
  if (!bydrug) d[[drug]] <- paste(sort(unique(d[[drug]])), collapse = "_")

  # -- 2. Purchases per day (SAS: packsize*NPack, strnum*packsize, proc summary) --
  d$eksd <- as.Date(d$eksd)
  d$.tabs <- if (type %in% 1:2) as.numeric(d[[packsize]]) * as.numeric(d[[npack]]) else 0
  d$.dose <- if (type == 2) as.numeric(d[[strnum]]) * d$.tabs else 0

  # type 2: individual dosages
  dose_cols <- list(std = std_dosage, min = min_dosage, max = max_dosage)
  if (type == 2) {
    for (k in names(dose_cols)) {
      v <- dose_cols[[k]]
      col <- paste0(".", k)
      if (is.character(v)) {
        src <- if (!is.null(dosedata) && v %in% names(dosedata)) dosedata else if (v %in% names(d)) NULL
               else stop("trt_periods: dosage variable '", v, "' not found in dosedata or indata.")
        if (!is.null(src)) {
          if (anyDuplicated(src$pnr)) stop("trt_periods: more than one dose per pnr in dosedata.")
          d[[col]] <- as.numeric(src[[v]][match(d$pnr, src$pnr)])
        } else d[[col]] <- as.numeric(d[[v]])
      } else d[[col]] <- as.numeric(v)
    }
    if (!is.null(dosedata)) d <- d[d$pnr %in% dosedata$pnr, , drop = FALSE]   # SAS: if a and b
  } else {
    d$.std <- d$.min <- d$.max <- NA_real_
  }

  ord <- order(d$pnr, d[[drug]], d$eksd)
  d <- d[ord, , drop = FALSE]
  day_key <- paste(d$pnr, d[[drug]], as.numeric(d$eksd), sep = "\r")
  first <- !duplicated(day_key)
  grp <- cumsum(first)
  by_day <- d[first, c("pnr", drug, "eksd", ".std", ".min", ".max", idx_name), drop = FALSE]
  by_day$.tabs <- rowsum(d$.tabs, grp, na.rm = TRUE)[, 1]
  by_day$.dose <- rowsum(d$.dose, grp, na.rm = TRUE)[, 1]

  # -- 3. Periods (SAS: data step with retain) ----------------------------
  key <- paste(by_day$pnr, by_day[[drug]], sep = "\r")
  per <- .trt_periods_core(
    key = key, eksd = as.numeric(by_day$eksd), tabs = by_day$.tabs, dose = by_day$.dose,
    type = type, tabs_per_day = if (is.null(tabs_per_day)) NA_real_ else as.numeric(tabs_per_day),
    std = by_day$.std, mind = by_day$.min, maxd = by_day$.max,
    inclusion_days = if (is.null(inclusion_days)) NA_real_ else as.numeric(inclusion_days),
    slipdays = slipdays, slipscale = slipscale)

  rows <- per$row
  out <- tibble::tibble(pnr = by_day$pnr[rows])
  out[[drug]] <- by_day[[drug]][rows]
  if (!is.null(idx_name)) out[[idx_name]] <- by_day[[idx_name]][rows]
  out[[paste0(name, "start")]] <- as.Date(per$start, origin = "1970-01-01")
  out[[paste0(name, "end")]]   <- as.Date(per$end,   origin = "1970-01-01")
  out$nvisits <- per$nvisits
  if (type == 1) out$maxpack   <- per$maxpack
  if (type == 2) out$dailydose <- per$dailydose
  attr(out[[paste0(name, "start")]], "label") <- paste(name, "treatment period start")
  attr(out[[paste0(name, "end")]], "label")   <- paste(name, "treatment period end")
  attr(out$nvisits, "label") <- "Number of pharmacy visits in treatment period"

  # -- 4. Position relative to the index date and period number ----------
  sfx <- if (is.null(idx_name)) "" else idx_name
  pvar <- paste0(name, "Period", sfx)
  st <- out[[paste0(name, "start")]]; en <- out[[paste0(name, "end")]]
  if (!is.null(idx_name)) {
    ix <- out[[idx_name]]
    b <- paste0(name, "Before", idx_name); du <- paste0(name, "During", idx_name); a <- paste0(name, "After", idx_name)
    out[[b]]  <- as.integer(ix > en)
    out[[du]] <- as.integer(ix > st & ix <= en)
    out[[a]]  <- as.integer(ix <= st)
    attr(out[[b]], "label")  <- paste(name, "treatment period before", idx_name)
    attr(out[[du]], "label") <- paste(name, "treatment period before and at", idx_name)
    attr(out[[a]], "label")  <- paste(name, "treatment period after or starting at", idx_name)
    grp <- list(out$pnr, out[[drug]])
    # before: -1 for the latest, -2 ...; during: 0; after: 1 for the first, 2 ...
    out[[pvar]] <- 0L
    nb <- stats::ave(as.numeric(out[[b]] == 1), grp, FUN = function(x) rev(cumsum(rev(x))))
    na <- stats::ave(as.numeric(out[[a]] == 1), grp, FUN = cumsum)
    out[[pvar]][out[[b]] == 1] <- -as.integer(nb[out[[b]] == 1])
    out[[pvar]][out[[a]] == 1] <-  as.integer(na[out[[a]] == 1])
  } else {
    out[[pvar]] <- as.integer(stats::ave(seq_len(nrow(out)), list(out$pnr, out[[drug]]), FUN = seq_along))
  }

  dplyr::arrange(out, dplyr::across(dplyr::all_of(c("pnr", drug, pvar))))
}
