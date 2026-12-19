/* master.sas                                                                         */
/* Klargør Rawdata til konvertering til parquet                                       */
/* SASdatafilerne i rawdata kopieres over i workdata til masterdata/data/sas/master   */
/* OPEN foreslår at man samler data der leveret opdelt i årsdatasæt. Dette kan være   */
/* hensigtsmæssigt for at gøre det nemt at tilgå data, men for meget store datasæt    */
/* kan det give meget lange svartider. De årsopdelte data er derfor i vid udstrækning */
/* fastholdt.                                                                         */
/* Flemming Skjøth, 10-12-2026                                                        */

options mprint merror spool dlcreatedir;
%global logdir create_log create_timelog;
/* Angiv projektnummer, tjek! */
%let Globalproject = 7xxxxx;
/* Kontroller sti, tjek!      */
%let Globalprojectpath    = e:/workdata/&globalproject;
%let GlobalprojectpathRaw = e:/rawdata/&globalproject;

/* Angiv hvor data skal placeres */
%let projectname            = masterdata; /* library in folder &globalprojectpath */
%let projectpath            = &globalprojectpath/&projectname;
/* Sikre at der er en folder til logfiler */
%let logdir                 = &projectpath/log;
libname log  "&logdir";  libname log clear; /* trick til at lave en folder */

/* Placering af data leveret fra DS, tjek!       */
libname  rawdata  "&globalprojectpathraw/grunddata"  ;
/* Placering af data leveret fra eksterne, tjek! */
libname extdata "&globalprojectpathraw/eksterne data" ;
libname extdata2 "&globalprojectpathraw/eksterne data/SDS_202412" ;
/* Placering af folder med studiepopulation, tjek! */
libname popdata "&globalprojectpathraw/population" ;

/* Placering af tilrettede data */
libname master "&projectpath/data/SAS/Master";

/* danne logfiler ? (god ide) */
%let create_log     = TRUE;
%let create_timelog = TRUE;
%let TEST           = FALSE; /* Ved testgennemløb sæt TRUE, ellers FALSE */
                            /* testgennemløb indlæser max 10000 rækker  */
							/* og placerer data i WORK                  */
							/* Dette dækker trin 1-4                    */
                            /* create_log kan evt sættes til FALSE      */


/* I de inkluderede filer er makroer som ikke bør skulle ændres    */
/* med i makrokaldene nederst skal datasæt- og evt variabelnavne,  */
/* og årstal kontrolleres.                                         */
/* Nogle af programmerne indlæser komplette datasæt og er derfor   */
/* meget tidskrævende.                                             */

/* Lav en rapport over de leverede tabeller som kan tjekkes op mod indstillingen */
%END_LOG;
%include "&projectpath/code/0-TestIndholdiRaw.sas";

/* LPR3 tabeller leveres i meget store enkelttabeller, hvilket er ressource krævende, derfor opslittes de i årstabeller */
%include "&projectpath/code/1-DanAarstabeller.sas";

%checklog(log=&logdir);



