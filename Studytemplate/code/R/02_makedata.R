# ============================================================================
# DST Workflow - studieskabelon (R)
# 02_makedata.R: dan studiedatasættet (svarer til makedata.sas)
#
# Dette er en skabelon udfyldt til et typisk kohortestudie; forvent nogen
# justering til det aktuelle studie.
# Forudsætter at 00_config.R og 01_querydata.R er kørt.
# ============================================================================

timer("makedata", "start")

# ----------------------------------------------------------------------------
# 1. Definér studiepopulationen
# ----------------------------------------------------------------------------
# Studiepopulationen har én række pr. pnr og indexdato (idate). En person kan
# have en eller flere indexdatoer; alle senere trin (merge_data m.fl.) arbejder
# pr. pnr og idate.
#
# basepop fra 01_querydata.R har én række pr. pnr og basisindikator med
# første dato for indikatoren som idate.

studie <- read_data("basepop")

# Standard: én indexdato pr. person, den første basisbegivenhed
studie <- studie %>%
  arrange(pnr, idate) %>%
  group_by(pnr) %>%
  slice(1) %>%
  ungroup() %>%
  select(pnr, idate, baseind = indicator)

# Alternativ: flere indexdatoer pr. person, fx første forekomst af hver
# basisindikator - behold blot én række pr. pnr og idate:
# studie <- read_data("basepop") %>%
#   distinct(pnr, idate, .keep_all = TRUE) %>%
#   select(pnr, idate, baseind = indicator)

# Matchet design (riskset$use i 00_config.R): cases og kontroller med casens
# indexdato; setid = casens pnr, case = 1 for casen og 0 for kontroller
if (isTRUE(riskset$use)) {
  studie <- read_data("matchpop") %>%
    transmute(pnr = pnr_control, idate, case, setid = pnr_case, n_risk)
}

# Alternativ: indexdato fra et andet udtræk, fx første operation
# studie <- read_data("opr_pci_all") %>%
#   group_by(pnr) %>% summarise(idate = min(as.Date(start_proc)), .groups = "drop")

studie <- studie %>% mutate(idate = as.Date(idate))
log_message(sprintf("Studiepopulation: %d rækker, %d personer",
                    nrow(studie), n_distinct(studie$pnr)))

# ----------------------------------------------------------------------------
# 2. Flet tillægsdata på (SAS: %mergedata)
# ----------------------------------------------------------------------------
# merge_data() danner pr. indikator og variabel:
#   <ind>FI<var>Beidate  første værdi før/på indexdato
#   <ind>LA<var>Beidate  sidste værdi før/på indexdato
#   <ind><var>AFidate    første værdi efter indexdato
# Indikatorlisterne er dem fra 00_config.R (supplemental); en tom liste
# springes over.

# SAS: %smoothhosp() - sammenhængende indlæggelsesperioder er endnu ikke porteret

studie <- merge_data(studie, sets = supplemental$DIAG, type = "DIAG",
                     indexdate = "idate", datevar = "start",
                     invar = "start slut prioritet",
                     postfix = "B", subset = diagtype %in% c("A", "B"))

studie <- merge_data(studie, sets = supplemental$OPR, type = "OPR",
                     indexdate = "idate", datevar = "start_proc",
                     invar = "start_proc")

studie <- merge_data(studie, sets = supplemental$UBE, type = "UBE",
                     indexdate = "idate", datevar = "start_proc",
                     invar = "start_proc")

# Recepter: LE, så indløsning på indexdatoen tæller som efter
studie <- merge_data(studie, sets = supplemental$LMDB, type = "LMDB",
                     indexdate = "idate", datevar = "eksd",
                     invar = "eksd atc", comp_index = "LE")

# Laboratoriedata: tilpas datovariabel og variable til LAB-udtrækket
# studie <- merge_data(studie, sets = supplemental$LAB, type = "LAB",
#                      indexdate = "idate", datevar = "samplingdate",
#                      invar = "samplingdate value")

# Behandlingsperioder ud fra receptdata (SAS: %trtPeriods, %jointrtPeriods,
# %mergetrtPeriods, %DaysCov). Kræver at LMDB-udtrækket har pakningsstørrelse og
# antal pakninger: tilføj fx getvar = "packsize npack" i get_data() i 01_querydata.R.
# Se mastercode/R/help/trt_periods.md m.fl.
#
# ace_per <- trt_periods(read_data("lmdb_ace_all"), drug = "indicator", type = 1,
#                        tabs_per_day = 1, name = "ace")
# arb_per <- trt_periods(read_data("lmdb_arb_all"), drug = "indicator", type = 1,
#                        tabs_per_day = 1, name = "arb")
# ras_per <- join_trt_periods(list(ace = ace_per, arb = arb_per), name = "ras")
# studie  <- merge_trt_periods(studie, ras_per, indexdate = "idate", pervar = "ras")
# studie  <- days_cov(studie, ras_per, "idate", days = 365, pervar = "ras",
#                     outvar = "ras_cov365")          # dage dækket og PDC første år

# ----------------------------------------------------------------------------
# 3. Populationsoplysninger (SAS: %mergePop)
# ----------------------------------------------------------------------------
# Oplysninger fra populationstabellen (fuldt CPR-udtræk: køn, fødsels- og
# dødsdato) flettes på pr. pnr. Fra vandringstabellen dannes pr. pnr og
# indexdato:
#   resident_idate  bosat i Danmark på indexdatoen (TRUE/FALSE)
#   pop_out         udvandringsdato efter indexdatoen (NA = ikke udvandret)
# Personer uden vandringer har været bosat hele perioden.

if (file.exists(file.path(getOption("dst_work_dir"), "population_full_all.parquet"))) {
  pop_info <- read_data("population_full_all") %>%
    select(-any_of(c("source", "indicator", "rec_in", "rec_out"))) %>%
    distinct(pnr, .keep_all = TRUE)
  studie <- studie %>%
    select(-any_of(setdiff(names(pop_info), "pnr"))) %>%
    left_join(pop_info, by = "pnr")
}

if (file.exists(file.path(getOption("dst_work_dir"), "vandringer_full_all.parquet"))) {
  vandr <- read_data("vandringer_full_all") %>%
    transmute(pnr, indv_dato = as.Date(indv_dato), udv_dato = as.Date(udv_dato)) %>%
    distinct()
  ophold <- studie %>%
    distinct(pnr, idate) %>%
    inner_join(vandr, by = "pnr", relationship = "many-to-many") %>%
    filter(indv_dato <= idate, idate < udv_dato) %>%            # opholdet der dækker idate
    group_by(pnr, idate) %>%
    summarise(pop_out = min(udv_dato), .groups = "drop")
  studie <- studie %>%
    select(-any_of(c("pop_out", "resident_idate"))) %>%
    left_join(ophold, by = c("pnr", "idate")) %>%
    mutate(resident_idate = !is.na(pop_out) | !pnr %in% vandr$pnr,
           pop_out = if_else(pop_out >= as.Date("2099-01-01"), as.Date(NA), pop_out))
}

# backup af studie
save_data(list(studie = studie))

# ----------------------------------------------------------------------------
# 4. Risikoscores (SAS: %riskscores / %multicoscore)
# ----------------------------------------------------------------------------
# multico_score() beregner scoren pr. pnr og indexdato ud fra definitionerne
# med add_indicator() og tilføjer <score>idate samt én variabel pr. komponent.
# Data læses fra udtrækkene i tempdata (hentet af supplemental_data()); det
# der mangler, hentes. Ved behov kan der kun ses på en periode før indexdato
# med period_start = "<datovariabel i studie>".
# Segal: komponenten "Admission past 6 mo" kræver variablen indate (seneste
# indlæggelse før idate) i studie, ellers springes den over med en advarsel.

for (sc in scores) {
  studie <- multico_score(sc, studie, mcsdate = "idate")
}

# Egne sammensatte indikatorer (CPR/OTH med crit) beregnes på samme måde, fx
# alle indikatorer der starter med lib_ i local_indicators.R:
# studie <- multico_score("lib", studie, mcsdate = "idate", components = "^LIB_")

save_data(list(studie = studie))

# ----------------------------------------------------------------------------
# 5. Endeligt studiedatasæt
# ----------------------------------------------------------------------------

studiept <- studie
if ("birthdate" %in% names(studiept)) {
  # alder i hele år på indexdato (SAS-skabelonen brugte intck('year'), dvs. kalenderår)
  b <- as.Date(studiept$birthdate)
  studiept$ageidate <- as.integer(format(studiept$idate, "%Y")) - as.integer(format(b, "%Y")) -
    (format(studiept$idate, "%m%d") < format(b, "%m%d"))
}

arrow::write_parquet(studiept, file.path(config$local_final_dir, "studiept.parquet"))

# Eksport til Stata - Stata tillader højst 32 tegn i variabelnavne; brug evt.
# outvar= i merge_data() til kortere navne.
too_long <- names(studiept)[nchar(names(studiept)) > 32]
if (length(too_long) > 0) {
  warning("Variabelnavne over 32 tegn, ikke eksporteret til Stata: ",
          paste(too_long, collapse = ", "))
} else if (requireNamespace("haven", quietly = TRUE)) {
  dir.create(config$local_stata_dir, recursive = TRUE, showWarnings = FALSE)
  haven::write_dta(studiept, file.path(config$local_stata_dir, "studiept.dta"))
}

timer("makedata", "end")
