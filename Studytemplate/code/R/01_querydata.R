# ============================================================================
# DST Workflow - studieskabelon (R)
# 01_querydata.R: dataindsamling (svarer til querydata.sas)
#
# Forudsætter at 00_config.R er kørt (config, base, supplemental,
# full_extract og scores). Funktionerne get_data(), get_full(), save_data(),
# read_data() og score_sets() er fra mastercode (se mastercode/R/help).
#
# Alle udtræk gemmes som parquet i config$local_work_dir (SAS: mydata):
#   mypop.parquet                     studiepopulationen (pnr)
#   basepop.parquet                   basispopulation med første dato (idate)
#   <type>_<indikator>_all.parquet    indikatorudtræk, fx diag_hf_all.parquet
#   <type>_full_all.parquet           fulde udtræk, fx lmdb_full_all.parquet
# ============================================================================

# ----------------------------------------------------------------------------
# Trin 1: basispopulation (SAS: %initial_data_collection)
# ----------------------------------------------------------------------------

initial_data_collection <- function() {
  timer("queryinit", "start")
  log_message(paste0("Basispopulation dannet med: ",
                     paste(names(base), sapply(base, function(x) paste(normalize_vec(x), collapse = " ")),
                           sep = "=", collapse = "; ")))

  basepop <- list()
  for (tp in names(base)) {
    if (length(normalize_vec(base[[tp]])) == 0L) next

    res <- get_data(type = tp, indicators = base[[tp]],
                    from_date = config$from_date, to_date = config$project_end_date,
                    icd8 = config$use_icd8, max_rows = config$max_rows)
    if (length(res) == 0L) next
    save_data(res)

    # én række pr. pnr og indikator med første dato som idate
    date_col <- get_datasource(tp)$date
    for (nm in names(res)) {
      basepop[[nm]] <- res[[nm]] %>%
        mutate(idate = as.Date(.data[[date_col]])) %>%
        group_by(pnr, indicator) %>%
        summarise(idate = min(idate, na.rm = TRUE), .groups = "drop") %>%
        mutate(type = tp)
    }
  }

  if (length(basepop) == 0L) stop("Ingen basispopulation - udfyld 'base' i 00_config.R.")

  # reducér til én liste med pnr (SAS: %makepnrlist)
  basepop <- bind_rows(basepop) %>% arrange(pnr, idate)
  mypop   <- distinct(basepop, pnr)

  save_data(list(basepop = basepop, mypop = mypop))

  # Ved matchet design (riskSetMatch) dannes mypop her ud fra basepop med
  # indexdato idate, inden supplemental_data() køres.

  log_message(sprintf("Basispopulation: %d personer", nrow(mypop)))
  timer("queryinit", "end")
  invisible(mypop)
}

# ----------------------------------------------------------------------------
# Trin 2: tillægsdata for populationen (SAS: %supplemental_data)
# ----------------------------------------------------------------------------

supplemental_data <- function(pop = read_data("mypop")) {
  timer("querysup", "start")
  pop <- distinct(as.data.frame(pop)[, "pnr", drop = FALSE])
  log_message(sprintf("Tillægsdata for %d personer", nrow(pop)))

  # Første og anden del: standard CPR og tilvalgte fulde udtræk
  # (alle år og alle variable for populationen)
  for (grp in names(full_extract)[unlist(full_extract)]) {
    for (tp in full_extract_sources[[grp]]) {
      res <- tryCatch(get_full(tp, in_data = pop, max_rows = config$max_rows),
                      error = function(e) {
                        warning("Fuldt udtræk af ", tp, " fejlede: ", conditionMessage(e))
                        list()
                      })
      save_data(res)
    }
  }

  # Tredje del: tilvalgte selekterede udtræk (indikatorer), inkl. dem der
  # indgår i de valgte multimorbiditetsindeks
  score_ind <- score_sets(scores)
  for (tp in union(names(supplemental), names(score_ind))) {
    sets <- normalize_vec(c(supplemental[[tp]], score_ind[[tp]]))
    if (length(sets) == 0L) next
    res <- get_data(type = tp, indicators = sets, in_data = pop,
                    from_date = config$from_date, to_date = config$project_end_date,
                    icd8 = config$use_icd8, max_rows = config$max_rows)
    save_data(res)
  }

  timer("querysup", "end")
  invisible(NULL)
}
