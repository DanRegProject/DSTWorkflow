#' Trin 2.1: Standardiser variabelnavne

step2_1_rename <- function(file,
                           renames,
                           log_file = "step2_rename.log",
                           listnames=FALSE) {
  # ==================================================================
  # Hjælp: append én linje til logfilen
  # ==================================================================
  .log <- function(msg) {
    line <- paste0(format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "  ", msg, "\n")
    con  <- file(log_file, open = "a")   # "a" = append, opretter hvis ny
    on.exit(close(con), add = TRUE)
    writeLines(line, con)
  }

  # ------------------------------------------------------------------
  # 1) Læs kun skema (søjlenavne) - ingen data-ladning
  # ------------------------------------------------------------------
  #ds        <- arrow::open_dataset(as.character(file), format = "parquet")
  #ds        <- fastreg::read_parquet_dataset(as.character(file))

  open_lazy <- function(path) {
    # Detekter __HIVE_DEFAULT_PARTITION__ (eller lignende tomme partitioner)
    subdirs <- list.dirs(path, recursive = FALSE, full.names = FALSE)
    has_default_partition <- any(grepl("__HIVE_DEFAULT_PARTITION__", subdirs, fixed = TRUE))

    if (has_default_partition) {
      cat(
        "\nHive default partition opdaget - læser Parquet-filer direkte (uden hive-inference)."
        )
      pq_files <- list.files(
        path,
        pattern   = "\\.parquet$",
        recursive = TRUE,
        full.names = TRUE
      )
      if (length(pq_files) == 0) {
        stop("Ingen .parquet-filer fundet i: ", path)
      }
      # open_dataset accepterer en character vector af filer → ingen hive-inference
      arrow::open_dataset(pq_files, format = "parquet")
    } else {
      # Normal vej: mappe med veldefinerede year=2023/ osv.
      arrow::open_dataset(path, format = "parquet")
    }
  }
  ds <- open_lazy(file)

  col_names <- names(ds$schema)
  # 1a) Er der kolonner der starter med C_/c_/D_/d_/V_/v_ ?
  prefix_cols <- col_names[grepl("^(C_|c_|D_|d_|V_|v_)", col_names)]
  needs_prefix_strip <- length(prefix_cols) > 0

  # 1b) Slår noget i renames på en eksisterende kolonne ?
  rename_hits <- names(renames)[names(renames) %in% col_names]
  needs_rename <- length(rename_hits) > 0
  any_change <- needs_prefix_strip || needs_rename

  # ------------------------------------------------------------------
  # 2) Ingen ændringer
  # ------------------------------------------------------------------
  if (!any_change) {
      .log(paste0("SKIP   | input: ", file,
                  " | no changes needed, output == input"))
      return(invisible(NULL))
  }

  # ------------------------------------------------------------------
  # 3) Der ER ændringer → læs, transformér, skriv
  # ------------------------------------------------------------------
  #ds <- fastreg::read_parquet_file(file)

  if (any_change) {
    pipe <- ds

  # 3a) Strip C_/D_/V_ prefixes
  if (needs_prefix_strip) {
    pipe <- dplyr::rename_with(pipe,
        .f   = ~ gsub("^(C_|c_|D_|d_|V_|v_)", "", .x),
        .cols = dplyr::starts_with(c("C_", "c_", "D_", "d_", "V_", "v_"))
      )
    dupes <- colnames(pipe)[duplicated(colnames(pipe))]
    if (length(dupes) > 0) {
      warning("Navnekollisioner efter C_/D_/V_-strip: ",
              paste(dupes, collapse = ", "))
    }
  }

  # 3b) Eksplicitte renames
  if (needs_rename) {
    applicable  <- renames[names(renames) %in% colnames(pipe)]
    rename_args <- setNames(rlang::syms(names(applicable)),
                            as.character(applicable))
    pipe <- dplyr::rename(pipe, !!!rename_args)
  }


  # 3d) Materialisér & skriv
  #df <- dplyr::collect(df)

  #ds <- ds %>% to_arrow()

  'tjek om en datovariabel er angivet til at partitionere efter og year ikke eksisterer allerede'
  'så dan year med mutate og kontroller typen af datovariablen '

  dir.create(dirname(output_path), recursive = TRUE)
  #arrow::write_parquet(arrow::as_arrow_table(ds), sink = output_path)
  if (!is.null(partition)) {
    arrow::write_dataset(
      pipe,
      path        = output_path,
      format      = "parquet",
      partitioning = partition
    )
  } else {
    # Ingen partitioning - skriv fladt
    df_flat <- dplyr::collect(pipe)   # ← WARNING: materialiserer!
    arrow::write_parquet(df_flat, sink = output_path)
  }

  rm(pipe,ds)
  gc(full=TRUE)
  # ------------------------------------------------------------------
  # 4) Log summary
  # ------------------------------------------------------------------
  log_parts <- character(0)
  log_parts <- c(log_parts, "input: ", file)
  log_parts <- c(log_parts, " | output: ", output_path)

  if (needs_prefix_strip) {
    log_parts <- c(log_parts,
                   " | prefix strip: ", paste(prefix_cols, collapse = ", "))
  }
  if (needs_rename) {
    pairs <- paste0(rename_hits, "->", renames[rename_hits], sep = "")
    log_parts <- c(log_parts,
                   " | renames: ", paste(pairs, collapse = ", "))
  }
  'if (needs_pnr_filter) {
    log_parts <- c(log_parts,
                   " | pnr missing dropped: ", n_pnr_missing,
                   " rows (", n_before, "->", n_after, ")")
  }
  '
  .log(paste0("TRANSF |", paste(log_parts, collapse = "")))
  }
  invisible(NULL)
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
  "dato_indberetning"      = "dato_indberetning_proc",
  "tidspunkt_indberetning" = "tidspunkt_indberetning_proc",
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