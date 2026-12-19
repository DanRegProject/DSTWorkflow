# ============================================================================
# local_indicators.R: studiespecifikke koder (svarer til local_codes.sas)
#
# Brug filen til diagnoser (DIAG), operationer (OPR), undersøgelser (UBE),
# recepter (LMDB), sygehusmedicin (HMDB) og laboratoriedata (LAB).
# Overvej om koderne bør med i de fælles definitioner i mastercode/R/indicators.
#
# Indlæses af 00_config.R efter de fælles definitioner; en indikator med samme
# type og navn som en fælles overskriver denne.
#
# Konvention: diagnosekoder skrives med foranstillet D og store bogstaver.
# ============================================================================

# Eksempel
# add_indicator(
#   type      = "DIAG",
#   name      = "slemdiag",
#   short_txt = "det gør ondt, av av",
#   code      = "DA666",
#   icd8      = "666"
# )

# Eksempel på variant af fælles indikator med andet navn
# clone_indicator(from_type = "DIAG", from_name = "hf", to_name = "hfstudie")
