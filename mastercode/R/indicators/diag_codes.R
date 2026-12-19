# definitions 2020

# alcorel - alcohol related diseases
add_indicator(
  type      = "DIAG",
  name      = "alcorel",
  short_txt = "alcohol related diseases",
  code      = "DE244 DE529A DF105 DF106 DF107 DF108 DF109 DG312 DG621 DG721 DI426 DK292 DK70 DK852 DK860 DL278A DO354 DP043"
)

# alco - alcohol abuse
add_indicator(
  type      = "DIAG",
  name      = "alco",
  short_txt = "alcohol abuse",
  code      = "DF100 DF101 DF102 DF103 DF104 DR780 DT500A DT51 DX65 DZ714 DZ721 DZ358M10 DZ39310 DZ3932 DZ502 DZ714 DZ721"
)

# copd - chronic obstructive pulmonary disorder (kol)
add_indicator(
  type      = "DIAG",
  name      = "copd",
  short_txt = "chronic obstructive pulmonary disorder (kol)",
  code      = "DJ44 ALAL21"
)

# diablpr - diabetes mellitus
add_indicator(
  type      = "DIAG",
  name      = "diablpr",
  short_txt = "diabetes mellitus",
  code      = "DE10 DE11 DE12 DE13 DE14 DH360 DO240 DO241 DO242 DO243"
)

# diabcomp - diabetes with chronic complications
add_indicator(
  type      = "DIAG",
  name      = "diabcomp",
  short_txt = "diabetes with chronic complications",
  code      = "DE102 DE103 DE104 DE105 DE106 DE107 DE108 DE112 DE113 DE114 DE115 DE116 DE117 DE118 DH360"
)

# dvtall - deep venous thrombosis (inclusive)
add_indicator(
  type      = "DIAG",
  name      = "dvtall",
  short_txt = "deep venous thrombosis (inclusive)",
  code      = "DI636 DI676 DI801 DI802 DI803 DI808 DI809 DI819 DI822 DI823 DI828 DI829 DO223 DO229 DO871 DO879"
)

# dvtstr - deep venous thrombosis (exclusive)
add_indicator(
  type      = "DIAG",
  name      = "dvtstr",
  short_txt = "deep venous thrombosis (exclusive)",
  code      = "DI801 DI802 DI803 DI808 DI809"
)
add_indicator(
  type      = "DIAG",
  name      = "Genbleed",
  short_txt = "General bleeding",
  code      = "DD500 DD62 DD683 DD698 DD699 DR58 DT792A DT792B"
)
add_indicator(
  type      = "DIAG",
  name      = "GIbleed",
  short_txt = "Gastrointestinal bleeding",
  code      = "DI850 DI864A DK226 DK228F DK250 DK252 DK254 DK256 DK260 DK262 DK264 DK266 DK270 DK272 DK274 DK276 DK280 DK282 DK284 DK286 DK290 DK298A DK625 DK638B DK638C DK661 DK838F DK868G DK920 DK921 DK922"
)

# hf - heart failure (inclusive cardiomyopathies)
add_indicator(
  type      = "DIAG",
  name      = "hf",
  short_txt = "heart failure (inclusive cardiomyopathies)",
  code      = "DI110 DI130 DI132 DI420 DI50 DI426 DI427 DI429"
)
# hf - heart failure (inclusive cardiomyopathies)
add_indicator(
  type      = "DIAG",
  name      = "hf2",
  short_txt = "Congestive heart failure",
  code      = "DI110 DI130 DI132 DI420 DI50",
  icd8      = "42709 42710 42711 42719 42899 78249"
)
# hfstr - heart failure str version
add_indicator(
  type      = "DIAG",
  name      = "hfstr",
  short_txt = "heart failure str version",
  code      = "DI110 DI130 DI132 DI420 DI50"
)

# hyplpr - hypertension
add_indicator(
  type      = "DIAG",
  name      = "hyplpr",
  short_txt = "hypertension",
  code      = "DI10 DI11 DI12 DI13 DI15"
)
add_indicator(
  type      = "DIAG",
  name      = "ICbleed",
  code      = "DI60 DI61 DI62 DI690 DI691 DI692",
  short_txt = "Intracranial bleeding"
)  
# ihd - ischemic heart disease
add_indicator(
  type      = "DIAG",
  name      = "ihd",
  short_txt = "ischemic heart disease",
  code      = "DI20 DI21 DI23 DI24 DI25"
)

# liver - clinically relevant liver disease
add_indicator(
  type      = "DIAG",
  name      = "liver",
  short_txt = "clinically relevant liver disease",
  code      = "DB150 DB160 DB162 DB18 DB190 DI85 DK700 DK701 DK702 DK703 DK704 DK709 DK71 DK72 DK73 DK74 DK760 DK766"
)
# liver - clinically relevant liver disease
add_indicator(
  type      = "DIAG",
  name      = "MBleed",
  short_txt = "Extracranial or unclassified major bleeding",
  code      = "DD629 DJ942 DN02 DR04 DR31 DR58"
)
# miall - myocardial infarction
add_indicator(
  type      = "DIAG",
  name      = "miall",
  short_txt = "myocardial infarction",
  code      = "DI21 DI23 DI24"
)

# mistr - myocardial infarction str version
add_indicator(
  type      = "DIAG",
  name      = "mistr",
  short_txt = "myocardial infarction str version",
  code      = "DI21"
)

# mitralrheu - rheumatic mitral valve disease
add_indicator(
  type      = "DIAG",
  name      = "mitralrheu",
  short_txt = "rheumatic mitral valve disease",
  code      = "DI05 DI080A DI081A DI083A"
)

# mitstenspec - mitral stenosis rheumatic and nonrheumatic
add_indicator(
  type      = "DIAG",
  name      = "mitstenspec",
  short_txt = "mitral stenosis rheumatic and nonrheumatic",
  code      = "DI050 DI052 DI342"
)

# Ocbleed - Intraocular bleeding 
add_indicator(
  type      = "DIAG",
  name      = "Ocbleed",
  short_txt = "Intraocular bleeding",
  code      = "DH052A DH313 DH356 DH431 DH450"
)


# obese25 - obesity (bmi = 25)
add_indicator(
  type      = "DIAG",
  name      = "obese25",
  short_txt = "obesity (bmi = 25)",
  code      = "DE65 DE66"
)

# obese30 - obesity (bmi = 30)
add_indicator(
  type      = "DIAG",
  name      = "obese30",
  short_txt = "obesity (bmi = 30)",
  code      = "DE660B DE660C DE660D DE660E DE660F DE660G DE660H"
)

# obeseall - obesity (inklusive følger af overvægt anden overvægt)
add_indicator(
  type      = "DIAG",
  name      = "obeseall",
  short_txt = "obesity (inklusiv foelger af overvaegt anden overvaegt)",
  code      = "DE65 DE66 DE67 DE68"
)

# padall - peripheral arterial disease
add_indicator(
  type      = "DIAG",
  name      = "padall",
  short_txt = "peripheral arterial disease",
  code      = "DI70 DI73 DI74"
)

# padstr - peripheral arterial ischemic disease
add_indicator(
  type      = "DIAG",
  name      = "padstr",
  short_txt = "peripheral arterial ischemic disease",
  code      = "DI702 DI739A DI739C DI74"
)

# padembo - peripheral arterial thromboemboli for s2 in cha2ds2vasc
add_indicator(
  type      = "DIAG",
  name      = "padembo",
  short_txt = "peripheral arterial thromboemboli for s2 in cha2ds2vasc",
  code      = "DI74"
)

# padvasc - peripheral vascular/ischemic disease and aortic plaque for part of vasc in cha2ds2vasc
add_indicator(
  type      = "DIAG",
  name      = "padvasc",
  short_txt = "peripheral vascular/ischemic disease and aortic plague for part of vasc in cha2ds2vasc",
  code      = "DI700 DI702 DI708 DI709 DI739"
)

# pneu - pneumonia
add_indicator(
  type      = "DIAG",
  name      = "pneu",
  short_txt = "pneumonia",
  code      = "DJ12 DJ13 DJ14 DJ15 DJ16 DJ17 DJ18"
)

# renalchronic - chronic kidney disease
add_indicator(
  type      = "DIAG",
  name      = "renalchronic",
  short_txt = "chronic kidney disease",
  code      = "DE102 DE112 DE142 DI120 DI131 DI132 DI150 DI151 DN03 DN04"
)

# renal - renal disease
add_indicator(
  type      = "DIAG",
  name      = "renal",
  short_txt = "renal disease",
  code      = "DI12 DI13 DN00 DN01 DN02 DN03 DN04 DN05 DN07 DN11 DN14 DN18 DN19 DQ61 DN17"
)

# Stroke
add_indicator(
  type      = "DIAG",
  name      = "istroke",
  short_txt = "Stroke",
  code      = "DI63 DI64",
  icd8     = "43300 43309 43409 43499 43601 43690"
)


# SE
add_indicator(
  type      = "DIAG",
  name      = "SE",
  short_txt = "systemic embolism",
  code      = "DI74",
  icd8     = "444"
) 

# TIA
add_indicator(
  type      = "DIAG",
  name      = "TIA",
  short_txt = "Transient ischemic disease",
  code      = "DG45",
  icd8     = "43509 43599"
) 

# vteall - venous thromboembolism (inclusive)
add_indicator(
  type      = "DIAG",
  name      = "vteall",
  short_txt = "venous thromboembolism (inclusive)",
  code      = "DH348E DH348F DI26 DI636 DI676 DI801 DI802 DI803 DI808 DI809 DI81 DI822 DI823 DI828 DI829 DO223 DO225 DO229 DO871 DO879 DO873 DO882 DT917C DT817D"
)

# vtestr - venous thromboembolism (exclusive)
add_indicator(
  type      = "DIAG",
  name      = "vtestr",
  short_txt = "venous thromboembolism (exclusive)",
  code      = "DI26 DI801 DI802 DI803 DI808 DI809"
)