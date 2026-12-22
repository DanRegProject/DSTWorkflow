# ============================================================================
# DST Workflow - masterdata, parquet-workflow (R)
# master.R: danner masterdata i parquet-format (svarer til FullSASworkflow/master.sas)
#
#   Trin 1  SAS-rådata -> parquet (_targets.R, fastreg)          -> rawdata/
#   Trin 2  standardiserede variabelnavne (step2_rename.R)       -> master/step2
#   Trin 3  LPR2-tabeller i LPR3-struktur (step3_alignLPR2.R)     -> master/step3
#   Trin 4  populations- og vandringsregister (step4_population.R) -> master/step4
#
# Hvert trin skriver alle tabeller til sin egen mappe, så det seneste trin
# indeholder de samlede masterdata. Studierne peger på den mappe med
# options(dst_parquet_path = ...) (config$parquet_path i 00_config.R).
# ============================================================================

library(dplyr)

# Konfiguration
project_path <- "E:/ProjektDB/OPEN/Workdata/xxxxxx/Masterdata"    # erstat
raw_path     <- file.path(project_path, "Data/parquet/rawdata")    # = output_dir i _targets.R
master_path  <- file.path(project_path, "Data/parquet/master")

code_path    <- file.path(project_path, "code/Parquetworkflow")    # mappen med disse filer
setwd(code_path)

step_dirs <- lapply(1:6, function(i) file.path(master_path, paste0("step", i)))
invisible(lapply(step_dirs, dir.create, recursive = TRUE, showWarnings = FALSE))

# ----------------------------------------------------------------------------
# Trin 1: SAS-rådata til parquet
# ----------------------------------------------------------------------------
# targets::tar_make() kører _targets.R, som konverterer SAS-filerne til parquet
# i raw_path. Ret konfigurationen i _targets.R ved nye rådatamapper.
# _targets.R er selvstændig og har ikke adgang til objekterne her.
targets::tar_make()

# ----------------------------------------------------------------------------
# Trin 2: Standardiser variabelnavne (renames er defineret i step2_rename.R)
# ----------------------------------------------------------------------------
source("step2_rename.R", encoding = "UTF-8")
datasets <- fs::dir_ls(raw_path, recurse = FALSE, fail = FALSE, type = "dir")
for (ds in datasets) {
  cat("\n", ds, "\n")
  step2_rename(ds, step_dirs[[2]], renames)
}

# ----------------------------------------------------------------------------
# Trin 3: LPR2-strukturer som LPR3 (svarer til de 11 %ensretlpr2-kald i SAS)
# ----------------------------------------------------------------------------
# copy_other = TRUE: øvrige tabeller kopieres med, så step3 indeholder alle tabeller
source("step3_alignLPR2.R", encoding = "UTF-8")
step3_alignLPR2(input_dir = step_dirs[[2]], output_dir = step_dirs[[3]], copy_other = TRUE)

# ----------------------------------------------------------------------------
# Trin 4: Populations- og vandringsregister (population.parquet, vandringer.parquet)
# ----------------------------------------------------------------------------
# Tjek navnene på dødsregister og vandringer! Populationen dannes ud fra BEF og
# dødsregistret; findes BEF ikke, angives studiepopulationen med pop = "...".
source("step4_population.R", encoding = "UTF-8")
step4_population(input_dir  = step_dirs[[3]], output_dir = step_dirs[[4]],
                 dod        = "dod",
                 vandringer = "vnds",
                 copy_other = TRUE)

# Senere trin (endnu ikke porteret fra SAS): nøgler, afdelingstype (trin 5),
# multimorbiditetsregister (beregnes i stedet ved behov med multico_score()).

final_dir <- step_dirs[[4]]    # seneste trin = masterdata til studierne
message("Masterdata klar i ", final_dir,
        "\nBrug i studierne: options(dst_parquet_path = \"", final_dir, "\")")
