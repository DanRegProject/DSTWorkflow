#' ============================================================================
#' Trin 3: Ensret LPR-2 tabeller til LPR-3 struktur (svarer til 2_2-EnsretLPR2Data.sas)
#'
#'  ADM:        starttid/sluttid som tidspunkt (hms) ud fra indtime/indminut og
#'              udtime/udminut; mangler variablen bruges 11 og 59 (som i SAS).
#'  DIAG:       tillægskoder (diagtype "+") får samme struktur som i LPR-3:
#'              diagkode_parent = den kode tillægskoden hører til, diag = tillægskoden,
#'              diagtype_parent = parent-diagnosens diagtype.
#'  OPR/SKSUBE: proctype ud fra oprart (D/V -> P), tillægskoder som for DIAG
#'              (prockode_parent, proctype_parent), shak_afs_pro = osgh||oafd og
#'              starttid_proc ud fra otime/ominut.
#'
#' Forudsætter at variabelnavnene er standardiseret i trin 2 (step2_rename.R).
#'
#' Brug (master.R):
#'   source("step3_alignLPR2.R")
#'   step3_alignLPR2(input_dir = <output fra trin 2>, output_dir = <trin 3>)
#' ============================================================================

#' Ensret alle LPR-2 tabeller under input_dir
#'
#' @param input_dir  Mappe med datasætmapper fra trin 2 (fx lpr_adm, lpr_diag2010, ...).
#' @param output_dir Mappe hvor de ensrettede datasæt skrives; mappestrukturen
#'                   (inkl. evt. year=... partitioner) bevares.
#' @param heads      Datasætpræfikser der behandles (SAS: de 11 %ensretlpr2-kald).
#'                   Et præfiks matcher mapper som lpr_adm og lpr_adm2010, men ikke
#'                   lpr_a_kontakt (SAS: prxmatch("/^&head.([^A-Za-z]|$)/")).
#' @param copy_other TRUE: datasæt der ikke behandles, kopieres uændret til output_dir,
#'                   så output_dir indeholder alle tabeller.
#' @param log_file   Logfil.
step3_alignLPR2 <- function(input_dir,
                            output_dir,
                            heads = c("lpr_adm", "lpr_diag", "lpr_opr", "lpr_sksopr", "lpr_sksube",
                                      "priv_adm", "priv_diag", "priv_sksopr", "priv_sksube",
                                      "psyk_adm", "psyk_diag"),
                            copy_other = FALSE,
                            log_file = "step3_alignLPR2.log") {
  .log <- function(msg) {
    cat(msg, "\n")
    cat(format(Sys.time(), "%Y-%m-%d %H:%M:%S"), " ", msg, "\n", sep = "",
        file = log_file, append = TRUE)
  }

  datasets <- basename(fs::dir_ls(input_dir, type = "directory", recurse = FALSE))
  done <- character(0)

  for (head in heads) {
    hits <- datasets[grepl(paste0("^", head, "([^A-Za-z]|$)"), datasets, ignore.case = TRUE)]
    if (length(hits) == 0L) {
      .log(paste0("SKIP   | ", head, ": ingen datasæt fundet"))
      next
    }
    kind <- if (grepl("ADM", head, ignore.case = TRUE)) "adm"
            else if (grepl("DIAG", head, ignore.case = TRUE)) "diag"
            else if (grepl("OPR|SKSUBE", head, ignore.case = TRUE)) "opr"
            else stop("Ukendt tabeltype for ", head)

    for (ds in hits) {
      step3_dataset(file.path(input_dir, ds), file.path(output_dir, ds), kind)
      .log(paste0("TRANSF | ", ds, " (", kind, ")"))
      done <- c(done, ds)
    }
  }

  if (copy_other) {
    for (ds in setdiff(datasets, done)) {
      target <- file.path(output_dir, ds)
      if (fs::dir_exists(target)) fs::dir_delete(target)
      fs::dir_copy(file.path(input_dir, ds), target)
      .log(paste0("COPY   | ", ds))
    }
  }
  invisible(done)
}

#' Ensret ét datasæt (en mappe med parquet-filer, evt. hive-partitioneret)
#'
#' Filerne behandles samlet pr. mappe (fx pr. year=... partition), så en
#' tillægskode og dens parent-diagnose altid er i samme datasæt, også hvis
#' konverteringen har delt tabellen i flere part-filer.
step3_dataset <- function(input_path, output_path, kind) {
  files <- fs::dir_ls(input_path, regexp = "\\.parquet$", recurse = TRUE, type = "file")
  if (length(files) == 0L) stop("Ingen parquet-filer i ", input_path)

  for (dir in unique(dirname(files))) {
    grp <- files[dirname(files) == dir]
    df  <- dplyr::collect(arrow::open_dataset(as.character(grp), format = "parquet"))

    df <- switch(kind,
                 adm  = align_lpr2_adm(df),
                 diag = align_lpr2_diag(df),
                 opr  = align_lpr2_opr(df))

    # samme relative placering som input (bevarer fx year=2010/)
    out_dir <- file.path(output_path, fs::path_rel(dir, input_path))
    if (fs::dir_exists(out_dir)) fs::dir_delete(out_dir)
    fs::dir_create(out_dir)
    arrow::write_parquet(df, file.path(out_dir, "part-0.parquet"), compression = "zstd")
    rm(df); gc()
  }
  invisible(output_path)
}

# ----------------------------------------------------------------------------
# Omformninger på data frames
# ----------------------------------------------------------------------------

#' Tidspunkt som i SAS hms(time, minut, 0): variabel hvis den findes, ellers fast værdi
.lpr2_time <- function(df, hour_col, min_col, hour_default = 11, min_default = 59) {
  n <- nrow(df)
  h <- if (hour_col %in% names(df)) as.numeric(df[[hour_col]]) else rep(hour_default, n)
  m <- if (min_col  %in% names(df)) as.numeric(df[[min_col]])  else rep(min_default, n)
  hms::hms(hours = h, minutes = m)
}

#' ADM - opret starttid/sluttid
align_lpr2_adm <- function(df) {
  df$starttid <- .lpr2_time(df, "indtime", "indminut")
  df$sluttid  <- .lpr2_time(df, "udtime",  "udminut")
  df %>%
    dplyr::select(-dplyr::any_of(c("indtime", "indminut", "udtime", "udminut"))) %>%
    dplyr::arrange(pnr, kontakt_id) %>%
    dplyr::distinct()
}

#' DIAG - tillægskoder
#'
#' SAS: for diagtype "+" er diagkode_parent = diag og diag = tildiag. Alle rækker
#' beholdes; diagtype_parent er diagtypen for parent-diagnosen på samme kontakt
#' (parents er rækker med andre diagtyper end "+" og "H").
align_lpr2_diag <- function(df) {
  is_add <- df$diagtype %in% "+"                 # NA-sikker
  df$diagkode_parent <- dplyr::if_else(is_add, df$diag, NA_character_)
  if ("tildiag" %in% names(df))
    df$diag <- dplyr::if_else(is_add, df$tildiag, df$diag)
  df <- dplyr::select(df, -dplyr::any_of("tildiag"))

  parents <- df %>%
    dplyr::filter(!diagtype %in% c("+", "H")) %>%
    dplyr::select(kontakt_id, diagkode_parent = diag, diagtype_parent = diagtype) %>%
    dplyr::distinct()

  df %>%
    dplyr::left_join(parents, by = c("kontakt_id", "diagkode_parent"),
                     relationship = "many-to-many", na_matches = "never") %>%
    dplyr::arrange(kontakt_id) %>%
    dplyr::distinct()
}

#' OPR / SKSOPR / SKSUBE - procedurekoder
align_lpr2_opr <- function(df) {
  # 1. proctype og tillægskoder (SAS: %if %varexist(oprart))
  if ("oprart" %in% names(df)) {
    df$proctype <- dplyr::if_else(df$oprart %in% c("D", "V"), "P", df$oprart)
    is_add <- df$proctype %in% "+"
    df$prockode_parent <- dplyr::if_else(is_add, df$proc, NA_character_)
    if ("tilopr" %in% names(df))
      df$proc <- dplyr::if_else(is_add, df$tilopr, df$proc)
    df$proctype_parent <- dplyr::if_else(is_add, "P", NA_character_)
  }

  # 2. shak_afs_pro = osgh || oafd
  if (all(c("osgh", "oafd") %in% names(df))) {
    df$shak_afs_pro <- dplyr::if_else(is.na(df$osgh) & is.na(df$oafd), NA_character_,
                                      paste0(dplyr::coalesce(as.character(df$osgh), ""),
                                             dplyr::coalesce(as.character(df$oafd), "")))
  }

  # 3. starttid_proc = hms(otime, ominut, 0)
  df$starttid_proc <- .lpr2_time(df, "otime", "ominut")

  # 4. drop variable
  df <- dplyr::select(df, -dplyr::any_of(c("tilopr", "oprart", "osgh", "oafd", "otime", "ominut")))

  # 5. sortér og fjern dubletter
  df %>%
    dplyr::arrange(kontakt_id) %>%
    dplyr::distinct()
}
