# ============================================================================
# 03_setup.R: analysevalg (svarer til globals.do i Stata-skabelonen)
# Alle navne herunder er eksempler - erstat med studiets egne.
# ============================================================================

inclstart <- as.Date("2013-01-01")
inclend   <- as.Date("2022-12-20")
studyend  <- as.Date("2022-12-20")

analysis_setup(
  index    = "idate",               # Stata: $index
  exposure = "trt",                 # Stata: $BGRP - grupperingsvariabel, gerne factor med pæne niveauer
  ref      = "Standard",            # Stata: $Ref
  fup      = c(1, 2.5, 5),          # Stata: $FUP - opfølgningstider i år
  scale    = 365.25,
  per      = 100,                   # rater pr. 100 personår
  weights  = NULL,                  # Stata: $weight - fx "ipw" efter propensity-sektionen
  outdir   = out_dir,
  store    = file.path(data_dir, "results.rds")   # Stata: rates.dta, cox.dta ...
)

# Endepunkter: navn = datovariabel(er) for hændelsen; "death" = død indgår
# (Stata: $ENDP, $ENDPd og $ENDPall)
endpoints <- list(
  stroke      = "strokeBstartAFidate",
  bleed       = "bleedBstartAFidate",
  death       = "death"
)
endp   <- c("stroke", "bleed")      # endepunkter med død som konkurrerende hændelse (Stata: $ENDP)
endp_d <- c("death")                # dødsendepunkter (Stata: $ENDPd)

# Tabel 1 (Stata: $BVARd / $BVARm). Typen gættes ud fra data; ellers
# ":mean", ":median", ":bin" eller ":cat" efter navnet.
diag_list <- c("hf", "diabetes")              # som i 00_config.R (supplemental)
medi_list <- c("ace", "loop")
tab1_diag <- c("sex", "ageidate:mean", "ageidate:median", "age65", paste0(diag_list, "Bidate"))
tab1_medi <- paste0(medi_list, "base365to0")

# Justering i Cox-modeller (Stata: $ADJ) og propensity-model (Stata: $PVAR)
adjust <- c("ageidate", "sex", paste0(diag_list, "Bidate"))
pvar   <- adjust
