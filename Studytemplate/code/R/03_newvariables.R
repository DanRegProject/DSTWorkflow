# ============================================================================
# 03_newvariables.R: nye variable og endepunkter (svarer til newvariables.do)
# ============================================================================

# uden vandringsdata (se 02_makedata.R): bosat hele perioden
if (!"pop_out" %in% names(studiept))        studiept$pop_out <- as.Date(NA)
if (!"resident_idate" %in% names(studiept)) studiept$resident_idate <- TRUE

studiept <- studiept %>%
  mutate(
    sex        = factor(sex, levels = c(0, 1), labels = c("Male", "Female")),
    # slut på opfølgning: udvandring (pop_out fra 02_makedata.R) eller studieslut
    censurdate = pmin(pop_out, studyend, na.rm = TRUE),
    death      = !is.na(deathdate) & deathdate <= censurdate,
    agegrp     = cut(ageidate, c(0, 40, 50, 60, 65, 70, 75, 80, 85, 90, 130), right = FALSE),
    age65      = as.integer(ageidate >= 65),
    age75      = as.integer(ageidate >= 75)
  )

# Diagnoser før indexdato som 0/1 (fra merge_data: <diag>BFIstartBeidate er
# første dato før indexdato)
for (v in diag_list) {
  studiept[[paste0(v, "Bidate")]] <- as.integer(!is.na(studiept[[paste0(v, "BFIstartBeidate")]]))
}

# Behandling ved baseline: indløsning inden for 365 dage før indexdato
# (fra merge_data: <medi>LAeksdBeidate er sidste indløsning før/på indexdato)
for (v in medi_list) {
  studiept[[paste0(v, "base365to0")]] <-
    as.integer(!is.na(studiept[[paste0(v, "LAeksdBeidate")]]) &
                 studiept$idate - studiept[[paste0(v, "LAeksdBeidate")]] <= 365)
}

# Endepunkter: <navn>EndDate og <navn>Status (Stata: genEndpoint)
studiept <- do.call(gen_endpoints, c(list(studiept), endpoints,
                                     list(death_date = "deathdate", censor_date = "censurdate")))
