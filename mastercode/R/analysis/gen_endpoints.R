# ============================================================================
# DST Workflow - gen_endpoints()
# Endpoint variables for survival analysis (Stata: genEndpoint)
# Help: mastercode/R/help/gen_endpoints.md
# ============================================================================

#' Generate endpoint variables <name>EndDate and <name>Status (Stata: genEndpoint)
#'
#' Each endpoint is given as name = date variable(s) of the event. The end
#' date is the first of the event date(s), the death date and the end of
#' study (censoring); the status is 1 if the period ends with the event.
#' "death" among the dates means that death is part of the (combined) endpoint.
#'
#' @param data   Study data.
#' @param ...    Endpoints, e.g. stroke = "strokedateafidate",
#'               mace = c("midateafidate", "strokedateafidate"),
#'               macedeath = c("midateafidate", "strokedateafidate", "death"),
#'               death = "death".
#' @param death_date  Date of death variable.
#' @param censor_date Date of end of follow-up variable (e.g. min(emigration, study end)).
#' @return data with <name>EndDate (Date) and <name>Status (0/1) for each endpoint.
gen_endpoints <- function(data, ..., death_date = "deathdate", censor_date = "censurdate") {
  eps <- list(...)
  if (length(eps) == 0 || is.null(names(eps)) || any(names(eps) == ""))
    stop("gen_endpoints: give endpoints as name = date variable(s).")
  dd <- as.Date(data[[death_date]]); cd <- as.Date(data[[censor_date]])
  for (nm in names(eps)) {
    vars <- eps[[nm]]
    use_death <- "death" %in% vars
    dates <- setdiff(vars, "death")
    miss <- setdiff(dates, names(data))
    if (length(miss)) stop("gen_endpoints: variables not in data: ", paste(miss, collapse = ", "))
    ev <- if (length(dates)) do.call(pmin, c(lapply(dates, function(v) as.Date(data[[v]])), na.rm = TRUE))
          else as.Date(rep(NA, nrow(data)))
    end <- pmin(ev, dd, cd, na.rm = TRUE)
    status <- !is.na(ev) & ev == end
    if (use_death) status <- status | (!is.na(dd) & dd == end)
    data[[paste0(nm, "EndDate")]] <- end
    data[[paste0(nm, "Status")]]  <- as.integer(status %in% TRUE)
    attr(data[[paste0(nm, "EndDate")]], "label") <- paste("Date of end of period at risk for endpoint", nm)
    attr(data[[paste0(nm, "Status")]], "label")  <- paste("Status for endpoint", nm)
    message(sprintf("Endpoint %-12s events: %d of %d", nm, sum(data[[paste0(nm, "Status")]]), nrow(data)))
  }
  data
}
