# ============================================================================
# local_datasources.R: studiespecifikke datakilder
#
# Brug filen til datakilder, der kun findes i dette projekt (fx eksterne data
# eller kliniske databaser), eller til at ændre en fælles definition.
# Indlæses af 00_config.R efter mastercode/R/common.R; en datakilde med samme
# head overskriver den fælles.
#
# Tabelnavne er navnet på parquet-mappen/filen i dst_parquet_path (små
# bogstaver). Årsopdelte tabeller (navn2010, navn2011, ...) kan angives uden år.
# ============================================================================

# Eksempel: klinisk database med ét register pr. person
# add_datasource(
#   head     = "DBCG",                 # type i add_indicator() og get_data()
#   source   = "DBCG",                 # kilde(r), fx "LPR PRIV" for sygehusdata
#   keytbl   = "dbcg_master_clean",    # tabel med pnr (én pr. source)
#   datatbl  = "",                     # tabel med data, hvis ikke i keytbl (valgfri)
#   datatbl2 = "",                     # yderligere datatabel (valgfri)
#   key      = "",                     # nøgle mellem keytbl og datatbl/datatbl2
#   code     = "",                     # kodevariabel til udvælgelse med indikatorer
#   date     = "dato_operation_biopsi",# datovariabel til periodeafgrænsning
#   select   = "pnr dato_operation_biopsi"  # standardvariable (tom = alle)
# )
