# Charlson weight 1
add_indicator(
  type      = "DIAG",
  name      = "charlson1",
  short_txt = "Myocardial infarction",
  code      = "DI21 DI22 DI23",
  icd8      = "410",
  w         = 1
)

add_indicator(
  type      = "DIAG",
  name      = "charlson2",
  short_txt = "Congestive heart failure",
  code      = "DI50 DI110 DI130 DI132",
  icd8      = "42709 42710 42711 42719 42899 78249",
  w         = 1
)

add_indicator(
  type      = "DIAG",
  name      = "charlson3",
  short_txt = "Peripheral vascular disease",
  code      = "DI70 DI71 DI72 DI73 DI74 DI77",
  icd8      = "440 441 442 443 444 445",
  w         = 1
)

add_indicator(
  type      = "DIAG",
  name      = "charlson4",
  short_txt = "Cerebrovasvular disease",
  code      = "DI60 DI61 DI62 DI63 DI64 DI65 DI66 DI67 DI68 DI69 DG45 DG46",
  icd8      = "430 431 432 433 434 435 436 437 438",
  w         = 1
)

add_indicator(
  type      = "DIAG",
  name      = "charlson5",
  short_txt = "Dementia",
  code      = "DF00 DF01 DF02 DF03 DF051 DG30",
  icd8      = "29009 29010 29011 29012 29013 29014 29015 29016 29017 29018 29019 29309",
  w         = 1
)

add_indicator(
  type      = "DIAG",
  name      = "charlson6",
  short_txt = "Chronic Pulmonary disease",
  code      = "DJ40 DJ41 DJ42 DJ43 DJ44 DJ45 DJ46 DJ47 DJ60 DJ61 DJ62 DJ63 DJ64 DJ65 DJ66 DJ67 DJ684 DJ701 DJ703 DJ841 DJ920 DJ961 DJ982 DJ983",
  icd8      = "490 491 492 493 515 516 517 518", 
  w         = 1
)

add_indicator(
  type      = "DIAG",
  name      = "charlson7",
  short_txt = "Connective tissue disease",
  code      = "DM05 DM06 DM08 DM09 DM30 DM31 DM32 DM33 DM34 DM35 DM36 DD86",
  icd8      = "712 716 734 446 13599",
  w         = 1
)

add_indicator(
  type      = "DIAG",
  name      = "charlson8",
  short_txt = "Ulcer disease",
  code      = "DK221 DK25 DK26 DK27 DK28",
  icd8      = "53091 53098 531 532 533 534",
  w         = 1
)

add_indicator(
  type      = "DIAG",
  name      = "charlson9",
  short_txt = "Mild liver disease",
  code      = "DB18 DK700 DK701 DK702 DK703 DK709 DK71 DK73 DK74 DK760",
  icd8      = "571 57301 57304",
  w         = 1
)

add_indicator(
  type      = "DIAG",
  name      = "charlson10",
  short_txt = "Diabetes Mellitus",
  code      = "DE100 DE101 DE109 DE110 DE111 DE119",
  icd8      = "249 250",
  w         = 1
)

# Charlson weight 2
add_indicator(
  type      = "DIAG",
  name      = "charlson11",
  short_txt = "Hemiplegia",
  code      = "DG81 DG82",
  icd8      = "344",
  w         = 2
)

add_indicator(
  type      = "DIAG",
  name      = "charlson12",
  short_txt = "Moderate/severe renal disease",
  code      = "DI12 DI13 DN00 DN01 DN02 DN03 DN04 DN05 DN07 DN11 DN14 DN17 DN18 DN19 DQ61",
  icd8      = "403 404 580 581 582 583 584 59009 59319 7531 792",
  w         = 2
)

add_indicator(
  type      = "DIAG",
  name      = "charlson13",
  short_txt = "Diabetes Mellitus with chronic complications",
  code      = "DE102 DE103 DE104 DE105 DE106 DE107 DE108 DE112 DE113 DE114 DE115 DE116 DE117 DE118",
  icd8      = "24901 24902 24903 24904 24905 24908 25001 25002 25003 25004 25005 25008",  
  w         = 2
)

add_indicator(
  type      = "DIAG",
  name      = "charlson14",
  short_txt = "Any tumor",
  code      = "DC0 DC1 DC2 DC3 DC4 DC5 DC6 DC70 DC71 DC72 DC73 DC74 DC75",
  icd8      = "14 15 16 17 18 190 191 192 193 194",
  w         = 2
)

add_indicator(
  type      = "DIAG",
  name      = "charlson15",
  short_txt = "Leukemia",
  code      = "DC91 DC92 DC93 DC94 DC95",
  icd8      = "204 205 206 207",
  w         = 2
)

add_indicator(
  type      = "DIAG",
  name      = "charlson16",
  short_txt = "Lymphoma",
  code      = "DC81 DC82 DC83 DC84 DC85 DC88 DC90 DC96",
  icd8      = "200 201 202 203 27559",
  w         = 2
)

# Charlson weight 3
add_indicator(
  type      = "DIAG",
  name      = "charlson17",
  short_txt = "Moderate/severe liver disease",
  code      = "DB150 DB160 DB162 DB190 DK704 DK72 DK766 DI85",
  icd8      = "07000 07002 07004 07006 07008 57300 4560",
  w         = 3
)

# Charlson weight 6
add_indicator(
  type      = "DIAG",
  name      = "charlson18",
  short_txt = "Metastatic solid tumor",
  code      = "DC76 DC77 DC78 DC79 DC80",
  icd8      = "195 196 197 198 199",
  w         = 6
)

add_indicator(
  type      = "DIAG",
  name      = "charlson19",
  short_txt = "AIDS",
  code      = "DB21 DB22 DB23 DB24",
  icd8      = "07983",
  w         = 6
)