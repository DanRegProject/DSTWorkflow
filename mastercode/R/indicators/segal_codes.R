# Segal et al, Development of a claims-based frailty indicator anchored to a
# well-established frailty phenotype. Med Care 2017 Jul;55(7):716-722

# Link mellem lineær prædiktor og score (SAS: %let LINKsegal); 'score' er den summerede score
add_indicator(
  type      = "LINK",
  name      = "segal",
  short_txt = "Segal frailty: sandsynlighed (logistisk link)",
  code      = "empty",
  crit      = "1/(1+exp(-score))"
)

# Segal (DIAG)

add_indicator(
  type      = "DIAG",
  name      = "segal1",
  short_txt = "Parkinson",
  code      = "DG20",
  icd8      = "",
  w         = 0.5
)

add_indicator(
  type      = "DIAG",
  name      = "segal2",
  short_txt = "Impaired mobility",
  code      = "DR26 DZ74 DZ75 DZ993",
  icd8      = "",
  w         = 1.24
)

add_indicator(
  type      = "DIAG",
  name      = "segal3",
  short_txt = "Depression, wide def.",
  code      = "DF204 DF251 DF31 DF32 DF33 DF341 DF38 DF41 DF43 DF44 DF920 DT43 DY490 DY492",
  icd8      = "",
  w         = 0.54
)

clone_indicator(
  from_type      = "DIAG",
  to_name      = "segal4",
  from_name = "hf2",
  w         = 0.50
)

add_indicator(
  type      = "DIAG",
  name      = "segal5",
  short_txt = "Arthritis (any type)",
  code      = "DM0 DM1 DM20 DM21 DM22 DM23 DM24 DM32 DM33 DM34 DM35 DM36 DM43 DM6 DM70 DM71 DM72 DM75 DM76 DM77 DM78 DM79 DR26 DR29 DZ87",
  icd8      = "",
  w         = 0.43
)

add_indicator(
  type      = "DIAG",
  name      = "segal6",
  short_txt = "Cognitive impairment",
  code      = "DF0 DG30 DG31 DR41 DR46 DZ032",
  icd8      = "",
  w         = 0.33
)

add_indicator(
  type      = "DIAG",
  name      = "segal7",
  short_txt = "Stroke (wide def)",
  code      = "DI6",
  icd8      = "",
  w         = 0.28
)

add_indicator(
  type      = "DIAG",
  name      = "segal8",
  short_txt = "Paranoia",
  code      = "DF06 DF20 DF21 DF22 DF23 DF24 DF25 DF28 DF29 DF32 DF33 DF44 DF600",
  icd8      = "",
  w         = 0.24
)

add_indicator(
  type      = "DIAG",
  name      = "segal9",
  short_txt = "Chronic skin ulcer",
  code      = "DL89 DL97 DL98",
  icd8      = "",
  w         = 0.23
)

add_indicator(
  type      = "DIAG",
  name      = "segal10",
  short_txt = "Pneumonia (wide def)",
  code      = "DA221 DA37 DA481 DB250 DB440 DB778 DJ1 DJ69",
  icd8      = "",
  w         = 0.21
)

add_indicator(
  type      = "DIAG",
  name      = "segal11",
  short_txt = "Skin and soft tissue infection",
  code      = "DA20 DA21 DA22 DA31 DA36 DA46 DL0 DL10 DL88 DL98 DK12 DE83",
  icd8      = "",
  w         = 0.18
)

add_indicator(
  type      = "DIAG",
  name      = "segal12",
  short_txt = "Mycoses",
  code      = "DB35 DB36 DB37 DB38 DB39 DB4",
  icd8      = "",
  w         = 0.14
)

add_indicator(
  type      = "DIAG",
  name      = "segal13",
  short_txt = "Gout or other crystal-induced arthopathy",
  code      = "DM10 DM11 DN20",
  icd8      = "",
  w         = 0.08
)

add_indicator(
  type      = "DIAG",
  name      = "segal14",
  short_txt = "Falls",
  code      = "DW0 DW1",
  icd8      = "",
  w         = 0.08
)

add_indicator(
  type      = "DIAG",
  name      = "segal15",
  short_txt = "Muscoloskeletal problems",
  code      = "DE106F DE116F DG45 DM DR29 DZ783",
  icd8      = "",
  w         = 0.05
)

add_indicator(
  type      = "DIAG",
  name      = "segal16",
  short_txt = "Urinary tract infection (wide def)",
  code      = "DA368 DN10 DN11 DN12 DN15 DN16 DN288 DN30 DN34 DN35 DN390",
  icd8      = "",
  w         = 0.05
)

# Segal (CPR)

add_indicator(
  type      = "CPR",
  name      = "segal1",
  short_txt = "Age",
  code      = "empty",
  icd8      = "",
  w         = 0.09,
  crit      = "((MCSDate - birthdate)/365)"          # alder i år; bidrag = w * alder
)

add_indicator(
  type      = "CPR",
  name      = "segal2",
  short_txt = "Male sex",
  code      = "empty",
  icd8      = "",
  w         = -0.19,
  crit      = "(sex == 0)"
)

add_indicator(
  type      = "CPR",
  name      = "segal3",
  short_txt = "White Race",
  code      = "empty",
  icd8      = "",
  w         = -0.49,
  crit      = "1"
)

# Segal (OTH)

add_indicator(
  type      = "OTH",
  name      = "segal1",
  short_txt = "Intercept",
  code      = "empty",
  icd8      = "",
  w         = -9,
  crit      = "1"
)

add_indicator(
  type      = "OTH",
  name      = "segal2",
  short_txt = "Admission past 6 mo",
  code      = "empty",
  icd8      = "",
  w         = 0.09,
  crit      = "((MCSDate - indate)/30.4) < 6"   # indate (seneste indlæggelse) skal findes i basedata
)

add_indicator(
  type      = "OTH",
  name      = "segal3",
  short_txt = "Charlson >0",
  code      = "empty",
  icd8      = "",
  w         = 0.31,
  crit      = "(charlson > 0)"   # beregnes af multico_score()
)