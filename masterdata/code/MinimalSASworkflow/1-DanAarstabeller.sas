/* Dan årsopdelte datasæt til erstatning af store enkelt filer */
/* Se eksempler efter makrodefinitionen */

%macro danaarstab(tab /* datafil */,
       var            /* datovariabel til opdeling, eller nøglevariabel til primtab */,
       primtab=       /* opt: primær tabel */,
       startyr=2018   /* opt: Årstal for første dannede datafil */,
       lib=rawdata    /* opt: libname for grunddata */,
       outlib=master  /* opt: liname for dannede data */,
       dropview=TRUE  /* opt: fjerne evt views til grunddata */,
       postfix=       /* opt: tilføjet label på filer */,
       where=         /* opt: restriktion */
       );

%start_log(&logdir,1-DanAarstabeller&tab&postfix);
%start_timer(masterdata);
	
%local yr endyr tab2 ds_names;
	
%LET tab=%UPCASE(&tab);
%let tab2=&tab;
%if %length(&tab2._xxxx&postfix)>32 %then %let tab2=%substr(&tab2,1,32-%length(_xxxx&postfix));
%LET primtab=%UPCASE(&primtab);
	
%IF %UPCASE(&test)=TRUE %THEN %LET lib=WORK;
%let endyr=%sysfunc(date(),year4.);
%LET ds_names=;
	
%if not %sysfunc(exist(&lib..&tab)) and not %sysfunc(exist(&lib..&tab,"VIEW")) %then %put ERROR: the file &lib..&tab does not exist;
%else %do;
    proc sql noprint inobs=&sqlmax;
	%if &primtab eq %then %do;
		select upcase(informat), upcase(format) into :varinformat, :varformat
		from dictionary.columns
		where 	upcase(libname) = upcase("&lib") and
		 		upcase(memname) = upcase("&tab") and
		 		upcase(name) 	= upcase("&var");
	%end;
    create table work.&tab as 
	    select * from &lib..&tab;
	    %DO yr=&startyr %to &endyr;
		%if &primtab ne and not %sysfunc(exist(&lib..&primtab._&yr)) %then %put ERROR: the file &lib..&primtab._&yr does not exist;
		%else %if &primtab eq and %index(&varinformat,DATE)=0 and %index(&varformat,DATE)=0 %then %put ERROR: the variable &var is not date or datetime;
		%else %do;
		  create table &lib..&tab2._&yr.&postfix as
		        select * 
		        from work.&tab a
			where 
			%IF &primtab eq %then %do;
				%if %index(&varinformat,DATETIME)>0 or %index(&varformat,DATETIME)>0 or 
				    %index(&varinformat,DT)>0 or %index(&varformat,DT)>0 %then year(datepart(a.&var));
				%else year(a.&var);	
				%IF &yr=&startyr %THEN between 1960 and &yr; %else = &yr;
			%END;
			%ELSE %do;
			       a.&var in (select distinct &var from &lib..&primtab._&yr)
			%END;
			%if &where ne %then and &where;
			;
		%end;
	   %end;
	   drop table work.&tab;
	   %IF &dropview=TRUE and %sysfunc(exist(&lib..&tab,"VIEW")) %THEN drop view &lib..&tab;;
	quit;
%END;
 %END_TIMER(masterdata, text=Measure time for danaarstabeller);
 %end_log;
%MEND;

/* Anvendelse : */
%let sqlmax=max;
/* Konverter primær tabel først */
%danaarstab(lpr_a_kontakt2022,     starttid);
%danaarstab(lpr_a_diagnose2022,    kontakt_id, primtab=lpr_a_kontakt2022);

/* Kontaktprocedureregistrering opdeles efter operation og anden procedure */
%danaarstab(lpr_a_procregistrering2022,kontakt_id, primtab=lpr_a_kontakt2022, postfix=kontopr,
                where=(substr(proc,1,1) eq 'K' or substr(prockode_parent,1,1) eq 'K'));
%danaarstab(lpr_a_procregistrering2022,kontakt_id, primtab=lpr_a_kontakt2022, postfix=kontube,
                where=(substr(proc,1,1) ne 'K' and substr(prockode_parent,1,1) ne 'K'));
%danaarstab(lpr_a_resultater2022,      kontakt_id, primtab=lpr_a_kontakt2022, postfix=kont);

/* Forløbsprocedureregistrering opdeles efter operation og anden procedure */
%danaarstab(lpr_a_forloeb2022,forl_starttidspunkt);
%danaarstab(lpr_a_procregistrering2022,forloeb_id, primtab=lpr_a_forloeb2022, postfix=forlopr,
                where=(substr(proc,1,1) eq 'K' or substr(prockode_parent,1,1) eq 'K'));
%danaarstab(lpr_a_procregistrering2022,forloeb_id, primtab=lpr_a_forloeb2022, postfix=forlube,
		where=(substr(proc,1,1) ne 'K' and substr(prockode_parent,1,1) ne 'K'));
%danaarstab(lpr_a_resultater2022,      forloeb_id, primtab=lpr_a_forloeb2022, postfix=forl);
%danaarstab(lpr_a_forloebsmarkoer2022, forloeb_id, primtab=lpr_a_forloeb2022);

/* Laboratoriedata */
%danaarstab(lab_dm_forsker,      samplingdate, startyr=2008);

/* Sygehusmedicin */
%danaarstab(indberetningmedpris, adm,          startyr=2018);

