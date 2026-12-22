# ============================================================================
# DST Workflow - studieskabelon (R)
# 03_analysis.R: analyse og rapport (svarer til master.do i Stata-skabelonen)
#
# Indlæser studiedatasættet fra 02_makedata.R, sætter analysevalg
# (03_setup.R), danner nye variable og endepunkter (03_newvariables.R) og
# laver analyserapporten (report/report.Rmd) samt den maskerede downloadfil.
# ============================================================================

library(dplyr)

# ----------------------------------------------------------------------------
# Projekt og stier (samme mapper som config i 00_config.R)
# ----------------------------------------------------------------------------
project_path <- "X:/Projekter/xxxxx/projects/PXXX_yyyyyy"     # erstat (config$project_path)
project_name <- "PXXX_yyyyyy"                                 # erstat (config$project_name)

code_dir  <- file.path(project_path, "code/R")                # config$local_code_dir
data_dir  <- file.path(project_path, "data/R")                # config$local_final_dir: studiept.parquet fra 02_makedata.R
out_dir   <- file.path(project_path, "out")                   # config$local_log_dir

analysismacropath <- "X:/Projekter/xxxxx/Mastercode/R/analysis/"   # erstat (config$macro_path/analysis/)
source(file.path(analysismacropath, "analysis.R"))

# Maskeret rapport (antal under 5 vises som "<5") til alt, der skal ud af
# datamiljøet. FALSE giver en umaskeret rapport til internt brug.
censor_report <- TRUE

# ----------------------------------------------------------------------------
# Data, analysevalg og nye variable
# ----------------------------------------------------------------------------
studiept <- arrow::read_parquet(file.path(data_dir, "studiept.parquet"))

source(file.path(code_dir, "03_setup.R"), encoding = "UTF-8")          # Stata: globals.do
source(file.path(code_dir, "03_newvariables.R"), encoding = "UTF-8")   # Stata: newvariables.do

# ----------------------------------------------------------------------------
# Rapport: vælg sektioner (svarer til dowe-linjerne i master.do)
# ----------------------------------------------------------------------------
sections <- c(
  "intro",
  "flowchart",
  "table1",
  # "propensity",
  "rates",
  "risks",
  "absrisk",
  "cox",
  "forest",
  "export"          # downloadfil til hjemsendelse - altid sidst
)

report_name <- paste0(project_name, if (censor_report) "Censored" else "Uncensored")
analysis_setup(name = report_name, few = if (censor_report) 5 else 0)

rmarkdown::render(file.path(code_dir, "report", "report.Rmd"),
                  output_file = paste0(report_name, ".html"), output_dir = out_dir,
                  envir = new.env(), encoding = "UTF-8")
