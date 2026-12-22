# ============================================================================
# DST Workflow - common.R
# Loads the data management functions (SAS: common.sas): the functions in
# functions/, the standard datasources and the indicator definitions in
# indicators/. The analysis functions are loaded separately with
# analysis/analysis.R. See README.md and help/<function>.md.
#
# localmacropath (path of the functions folder, ending in "/") can be set
# before common.R is sourced, e.g. in the study template's 00_config.R.
# ============================================================================

if (!exists("localmacropath")) localmacropath <- "C:/Users/hes8na/OneDrive - Region Syddanmark/Dokumenter/GitHub/DSTWorkflow/mastercode/R/functions/"

# utilities.R first (packages and internal helpers), then one file per user function
for (f in c("utilities.R",
            "add_datasource.R", "get_datasource.R",
            "add_indicator.R", "get_indicator.R", "clone_indicator.R", "indicator_overview.R",
            "get_data.R", "get_full.R", "merge_data.R",
            "multico_score.R", "score_sets.R", "risksetmatch.R",
            "trt_periods.R", "join_trt_periods.R", "merge_trt_periods.R", "days_cov.R",
            "save_data.R", "read_data.R"))
  source(paste0(localmacropath, f), encoding = "UTF-8")
rm(f)

# ============================================================================
# Standard datasources (SAS: %DatasourceDef). Table names are the parquet
# views (lower case) in the master data; one table per source or one shared.
# ============================================================================

add_datasource(
  # data source header (type in add_indicator(), get_data(), merge_data())
    head="DIAG",
  # data sources (distinguishes e.g. the hospital registers)
    source="LPR PRIV PSYK LPR3",
  # Name (Prefix) of source tables with pnr
    keytbl="lpr_adm priv_adm psyk_adm lpr_a_kontakt",
  # Name (Prefix) of source tables with data if not in keytbl, optional
    datatbl="lpr_diag priv_diag psyk_diag lpr_a_diagnose",
  # Name (Prefix) of source tables with supplemental data, optional
    datatbl2=,
  # Internal key variable linking keytbl and datatbl/datatbl2, optional
    key="kontakt_id",
  # Code variable optionally used to restrict on codes, optional
    code="diag",
  # Date variable optionally used to restrict on period, optional
    date="start",
  # Minimum standard variables to extract, optional
    # more can be added with get_data(getvar = )
    select="pnr start slut prioritet diag diagtype kontakt_id forloeb_id"
)
add_datasource(
  # data source header (type in add_indicator(), get_data(), merge_data())
    head="OPR",
  # data sources (distinguishes e.g. the hospital registers)
    source="LPR PRIV LPR3",
  # Name (Prefix) of source tables with pnr
    keytbl="lpr_adm priv_adm lpr_a_kontakt",
  # Name (Prefix) of source tables with data if not in keytbl, optional
    datatbl="lpr_sks_opr priv_sks_opr lpr_a_procedurekonopr",
  # Name (Prefix) of source tables with supplemental data, optional
    datatbl2=,
  # Internal key variable linking keytbl and datatbl/datatbl2, optional
    key="kontakt_id",
  # Code variable optionally used to restrict on codes, optional
    code="proc",
  # Date variable optionally used to restrict on period, optional
    date="start_proc",
  # Minimum standard variables to extract, optional
    # more can be added with get_data(getvar = )
    select="pnr start start_proc proc proctype kontakt_id"
)
add_datasource(
  # data source header (type in add_indicator(), get_data(), merge_data())
    head="UBE",
  # data sources (distinguishes e.g. the hospital registers)
    source="LPR PRIV LPR3",
  # Name (Prefix) of source tables with pnr
    keytbl="lpr_adm priv_adm lpr_a_kontakt",
  # Name (Prefix) of source tables with data if not in keytbl, optional
    datatbl="lpr_sks_ube priv_sks_ube lpr_a_procedurekonube",
  # Name (Prefix) of source tables with supplemental data, optional
    datatbl2=,
  # Internal key variable linking keytbl and datatbl/datatbl2, optional
    key="kontakt_id",
  # Code variable optionally used to restrict on codes, optional
    code="proc",
  # Date variable optionally used to restrict on period, optional
    date="start_proc",
  # Minimum standard variables to extract, optional
    # more can be added with get_data(getvar = )
    select="pnr start start_proc proc proctype kontakt_id"
)
add_datasource(
  # data source header (type in add_indicator(), get_data(), merge_data())
    head="LMDB",
  # data sources
    source="LMDB",
  # Name (Prefix) of source tables with pnr
    keytbl="LMDB",
  # Name (Prefix) of source tables with data if not in keytbl, optional
    datatbl=,
  # Name (Prefix) of source tables with supplemental data, optional
    datatbl2=,
  # Internal key variable linking keytbl and datatbl/datatbl2, optional
    key=,
  # Code variable optionally used to restrict on codes, optional
    code="atc",
  # Date variable optionally used to restrict on period, optional
    date="eksd",
  # Minimum standard variables to extract, optional
    # more can be added with get_data(getvar = )
    select="pnr eksd atc"
)
add_datasource(
  # data source header (type in add_indicator(), get_data(), merge_data())
    head="HMDB",
  # data sources (distinguishes e.g. the hospital registers)
    source="HMDB",
  # Name (Prefix) of source tables with pnr
    keytbl="indberetningmedpris",
  # Name (Prefix) of source tables with data if not in keytbl, optional
    datatbl=,
  # Name (Prefix) of source tables with supplemental data, optional
    datatbl2=,
  # Internal key variable linking keytbl and datatbl/datatbl2, optional
    key=,
  # Code variable optionally used to restrict on codes, optional
    code="atc",
  # Date variable optionally used to restrict on period, optional
    date="adm",
  # Minimum standard variables to extract, optional
    # more can be added with get_data(getvar = )
    select="pnr adm atc"
)
add_datasource(
  # data source header (type in add_indicator(), get_data(), merge_data())
    head="LAB",
  # data sources (distinguishes e.g. the hospital registers)
    source="LAB",
  # Name (Prefix) of source tables with pnr
    keytbl="LAB_DM_FORSKER",
  # Name (Prefix) of source tables with data if not in keytbl, optional
    datatbl=,
  # Name (Prefix) of source tables with supplemental data, optional
    datatbl2=,
  # Internal key variable linking keytbl and datatbl/datatbl2, optional
    key=,
  # Code variable optionally used to restrict on codes, optional
    code=,
  # Date variable optionally used to restrict on period, optional
    date=,
  # Minimum standard variables to extract, optional
    # more can be added with get_data(getvar = )
    select=
)
add_datasource(
  # data source header (type in add_indicator(), get_data(), merge_data())
    head="PATO",
  # data sources (distinguishes e.g. the hospital registers)
    source="PATO",
  # Name (Prefix) of source tables with pnr
    keytbl="fctrekvisition",
  # Name (Prefix) of source tables with data if not in keytbl, optional
    datatbl="dimpatologiskdiagnose",
  # Name (Prefix) of source tables with supplemental data, optional
    datatbl2="fctpatologiskprocedure",
  # Internal key variable linking keytbl and datatbl/datatbl2, optional
    key="dw_ek_rekvisition",
  # Code variable optionally used to restrict on codes, optional
    code="diagnose_snomed_kode",
  # Date variable optionally used to restrict on period, optional
    date="dato_rekvirering",
  # Minimum standard variables to extract, optional
    # more can be added with get_data(getvar = )
    select="pnr dw_ek_rekvisition dato_rekvirering diagnose_snomed_kode diagnose_snomed_sekvensnummer instans_undersogende materialenummer anden_specialprocedure hasteprocedure materiale_antal materialetype specielle_analyser")
add_datasource(
  # data source header (type in add_indicator(), get_data(), merge_data())
    head="CAR",
  # data sources (distinguishes e.g. the hospital registers)
    source="CAR",
  # Name (Prefix) of source tables with pnr
    keytbl="tumor_aarlig",
  # Name (Prefix) of source tables with data if not in keytbl, optional
    datatbl=,
  # Name (Prefix) of source tables with supplemental data, optional
    datatbl2=,
  # Internal key variable linking keytbl and datatbl/datatbl2, optional
    key=,
  # Code variable optionally used to restrict on codes, optional
    code="diagnose",
  # Date variable optionally used to restrict on period, optional
    date=,
  # Minimum standard variables to extract, optional
    # more can be added with get_data(getvar = )
    select=
)
add_datasource(
  # data source header (type in add_indicator(), get_data(), merge_data())
    head="FAIK",
  # data sources (distinguishes e.g. the hospital registers)
    source="FAIK",
  # Name (Prefix) of source tables with pnr
    keytbl="BEF",
  # Name (Prefix) of source tables with data if not in keytbl, optional
    datatbl="FAIK",
  # Name (Prefix) of source tables with supplemental data, optional
    datatbl2=,
  # Internal key variable linking keytbl and datatbl/datatbl2, optional
    key="familie_id",
  # Code variable optionally used to restrict on codes, optional
    code=,
  # Date variable optionally used to restrict on period, optional
    date=,
  # Minimum standard variables to extract, optional
    # more can be added with get_data(getvar = )
    select="pnr familie_id famaekvivadisp_13 famsociogrup_13"
)
add_datasource(
  # data source header (type in add_indicator(), get_data(), merge_data())
    head="BEF",
  # data sources (distinguishes e.g. the hospital registers)
    source="BEF",
  # Name (Prefix) of source tables with pnr
    keytbl="BEF",
  # Name (Prefix) of source tables with data if not in keytbl, optional
    datatbl=,
  # Name (Prefix) of source tables with supplemental data, optional
    datatbl2=,
  # Internal key variable linking keytbl and datatbl/datatbl2, optional
    key=,
  # Code variable optionally used to restrict on codes, optional
    code=,
  # Date variable optionally used to restrict on period, optional
    date=,
  # Minimum standard variables to extract, optional
    # more can be added with get_data(getvar = )
    select="pnr civst"
)
add_datasource(
  # data source header (type in add_indicator(), get_data(), merge_data())
    head="AKM",
  # data sources (distinguishes e.g. the hospital registers)
    source="AKM",
  # Name (Prefix) of source tables with pnr
    keytbl="AKM",
  # Name (Prefix) of source tables with data if not in keytbl, optional
    datatbl=,
  # Name (Prefix) of source tables with supplemental data, optional
    datatbl2=,
  # Internal key variable linking keytbl and datatbl/datatbl2, optional
    key=,
  # Code variable optionally used to restrict on codes, optional
    code=,
  # Date variable optionally used to restrict on period, optional
    date=,
  # Minimum standard variables to extract, optional
    # more can be added with get_data(getvar = )
    select="pnr besks13 socio13"
)
add_datasource(
  # data source header (type in add_indicator(), get_data(), merge_data())
    head="UDD",
  # data sources (distinguishes e.g. the hospital registers)
    source="UDD",
  # Name (Prefix) of source tables with pnr
    keytbl="UDDF",
  # Name (Prefix) of source tables with data if not in keytbl, optional
    datatbl=,
  # Name (Prefix) of source tables with supplemental data, optional
    datatbl2=,
  # Internal key variable linking keytbl and datatbl/datatbl2, optional
    key=,
  # Code variable optionally used to restrict on codes, optional
    code=,
  # Date variable optionally used to restrict on period, optional
    date="hf_vcfra",
  # Minimum standard variables to extract, optional
    # more can be added with get_data(getvar = )
    select="pnr hfaudd"
)


# ============================================================================
# Standard indicator definitions (SAS: icd_atc_codes)
# ============================================================================

for (f in c("diag_codes.R", "opr_codes.R", "ube_codes.R", "lmdb_codes.R",
            "charlson_codes.R", "cha2ds2_vasc_codes.R", "hasbled_codes.R", "segal_codes.R",
            "HFDiabHyp_codes.R", "HFRS_codes.R"))
  source(paste0(localmacropath, "../indicators/", f), encoding = "UTF-8")
rm(f)
