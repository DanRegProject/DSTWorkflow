# ============================================================================
# DST Workflow - merge_data()
# R version of the SAS %merge() / %reduce() macros (mergegeneric.sas).
#
# For each indicator set the extracted data (from get_data(), saved as
# <type>_<set>_all.parquet or given as a list) is joined to the study
# population by pnr and reduced to one row per pnr and index date:
#
#   <set><postfix>FI<var>Be<IndexDate>  first value before (or at) the index date
#   <set><postfix>LA<var>Be<IndexDate>  last value before (or at) the index date
#   <set><postfix><var>AF<IndexDate>    first value after the index date
#
# Without an index date only <set><postfix><var>AF (first value) is made.
# The variable names are identical to the SAS version, so later SAS/Stata
# code can be reused. The new variables are added to basedata, which is
# returned (SAS: basedata is replaced in place).
# ============================================================================
# Help: mastercode/R/help/merge_data.md
# ============================================================================

#' Merge first/last values of indicator data onto the study population (SAS: %merge)
#'
#' @param basedata   data.frame with pnr and (optionally) the index date variable;
#'                   may hold several rows per pnr, one per index date.
#' @param sets       Indicator names, "hf ihd" or c("hf","ihd").
#' @param type       Datasource/indicator type, e.g. "DIAG".
#' @param indexdate  Name of the index date variable in basedata (NULL = by pnr only).
#' @param datevar    Date variable in the extracted data (default: datasource date).
#' @param invar      Variables to reduce, "start slut diagtype" or c(...).
#' @param outvar     Optional new names for invar (same length). Only needed for
#'                   short names, e.g. before export to Stata (32 characters).
#' @param subset     Restriction on the joined data before reduction: an R
#'                   expression, e.g. diagtype %in% c("A","B"), or a string
#'                   'diagtype %in% c("A","B")'. May refer to the index date.
#' @param postfix    Text added to the set name in the new variable names.
#' @param comp_index "LT" (default): rows with datevar > index date are after;
#'                   "LE": rows with datevar >= index date are after (useful
#'                   for medication data). Also "<" and "<=".
#' @param inlib      Folder with <type>_<set>_all.parquet (default
#'                   getOption("dst_work_dir")), or a named list of data frames
#'                   as returned by get_data().
#' @return basedata with the new variables added.
merge_data <- function(
    basedata,
    sets,
    type,
    indexdate  = NULL,
    datevar    = NULL,
    invar,
    outvar     = NULL,
    subset     = NULL,
    postfix    = "",
    comp_index = "LT",
    inlib      = getOption("dst_work_dir")
) {
  # -- 1. Validate inputs ------------------------------------------------
  if (missing(basedata) || missing(sets) || missing(type) || missing(invar))
    stop("merge_data: basedata, sets, type and invar must be specified.")
  type <- toupper(type)
  if (length(type) != 1L) stop("merge_data: only one type allowed.")
  if (!"pnr" %in% names(basedata)) stop("merge_data: basedata must contain pnr.")
  if (!is.null(indexdate) && !indexdate %in% names(basedata))
    stop("merge_data: index date '", indexdate, "' not found in basedata.")

  comp_index <- toupper(comp_index)
  if (!comp_index %in% c("LT", "LE", "<", "<="))
    stop("merge_data: comp_index (", comp_index, ") not one of: LT LE < <=")
  strict <- comp_index %in% c("LT", "<")

  if (is.null(datevar) || !nzchar(datevar)) datevar <- get_datasource(type)$date
  if (is.null(datevar) || !nzchar(datevar))
    stop("merge_data: datevar not given and no date defined for datasource '", type, "'.")

  invar  <- normalize_vec(invar)
  outvar <- if (is.null(outvar)) invar else normalize_vec(outvar)
  if (length(invar) != length(outvar))
    stop("merge_data: number of variables for input and output not equal.")

  sets <- unique(normalize_vec(sets))   # SAS: %nonrep

  # subset as R expression or string
  subset_q <- enquo(subset)
  subset_expr <- NULL
  if (!quo_is_null(subset_q)) {
    val <- tryCatch(eval_tidy(subset_q), error = function(e) NULL)
    subset_expr <- if (is.character(val) && length(val) == 1L) parse_expr(val) else quo_get_expr(subset_q)
  }

  # keys of basedata: one row per pnr (and index date)
  by_cols <- c("pnr", indexdate)
  keys <- distinct(as.data.frame(basedata)[, by_cols, drop = FALSE])
  if (anyDuplicated(as.data.frame(basedata)[, by_cols, drop = FALSE]) > 0)
    warning("merge_data: basedata has duplicate rows of ", paste(by_cols, collapse = "/"),
            "; the merged values are repeated on these rows.")

  .as_day <- function(x) if (inherits(x, c("Date", "POSIXt", "character"))) as.Date(x) else x

  # -- 2. Loop over sets -------------------------------------------------
  for (set in sets) {
    d <- .read_set(inlib, type, set)
    if (is.null(d)) {
      warning("merge_data: data for ", type, " ", set, " not available.")
      next
    }
    if (!datevar %in% names(d)) {
      warning("merge_data: date variable '", datevar, "' not in data for ", type, " ", set, ".")
      next
    }
    ok <- invar %in% names(d)
    if (!all(ok))
      warning("merge_data: variables not in data for ", type, " ", set, ": ",
              paste(invar[!ok], collapse = ", "))
    iv <- invar[ok]
    ov <- outvar[ok]
    if (length(iv) == 0L) next

    # join to basedata by pnr (SAS: proc sql ... where a.pnr=b.pnr and &subset)
    d <- dplyr::select(d, -dplyr::any_of(setdiff(indexdate, "pnr"))) %>%
      dplyr::inner_join(keys, by = "pnr", relationship = "many-to-many")
    if (!is.null(subset_expr)) d <- dplyr::filter(d, !!subset_expr)

    d <- d %>%
      dplyr::mutate(.date_local = .as_day(.data[[datevar]])) %>%
      dplyr::select(dplyr::all_of(by_cols), .date_local, dplyr::all_of(stats::setNames(iv, ov)))

    outcome <- paste0(set, postfix)

    if (!is.null(indexdate)) {
      # after index: SAS (IndexDate LT datevar); missing dates count as before
      d <- d %>%
        dplyr::mutate(.idx_local   = .as_day(.data[[indexdate]]),
                      .after_local = dplyr::coalesce(if (strict) .idx_local < .date_local
                                                     else .idx_local <= .date_local, FALSE)) %>%
        dplyr::arrange(.data$pnr, .data[[indexdate]], !is.na(.data$.date_local), .data$.date_local)

      before <- d %>%
        dplyr::filter(!.data$.after_local) %>%
        dplyr::group_by(dplyr::across(dplyr::all_of(by_cols))) %>%
        dplyr::summarise(dplyr::across(dplyr::all_of(ov),
                                       list(FI = dplyr::first, LA = dplyr::last),
                                       .names = "{.fn}_{.col}"),
                         .groups = "drop")
      names(before) <- .rename_reduced(names(before), by_cols, outcome, indexdate)

      after <- d %>%
        dplyr::filter(.data$.after_local) %>%
        dplyr::group_by(dplyr::across(dplyr::all_of(by_cols))) %>%
        dplyr::summarise(dplyr::across(dplyr::all_of(ov), dplyr::first, .names = "AF_{.col}"),
                         .groups = "drop")
      names(after) <- .rename_reduced(names(after), by_cols, outcome, indexdate)

      reduced <- dplyr::full_join(before, after, by = by_cols)
    } else {
      reduced <- d %>%
        dplyr::arrange(.data$pnr, !is.na(.data$.date_local), .data$.date_local) %>%
        dplyr::group_by(.data$pnr) %>%
        dplyr::summarise(dplyr::across(dplyr::all_of(ov), dplyr::first, .names = "AF_{.col}"),
                         .groups = "drop")
      names(reduced) <- .rename_reduced(names(reduced), by_cols, outcome, "")
    }

    # variable order and labels as in SAS: FI, LA, AF per variable
    new_vars <- unlist(lapply(ov, function(v) {
      c(if (!is.null(indexdate)) c(paste0(outcome, "FI", v, "Be", indexdate),
                                   paste0(outcome, "LA", v, "Be", indexdate)),
        paste0(outcome, v, "AF", indexdate))
    }))
    for (nv in setdiff(new_vars, names(reduced))) reduced[[nv]] <- NA
    reduced <- reduced[, c(by_cols, new_vars)]
    for (v in ov) {
      idx_txt <- if (is.null(indexdate)) "" else paste0(", ", indexdate)
      if (!is.null(indexdate)) {
        attr(reduced[[paste0(outcome, "FI", v, "Be", indexdate)]], "label") <-
          paste0("First ", v, " for ", outcome, " of ", type, " before inclusion event", idx_txt)
        attr(reduced[[paste0(outcome, "LA", v, "Be", indexdate)]], "label") <-
          paste0("Last ", v, " for ", outcome, " of ", type, " before inclusion event", idx_txt)
      }
      attr(reduced[[paste0(outcome, v, "AF", indexdate)]], "label") <-
        paste0("First ", v, " for ", outcome, " of ", type, " after inclusion event", idx_txt)
    }

    # merge onto basedata, replacing variables from an earlier run (SAS: data merge; if A)
    basedata <- basedata %>%
      dplyr::select(-dplyr::any_of(new_vars)) %>%
      dplyr::left_join(reduced, by = by_cols)
  }

  dplyr::arrange(basedata, dplyr::across(dplyr::all_of(by_cols)))
}
