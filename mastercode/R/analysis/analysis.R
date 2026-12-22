# ============================================================================
# DST Workflow - analysis.R
# Loads the analysis functions (the R counterpart of the Stata ado folder).
# One file per user function; internal helpers in utilities_analysis.R.
# Help: mastercode/R/help/<function>.md
#
#   analysis_setup()                        study settings (Stata: globals.do)
#   gen_endpoints()                         <e>EndDate / <e>Status (genEndpoint)
#   flowchart(), flow_table()               exclusions (genFlowline)
#   table1()                                baseline table (table1)
#   gen_rates()                             incidence rates (genRates)
#   gen_cuminc(), plot_cuminc()             cumulative incidence (genCuminc, plotCuminc)
#   gen_hr()                                Cox regression (genHR)
#   gen_risk()                              absolute risks, RD/RR via pseudo-values (genPV, genGLM)
#   gen_ipw(), plot_ps()                    propensity score weights (PropenLogistic)
#   forest_plot()                           forest plot (forestplot)
#   report()                                formatted tables with masking (report*)
#   store_results(), read_results()         result database (store*)
#   export_results()                        masked download file
#
# Packages: dplyr, tibble, rlang, survival, ggplot2, knitr (tables), prodlim
# and sandwich (gen_risk), patchwork (risk tables under plots), openxlsx or
# writexl (export_results), rmarkdown (report template).
# ============================================================================

# analysismacropath (path of this folder, ending in "/") can be set before
# analysis.R is sourced, e.g. in the study template's 03_analysis.R; else it is
# found next to the functions folder (localmacropath) or the default below.
if (!exists("analysismacropath"))
  analysismacropath <- if (exists("localmacropath")) paste0(localmacropath, "../analysis/") else
    "C:/Users/hes8na/OneDrive - Region Syddanmark/Dokumenter/GitHub/DSTWorkflow/mastercode/R/analysis/"

for (f in c("utilities_analysis.R", "analysis_setup.R", "gen_endpoints.R", "flowchart.R", "table1.R",
            "gen_rates.R", "gen_cuminc.R", "plot_cuminc.R", "gen_hr.R", "gen_risk.R", "gen_ipw.R", "forest_plot.R",
            "report.R", "store_results.R", "export_results.R"))
  source(paste0(analysismacropath, f), encoding = "UTF-8")
rm(f)
