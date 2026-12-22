#' ============================================================================
#' Trin 2: Standardiser variabelnavne (svarer til 2_1-EnsretVariable.sas)
#'
#'  - fjerner præfikserne C_/D_/V_ (store og små bogstaver)
#'  - omdøber variable efter 'renames'; der slås op på både det oprindelige navn
#'    (fx v_cpr) og navnet uden præfiks (fx recnum)
#'  - hive-partitioner (fx year=2010/, inkl. __HIVE_DEFAULT_PARTITION__)
#'    bevares, og data skrives uden at blive læst ind i hukommelsen
#'  - datasæt uden ændringer kopieres uændret (copy_unchanged = TRUE), så
#'    output-mappen indeholder alle tabeller til næste trin
#'
#' Brug (master.R):
#'   source("step2_rename.R")
#'   for (ds in datasets) step2_rename(ds, step_dirs[[2]], renames)
#' ============================================================================

#' Standardiser variabelnavne i ét datasæt
#'
#' @param input_path     Datasætmappe (fx .../rawdata/lpr_adm).
#' @param output_dir     Mappe hvor datasættet skrives (output_dir/<datasætnavn>).
#' @param renames        Navngiven vektor: gammelt navn = nyt navn.
#' @param log_file       Logfil (tilføjes).
#' @param copy_unchanged TRUE: datasæt uden ændringer kopieres til output_dir.
step2_rename <- function(input_path,
                         output_dir,
                         renames,
                         log_file = "step2_rename.log",
                         copy_unchanged = TRUE) {
  # ------------------------------------------------------------------
  # Hjælp: append én linje til logfilen
  # ------------------------------------------------------------------
  .log <- function(msg) {
    cat(format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "  ", msg, "\n", sep = "",
        file = log_file, append = TRUE)
  }

  input_path  <- as.character(input_path)
  output_path <- file.path(output_dir, basename(input_path))

  # ------------------------------------------------------------------
  # 1) Åbn lazy - kun skema, ingen data-ladning
  # ------------------------------------------------------------------
  # Partitioner læses som tekst, så __HIVE_DEFAULT_PARTITION__ bliver NA i
  # stedet for at give fejl ved typegætning, og year bevares som kolonne.
  part_keys <- .hive_keys(input_path)
  ds <- if (length(part_keys) > 0) {
    arrow::open_dataset(
      input_path, format = "parquet",
      partitioning = do.call(arrow::hive_partition,
                             stats::setNames(rep(list(arrow::utf8()), length(part_keys)), part_keys))
    )
  } else {
    arrow::open_dataset(input_path, format = "parquet")
  }

  col_names <- names(ds$schema)
  new_names <- step2_new_names(col_names, renames, keep = part_keys)
  changed   <- col_names != new_names

  # ------------------------------------------------------------------
  # 2) Ingen ændringer
  # ------------------------------------------------------------------
  if (!any(changed)) {
    if (copy_unchanged) {
      if (fs::dir_exists(output_path)) fs::dir_delete(output_path)
      fs::dir_copy(input_path, output_path)
      .log(paste0("COPY   | input: ", input_path, " | output: ", output_path,
                  " | no changes needed"))
    } else {
      .log(paste0("SKIP   | input: ", input_path, " | no changes needed"))
    }
    return(invisible(output_path))
  }

  # ------------------------------------------------------------------
  # 3) Der ER ændringer -> omdøb og skriv (streaming, uden collect)
  # ------------------------------------------------------------------
  dupes <- unique(new_names[duplicated(new_names)])
  if (length(dupes) > 0) {
    stop("Navnekollisioner efter omdøbning i ", input_path, ": ",
         paste(dupes, collapse = ", "))
  }

  rename_args <- stats::setNames(rlang::syms(col_names[changed]), new_names[changed])
  pipe <- dplyr::rename(ds, !!!rename_args)

  if (fs::dir_exists(output_path)) fs::dir_delete(output_path)
  fs::dir_create(output_path)
  arrow::write_dataset(
    pipe,
    path         = output_path,
    format       = "parquet",
    partitioning = if (length(part_keys) > 0) part_keys else NULL
  )

  rm(pipe, ds)
  gc(full = TRUE)

  # ------------------------------------------------------------------
  # 4) Log summary
  # ------------------------------------------------------------------
  .log(paste0("TRANSF | input: ", input_path,
              " | output: ", output_path,
              " | renames: ", paste0(col_names[changed], "->", new_names[changed], collapse = ", ")))
  invisible(output_path)
}

#' Nye variabelnavne: fjern C_/D_/V_ og omdøb efter renames
#'
#' Der slås først op på det oprindelige navn (fx v_cpr), derefter på navnet
#' uden præfiks (fx recnum fra v_recnum), uden hensyn til store/små bogstaver.
#' Variable i 'keep' (partitioner) ændres ikke.
step2_new_names <- function(col_names, renames, keep = character(0)) {
  stripped <- gsub("^(C_|c_|D_|d_|V_|v_)", "", col_names)
  lookup   <- stats::setNames(unname(renames), tolower(names(renames)))   # opslag uden hensyn til store/små bogstaver
  out <- ifelse(tolower(col_names) %in% names(lookup), lookup[tolower(col_names)],
                ifelse(tolower(stripped) %in% names(lookup), lookup[tolower(stripped)], stripped))
  out <- unname(out)
  out[col_names %in% keep] <- col_names[col_names %in% keep]
  out
}

#' Navne på hive-partitioner i en datasætmappe (fx "year" for year=2010/)
.hive_keys <- function(path) {
  subdirs <- basename(fs::dir_ls(path, type = "directory", recurse = TRUE))
  keys <- unique(sub("=.*$", "", subdirs[grepl("^[^=]+=", subdirs)]))
  keys
}

renames <- c(
  "recnum"      = "kontakt_id",
  "inddto"      = "start",
  "uddto"       = "slut",
  "spec"        = "hovedspeciale_ans",
  "sghamt"      = "region_ans",
  "sgh"         = "shak_sgh_ans",
  "afd"         = "shak_afd_ans",
  "sex"         = "koen",
  "kontaars"    = "kontaktaarsag",
  "indm"        = "prioritet",
  "hsgh"        = "shak_sgh_hen",
  "hafd"        = "shak_afd_hen",
  "hendto"      = "dato_henvisning",
  "henm"        = "henvisningsmaade",
  "opdatdto"    = "dato_indberetning_start",
  "opr"         = "proc",
  "odto"        = "start_proc",
  "dw_ek_kontakt"          = "kontakt_id",
  "dw_ek_forloeb"          = "forloeb_id",
  "dw_ek_helbredsforloeb"  = "helbredsforloeb_id",
  "aktionsdiagnose"        = "adiag",
  "diagnosekode"           = "diag",
  "diagnosetype"           = "diagtype",
  "diagnosekode_parent"    = "diagkode_parent",
  "diagnosetype_parent"    = "diagtype_parent",
  "dato_start"             = "start",
  "dato_slut"              = "slut",
  # dato_indberetning og tidspunkt_indberetning omdøbes ikke; get_data()
  # omdøber selv enslydende variable fra flere tabeller (_b, _c)
  "tidspunkt_start"        = "starttid",
  "tidspunkt_slut"         = "sluttid",
  "procedurekode"          = "proc",
  "proceduretype"          = "proctype",
  "procedurekode_parent"   = "prockode_parent",
  "proceduretype_parent"   = "proctype_parent",
  "cprnummer"              = "pnr",
  "v_cpr"                  = "pnr",
  "patient_cpr"            = "pnr"
)
