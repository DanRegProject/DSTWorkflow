# ============================================================================
# DST Workflow - multico_score()
# R version of the SAS %multicoscore() / %makemulticotables() macros
# (multicoscore.sas), computed on demand for the study population from the
# definitions made with add_indicator().
#
# A score <score> consists of the indicators named <score>1, <score>2, ...
# (or those given in 'components'), of any type:
#   - datasource types (DIAG, LMDB, ...): the component is present when the
#     indicator is observed on or before the index date (MCSDate), after
#     period_start if given and within wdays days before MCSDate if wdays is
#     set. Each component counts once (weight w).
#   - CPR and OTH: crit is an R expression evaluated per pnr and index date,
#     contribution = w * crit (TRUE = 1). crit may refer to
#       * MCSDate / indexdate  (the index date)
#       * variables in basedata and in the population table (birthdate, sex, ...)
#       * other components of the score by name, e.g. lib_htdiag (TRUE/FALSE),
#         lib_htdiag_first / lib_htdiag_last (first/last date before MCSDate)
#       * other scores by name, e.g. charlson or HeartFailDiag, which are
#         computed first (replaces the fixed keywords in the SAS OTH part).
#   Components without weight (w = NA) contribute 0 but can be used in crit
#   and are returned as variables.
#
# Link: an indicator of type LINK with the name of the score defines a
# transformation of the summed score (linear predictor), written with the
# variable 'score' (SAS: %let LINK<score> = ...), e.g.
#   add_indicator(type = "LINK", name = "segal", short_txt = "...",
#                 code = "empty", crit = "1/(1+exp(-score))")
# The score variable then holds the transformed value and <score>lp<MCSDate>
# the linear predictor.
#
# Output (added to basedata, one value per pnr and index date):
#   <score><MCSDate>              the score, e.g. charlsonidate
#   <score>lp<MCSDate>            linear predictor, only when a LINK is defined
#   <component><MCSDate>          the value of each component (1/0 or crit value)
# ============================================================================
# Help: mastercode/R/help/multico_score.md
# ============================================================================

#' Compute a multimorbidity score / composite indicators (SAS: %multicoscore)
#'
#' @param score          Score name, e.g. "charlson"; components are the indicators
#'                       named <score><number> unless 'components' is given.
#' @param basedata       data.frame with pnr and the index date; may hold several
#'                       rows per pnr (one per index date).
#' @param mcsdate        Name of the index date variable in basedata (SAS: MCSDate).
#' @param period_start   Optional name of a date variable in basedata; only events
#'                       from this date are counted (SAS: PeriodStart).
#' @param components     NULL, one regular expression on indicator names (e.g.
#'                       "^LIB_") or a vector of indicator names.
#' @param inlib          Folder with extracted data (<type>_<name>_all.parquet) or
#'                       a named list as returned by get_data().
#' @param popdata        Optional population table (pnr, birthdate, sex/koen, ...);
#'                       default population_full_all from inlib, else extracted.
#' @param fetch          TRUE: extract missing component data with get_data().
#' @param icd8           Use ICD-8 codes when extracting (default TRUE, as in SAS).
#' @param keep_components TRUE: also return one variable per component.
#' @param merge          TRUE: return basedata with the new variables (SAS:
#'                       mergebase=TRUE); FALSE: only keys and new variables.
#' @return data.frame, see 'merge'.
multico_score <- function(
    score,
    basedata,
    mcsdate         = "idate",
    period_start    = NULL,
    components      = NULL,
    inlib           = getOption("dst_work_dir"),
    popdata         = NULL,
    fetch           = TRUE,
    icd8            = TRUE,
    keep_components = TRUE,
    merge           = TRUE,
    .stack          = character(0)
) {
  # -- 1. Validate inputs and find components ----------------------------
  if (!"pnr" %in% names(basedata)) stop("multico_score: basedata must contain pnr.")
  for (v in c(mcsdate, period_start))
    if (!v %in% names(basedata)) stop("multico_score: '", v, "' not found in basedata.")
  .stack <- c(.stack, toupper(score))

  comp <- .score_components(score, components)
  if (nrow(comp) == 0L) stop("multico_score: no indicators found for score '", score, "'.")
  data_types <- intersect(unique(comp$type), toupper(datasources$head))
  crit_types <- setdiff(unique(comp$type), data_types)

  key_cols <- c("pnr", mcsdate, period_start)
  keys <- distinct(as.data.frame(basedata)[, key_cols, drop = FALSE])
  keys$.mcs <- as.Date(keys[[mcsdate]])
  keys$.ps  <- if (is.null(period_start)) as.Date(NA) else as.Date(keys[[period_start]])

  # evaluation context: one row per key with basedata variables and the index date
  ctx <- as.data.frame(basedata) %>%
    distinct(dplyr::across(dplyr::all_of(key_cols)), .keep_all = TRUE)
  ctx <- dplyr::left_join(keys, ctx, by = key_cols)
  ctx$MCSDate   <- ctx$.mcs
  ctx$indexdate <- ctx$.mcs

  comp$var    <- tolower(comp$name)
  dup         <- duplicated(comp$var) | duplicated(comp$var, fromLast = TRUE)
  comp$var[dup] <- paste0(comp$var[dup], "_", tolower(comp$type[dup]))
  comp$outvar <- paste0(comp$var, mcsdate)
  contrib <- list()   # contribution per component
  value   <- list()   # component value per component

  # -- 2. Components from datasources (SAS: LPR&score / LMDB&score) ------
  for (tp in data_types) {
    cc <- comp[comp$type == tp, ]
    d  <- .score_data(tp, cc$name, inlib, keys, fetch, icd8)
    date_col <- get_datasource(tp)$date

    for (i in seq_len(nrow(cc))) {
      di <- if (is.null(d)) NULL else d[toupper(d$indicator) == cc$name[i], , drop = FALSE]
      hit <- keys[, c(key_cols, ".mcs", ".ps")]
      hit$.present <- FALSE
      hit$.first <- hit$.last <- as.Date(NA)

      if (!is.null(di) && nrow(di) > 0L) {
        if (!nzchar(date_col) || !date_col %in% names(di)) {
          warning("multico_score: no date for ", tp, " ", cc$name[i], "; all records counted.")
          di$.date <- as.Date(NA)
        } else di$.date <- as.Date(di[[date_col]])

        ev <- di[, c("pnr", ".date")] %>%
          dplyr::inner_join(keys[, c(key_cols, ".mcs", ".ps")], by = "pnr",
                            relationship = "many-to-many") %>%
          dplyr::filter(is.na(.date) | .date <= .mcs,                  # SAS: indate <= MCSDate
                        is.na(.ps) | is.na(.date) | .date >= .ps)      # SAS: PeriodStart
        if (!is.na(cc$wdays[i]))                                       # SAS: ...D (wdays)
          ev <- dplyr::filter(ev, is.na(.date) | as.numeric(.mcs - .date) <= cc$wdays[i])
        ev <- ev %>%
          dplyr::group_by(dplyr::across(dplyr::all_of(key_cols))) %>%
          dplyr::summarise(.f = suppressWarnings(min(.date, na.rm = TRUE)),
                           .l = suppressWarnings(max(.date, na.rm = TRUE)),
                           .hit = TRUE, .groups = "drop")
        hit <- dplyr::left_join(hit, ev, by = key_cols)
        hit$.present <- !is.na(hit$.hit)
        hit$.first <- dplyr::if_else(is.finite(hit$.f), hit$.f, as.Date(NA))
        hit$.last  <- dplyr::if_else(is.finite(hit$.l), hit$.l, as.Date(NA))
      }
      hit <- hit[match(do.call(paste, ctx[key_cols]), do.call(paste, hit[key_cols])), ]

      v <- cc$var[i]
      ctx[[v]] <- hit$.present
      ctx[[paste0(v, "_first")]] <- hit$.first
      ctx[[paste0(v, "_last")]]  <- hit$.last
      value[[v]]   <- as.integer(hit$.present)
      contrib[[v]] <- if (is.na(cc$w[i])) rep(0, nrow(ctx)) else cc$w[i] * hit$.present
    }
  }

  # -- 3. CPR and OTH components: evaluate crit (SAS: CPRL / OTHL) -------
  popdata_env <- new.env()
  popdata_env$pop <- popdata
  for (tp in c(intersect("CPR", crit_types), setdiff(crit_types, "CPR"))) {
    cc <- comp[comp$type == tp, ]
    for (i in seq_len(nrow(cc))) {
      v    <- cc$var[i]
      crit <- cc$crit[i]
      if (is.na(crit) || !nzchar(trimws(crit))) crit <- "1"
      expr <- parse_expr(crit)
      res  <- .resolve_vars(all.vars(expr), ctx, key_cols, mcsdate, period_start,
                            inlib, popdata_env, fetch, icd8, .stack, basedata)
      ctx  <- .text_dates(res$ctx, all.vars(expr))
      if (length(res$missing) > 0L) {
        warning("multico_score: ", score, " component ", cc$name[i], " (", tp,
                ") not computed, unknown variable(s): ", paste(res$missing, collapse = ", "),
                " - add them to basedata.")
        val <- rep(NA, nrow(ctx))
        con <- rep(0, nrow(ctx))
      } else {
        val <- eval_tidy(expr, data = ctx)
        if (length(val) == 1L) val <- rep(val, nrow(ctx))
        if (inherits(val, "difftime")) val <- as.numeric(val)
        if (is.logical(val)) val[is.na(val)] <- FALSE   # SAS: missing compares as false
        con <- if (is.na(cc$w[i])) rep(0, nrow(ctx)) else cc$w[i] * as.numeric(val)
      }
      ctx[[v]]     <- val
      value[[v]]   <- if (is.logical(val)) as.integer(val) else val
      contrib[[v]] <- con
    }
  }

  # -- 4. Sum up and return ----------------------------------------------
  score_var <- paste0(score, mcsdate)
  out <- ctx[, key_cols, drop = FALSE]
  out[[score_var]] <- Reduce(`+`, contrib)
  attr(out[[score_var]], "label") <- paste0(toupper(score), " index at ", mcsdate,
                                            if (!is.null(period_start)) paste0(", from ", period_start))

  # link between linear predictor and score (SAS: LINK<score>)
  link <- indicators[indicators$type == "LINK" & indicators$name == toupper(score), ]
  if (nrow(link) > 0L && !is.na(link$crit[1]) && nzchar(link$crit[1])) {
    lp_var <- paste0(score, "lp", mcsdate)
    out[[lp_var]] <- as.numeric(out[[score_var]])
    attr(out[[lp_var]], "label") <- paste0(toupper(score), " linear predictor at ", mcsdate)
    out[[score_var]] <- eval_tidy(parse_expr(link$crit[1]), data = list(score = out[[lp_var]]))
    attr(out[[score_var]], "label") <- paste0(toupper(score), " at ", mcsdate, ": ", link$crit[1])
  }
  if (keep_components) {
    for (i in seq_len(nrow(comp))) {
      ov <- comp$outvar[i]
      out[[ov]] <- value[[comp$var[i]]]
      attr(out[[ov]], "label") <- comp$short_txt[i]
    }
  }

  if (!merge) return(out)
  basedata %>%
    dplyr::select(-dplyr::any_of(setdiff(names(out), key_cols))) %>%
    dplyr::left_join(out, by = key_cols)
}
