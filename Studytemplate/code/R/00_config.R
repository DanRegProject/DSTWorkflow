# ============================================================================
# DST Workflow - studieskabelon (R)
# 00_config.R: projektopsætning og studievalg (svarer til master.sas)
#
# Kør hele filen. Nederst kaldes 01_querydata.R, som henter data:
#   initial_data_collection()  - basispopulation (kør 1 gang)
#   supplemental_data()        - tillægsdata til populationen (kør 1 gang)
# ============================================================================

# installér ved behov (03_analysis.R bruger desuden survival, ggplot2, knitr,
# rmarkdown, prodlim, sandwich og patchwork):
# install.packages(c("DBI", "duckdb", "arrow", "dplyr", "tibble", "stringr", "rlang", "tidyr", "openxlsx"))

library(DBI)
library(duckdb)
library(arrow)
library(dplyr)
library(tibble)
library(stringr)

# ============================================================================
# 1. PROJEKTKONFIGURATION
# ============================================================================

config <- list(
  # global sti er fælles for alle projekter
  global_project      = "xxxxx",
  global_project_path = "X:/Projekter/xxxxx",

  # projektspecifikke navne
  project_name           = "PXXX_yyyyyy",
  project_owner_initials = "QQQ",              # erstat
  project_description    = "Template project", # erstat
  project_date           = Sys.Date(),         # erstat

  project_start_year = 1977,   # se på data fra og med dette år
  project_end_date   = Sys.Date(),

  use_icd8 = FALSE             # TRUE: medtag ICD-8 koder (SAS: useICD8)
)

config$project_path   <- file.path(config$global_project_path, "projects", config$project_name)

# mastercode og masterdata (parquet)
config$macro_path     <- file.path(config$global_project_path, "Mastercode/R")
# masterdata = mappen med seneste trin fra masterdata/code/Parquetworkflow/master.R
config$parquet_path   <- "E:/ProjektDB/OPEN/Workdata/xxxxxx/Masterdata/Data/parquet/master/step4"

# lokale mapper (SAS: localworkdir, localfinaldir, localcodedir, locallogdir)
config$local_work_dir  <- file.path(config$project_path, "tempdata/R")   # SAS: mydata
config$local_final_dir <- file.path(config$project_path, "data/R")       # SAS: myfinal
config$local_stata_dir <- file.path(config$project_path, "data/Stata")
config$local_code_dir  <- file.path(config$project_path, "code/R")
config$local_log_dir   <- file.path(config$project_path, "out")

config$from_date <- as.Date(paste0(config$project_start_year, "-01-01"))
config$max_rows  <- NA     # SAS: sqlmax; sæt fx 1000 under test

for (d in c(config$local_work_dir, config$local_final_dir, config$local_log_dir))
  dir.create(d, recursive = TRUE, showWarnings = FALSE)

# ============================================================================
# 2. FÆLLES FUNKTIONER, DATAKILDER OG INDIKATORER (SAS: common.sas)
# ============================================================================

localmacropath <- paste0(config$macro_path, "/functions/")
source(file.path(config$macro_path, "common.R"))   # funktioner, datasources og indicators

options(dst_parquet_path = config$parquet_path,
        dst_work_dir     = config$local_work_dir,  # save_data(), read_data(), merge_data() m.fl.
        verbose_findrows = FALSE)                  # TRUE: vis genereret SQL

# 2a. Standard CPR-tabeller til fulde udtræk.
#     Bør på sigt flyttes til mastercode/R/common.R. Tjek tabelnavnene mod
#     parquet-mappen; tom select = alle variable.
add_datasource(head = "POPULATION", source = "POPULATION", keytbl = "population")
add_datasource(head = "VANDRINGER", source = "VANDRINGER", keytbl = "vandringer")
add_datasource(head = "DOD",        source = "DOD",        keytbl = "dod")
add_datasource(head = "DODSAASG",   source = "DODSAASG",   keytbl = "dodsaasg")
add_datasource(head = "SSSY",       source = "SSSY",       keytbl = "sssy")
add_datasource(head = "SYSI",       source = "SYSI",       keytbl = "sysi")

# 2b. Lokale, studiespecifikke datakilder og koder (SAS: local_codes.sas).
#     Defineres efter de fælles, så en lokal definition med samme type og navn
#     overskriver den fælles.
local_datasources <- file.path(config$local_code_dir, "local_datasources.R")
local_indicators  <- file.path(config$local_code_dir, "local_indicators.R")
if (file.exists(local_datasources)) source(local_datasources, encoding = "UTF-8")
if (file.exists(local_indicators))  source(local_indicators,  encoding = "UTF-8")

# ============================================================================
# 3. BASISPOPULATION
# ============================================================================
# Indikatornavne pr. type (= head i datasources). Brug én type eller kombinér,
# fx diagnose og lægemiddel. NULL = ikke brugt.
# Eksempel: base <- list(DIAG = "istroke TIA")

base <- list(
  DIAG = NULL,     # LPR eksempel
  LMDB = NULL,     # ATC eksempel
  OPR  = NULL,
  UBE  = NULL,
  LAB  = NULL,
  CAR  = NULL,
  PATO = NULL
)

# Matchet design (SAS: %riskSetMatch): basispopulationen er cases (første idate
# pr. person), og der trækkes kontroller i risikosættet, matchet på køn og
# fødselsår, i live og bosat i Danmark på indextidspunktet. Se
# mastercode/R/help/risksetmatch.md.
riskset <- list(
  use           = FALSE,
  n_controls    = 5,
  dif_birthyear = 0,
  match_vars    = NULL,      # fx "region" (skal findes i basepop og controls)
  controls      = NULL,      # data frame med pnr for kontrolpuljen; NULL = hele populationen
  crit          = NULL,      # fx "b.region <> 84" (a. = case, b. = kontrol)
  timescale     = "age",     # "age" (som i SAS) eller "calendar"
  seed          = 20261221   # fast seed giver samme udtræk ved genkørsel
)

# ============================================================================
# 4. TILLÆGSDATA
# ============================================================================
# Eksempler på lister - erstat med de oplysninger, studiet har brug for.
# Flere lister af samme type kan samles med c(), fx DIAG = c(diaglist, diaglist1).

diaglist  <- NULL     # fx "hf ihd hyplpr"
diaglist1 <- NULL
medlist   <- NULL     # fx "ace loop"
oprlist   <- NULL     # operationer
ubelist   <- NULL     # undersøgelser
lablist   <- NULL

supplemental <- list(
  DIAG = c(diaglist, diaglist1),
  LMDB = medlist,
  OPR  = oprlist,
  UBE  = ubelist,
  LAB  = lablist,
  CAR  = NULL,
  PATO = NULL,
  HMDB = NULL
)

# Fulde udtræk af grundtabellerne for populationen (SAS: HentFuld...).
# Hver gruppe angiver datakilder (head i datasources), der hentes med alle
# variable; tabeller med nøgler (fx adm og diag) flettes af get_data().
full_extract <- list(
  CPR   = TRUE,     # standard CPR, forventes anvendt i alle studier
  SOCIO = FALSE,
  SSSY  = FALSE,
  CAR   = FALSE,
  PATO  = FALSE,
  LPR   = FALSE,
  LMDB  = FALSE,
  LAB   = FALSE
)

full_extract_sources <- list(
  CPR   = c("POPULATION", "VANDRINGER", "BEF", "DOD", "DODSAASG"),
  SOCIO = c("AKM", "FAIK", "UDD"),
  SSSY  = c("SSSY", "SYSI"),
  CAR   = "CAR",
  PATO  = "PATO",
  LPR   = c("DIAG", "OPR", "UBE"),
  LMDB  = c("LMDB", "HMDB"),
  LAB   = "LAB"
)

# Multimorbiditetsindeks (navne som i add_indicator); de nødvendige
# indikatorer hentes med tillægsdata og scoren beregnes i 02_makedata.R
use_scores <- c(
  charlson    = FALSE,
  segal       = FALSE,
  hfrs        = FALSE,
  cha2ds2vasc = FALSE,
  hasbled     = FALSE
)
scores <- names(use_scores)[use_scores]

# ============================================================================
# 5. DOKUMENTATION AF KODER (SAS: %makedoc / %create_datalist)
# ============================================================================
# Skriver alle anvendte indikatorer med koder til Excel i out-mappen.

sets <- toupper(normalize_vec(c(unlist(base), unlist(supplemental),
                                unlist(score_sets(scores)), toupper(scores))))
if (length(sets) > 0)
  indicator_overview(name = paste0("^(", paste(sets, collapse = "|"), ")$"),
                     file = file.path(config$local_log_dir, "indicatorlist.xlsx"))

# ============================================================================
# 6. KØR DATAINDSAMLING
# ============================================================================

source(file.path(config$local_code_dir, "01_querydata.R"), encoding = "UTF-8")

# opdel dataindsamlingen i to trin, udkommentér efter behov
# basispopulation - kør 1 gang
initial_data_collection()
# tillægsdata for basispopulationen - kør 1 gang (kræver initial_data_collection)
supplemental_data()

# dan studiedatasættet
source(file.path(config$local_code_dir, "02_makedata.R"), encoding = "UTF-8")
