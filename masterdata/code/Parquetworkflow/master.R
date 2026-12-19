# pipeline.R
library(arrow)
library(dplyr)
library(tidyverse)
library(fastreg)
library(stringr)

# Configuration
project_path <- "e:/projektdb/OPEN/workdata/710211/masterdata"
raw_path     <- file.path(paste0(project_path, "/data/parquet/rawdata"))
master_path  <- file.path(paste0(project_path, "/data/parquet/master"))

setwd(paste0(project_path,"/code"))

# Step 1.1 Copy SAS rawdata to parquet workdata

# tar_make() executes _targets.R which converts sas files in Rawdata to parquet files in workdata.
# edit _targets.R config part to include new rawdata folders
# Note _targets.R is self-contained and does not have access to this environment
targets::tar_make()


step_dirs    <- purrr::map(seq(1,6), function(i) {
  file.path(master_path, paste0("step", i))
})

# Sikre output-folders
purrr::map(step_dirs, dir.create, recursive = TRUE, showWarnings = FALSE)

# Step 1.2: Standardize all raw-data
'
datasets <- c("population", "studiepopulation", "akm", "bef",
              "lmdb", "lpr_adm", "lpr_bes", "lpr_diag", "lpr_sksopr",
              "lpr_sksube", "priv_adm", "priv_diag", "priv_sksopr",
              "priv_sksube", "psyk_adm", "psyk_diag",
              "lpr_f_diagnoser", "lpr_f_kontakter", "lpr_f_forloeb",
              "lpr_f_helbredsforloeb", "lpr_f_forloebsmarkoerer",
              "lpr_f_resultater", "lpr_f_procedurer_andre",
              "lpr_f_procedurer_kirurgi", "lpr_f_organisationer",
              "uddf", "vnds", "sssy", "sysi", "dod2024")
'
'                                        # erstattes med dir af parquet folderen
source("step2_1_standardize.R")
# @param raw_dir  Sti til raw-parquet-filer
# @param out_dir  Sti til output-parquet
# @param head     Prefix (f.eks. "lpr_adm", "lmdb")
# @param pnr_var  Navn p? pnr-variabel (default "pnr")
# @param keep     Optional liste af variable at bevare

datasets<-dir(path=raw_path)

for (head in datasets) {
  if(head=="fctrekvisition")           step1_2_standardize(raw_path, step_dirs[[1]], head, pnr_var="cprnummer")
  else if(head=="indberetningmedpris") step1_2_standardize(raw_path, step_dirs[[1]], head, pnr_var="v_cpr")
  else if(head=="lab_dm_forsker")      step1_2_standardize(raw_path, step_dirs[[1]], head, pnr_var="patient_cpr")
  else if(head=="tumor_aarlig")        step1_2_standardize(raw_path, step_dirs[[1]], head, pnr_var="cprnummer")
  else                               step1_2_standardize(raw_path, step_dirs[[1]], head)
}
'
source("step2_1_rename.R")
# include object renames which specifies all variables to rename
'
datasets<-fs::dir_ls(c(raw_path), regexp = glue::glue(".*/part-.*\\.parquet$"),
                     recurse = TRUE, fail = FALSE, type = "file")
'
datasets<-fs::dir_ls(c(raw_path),
                     recurse = FALSE, fail = FALSE, type = "dir")
#step2_1_rename(datasets[1], "rawdata2", renames)

for (head in datasets[1:43]) {
  cat("\n",head,"\n")
    step2_1_rename(head, "rawdata2", renames,listnames=TRUE)
}
step2_1_rename(datasets[which(grepl("dbcg_master_clean", datasets, fixed = TRUE))], "rawdata2", renames,
               listnames=TRUE, yearvar="dato_operation_biopsi",
               yearfun= ~ as.integer(as.character(.) |> substring(7, 11)))
step2_1_rename(datasets[which(grepl("indberetningmedpris", datasets, fixed = TRUE))], "rawdata2", renames,
               listnames=TRUE, yearvar="d_ord_start",
               yearfun = ~ as.integer(format(as.POSIXct(., origin = "1970-01-01"), "%Y")))
step2_1_rename(datasets[which(grepl("lab_dm_forsker", datasets, fixed = TRUE))], "rawdata2", renames,
               listnames=TRUE, yearvar="samplingdate",
               yearfun = ~ as.integer(format(as.Date(., origin = "1970-01-01"), "%Y")))
step2_1_rename(datasets[which(grepl("tumor_aarlig", datasets, fixed = TRUE))], "rawdata2", renames,
               listnames=TRUE, yearvar="diagnosedato",
               yearfun = ~ as.integer(format(as.Date(., origin = "1970-01-01"), "%Y")))

for (head in datasets[1:43]) {
  cat("\n",head,"\n")
  if(any(grepl("dbcg_master_clean", head, fixed = TRUE)))  step2_1_rename(head, "rawdata2", renames,
                                                                         yearvar="dato_operation_biopsi",
                                                                         yearfun= ~ as.integer(as.character(.) |> substring(7, 11)))
  else if(any(grepl("indberetningmedpris", head, fixed = TRUE))) step2_1_rename(head, "rawdata2", renames,
                                                                               yearvar="ord_start",
                                                                               yearfun = ~ as.integer(format(as.POSIXct(., origin = "1970-01-01"), "%Y")))
  else if(any(grepl("lab_dm_forsker", head, fixed = TRUE)))      step2_1_rename(head, "rawdata2", renames,
                                                                               yearvar="samplingdate",
                                                                               yearfun = ~ as.integer(format(as.Date(., origin = "1970-01-01"), "%Y")))
  else if(any(grepl("tumor_aarlig", head, fixed = TRUE)))        step2_1_rename(head, "rawdata2", renames,
                                                                               yearvar="diagnosedato",
                                                                               yearfun = ~ as.integer(format(as.Date(., origin = "1970-01-01"), "%Y")))
  else step2_1_rename(head, "rawdata2", renames)
}

'# Trin 2.2: Ensret variable
step2_2_rename(step_dirs[[1]], step_dirs[[2]], "lpr_adm",     lpr2_renames)
step2_2_rename(step_dirs[[1]], step_dirs[[2]], "lpr_diag",    lpr2_renames)
step2_2_rename(step_dirs[[1]], step_dirs[[2]], "priv_adm",    lpr2_renames)
step2_2_rename(step_dirs[[1]], step_dirs[[2]], "priv_diag",   lpr2_renames)
step2_2_rename(step_dirs[[1]], step_dirs[[2]], "psyk_",       lpr2_renames)
step2_2_rename(step_dirs[[1]], step_dirs[[2]], "lpr_sksopr",  lpr2_oprube_renames)
step2_2_rename(step_dirs[[1]], step_dirs[[2]], "lpr_sksube",  lpr2_oprube_renames)
step2_2_rename(step_dirs[[1]], step_dirs[[2]], "priv_sksopr", lpr2_oprube_renames)
step2_2_rename(step_dirs[[1]], step_dirs[[2]], "priv_sksube", lpr2_oprube_renames)
step2_2_rename(step_dirs[[1]], step_dirs[[2]], "lpr_f_",      lpr3_renames)
# ... (alle datasets)
'
# Trin 2.2: LPR2-strukturer
source("step2_2_alignLPR2.R")
raw_path     <- file.path(paste0(project_path, "/data/parquet/rawdata2"))
raw_path2     <- file.path(paste0(project_path, "/data/parquet/rawdata3"))
step2_2_dispatch <- function(input_dir, output_dir, head) {
  files <- fs::dir_ls(c(input_dir), regexp = glue::glue(".*/part-.*\\.parquet$"),
                      recurse = TRUE, fail = FALSE, type = "file")

  for (f in files) {
    out_f <- file.path(output_dir, basename(f))

    if (grepl("ADM", head, ignore.case = TRUE)) {
      step2_2_adm(f, out_f)
    } else if (grepl("DIAG", head, ignore.case = TRUE)) {
      step2_2_diag(f, out_f)
    } else if (grepl("OPR|SKSUBE", head, ignore.case = TRUE)) {
      step2_2_opr(f, out_f)
    }
  }
}

# Kald - svarer til de 11 %ensretlpr2-kald i SAS [3]
for (h in c("lpr_adm", "lpr_diag", "lpr_sksopr", "lpr_sksube",
            "priv_adm", "priv_diag", "priv_sksopr", "priv_sksube",
            "psyk_adm", "psyk_diag")) {
  step2_2_dispatch(raw_path, raw_path2, h)
}


# Trin 2.3: Årsopdeling
step2_3_split_years(...)

# Trin 3: Nøgler (optionelt)
# Trin 4: Populationsregister
step4_population(...)
# Trin 5: Risikoscores
# Trin 6: Afdelingstype

message("Pipeline færdig - data klar i ", step_dirs[[6]])
