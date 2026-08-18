/* Adapted from REDCap_API_Importer_CSV.sas (RMPDC-BDM/SAS2REDCap).
   nobs and buildcsv are copied verbatim -- this is the part of CSVIMPORT
   that turns a "REDCap ready" dataset into a set of balanced CSV chunks
   (one proc export per chunk, split by observation count) before each
   chunk is POSTed to the REDCap API. It runs entirely in the data step /
   macro processor -- no proc http call -- so it's testable standalone
   against a small mock dataset shaped like the data= the macro expects. */

*-------------------------------------------------------------------------------
* MACRO: Store number of observations within the master dataset
*-------------------------------------------------------------------------------;
%macro nobs(ds);
	%global nobs;
	 %let dsid=%sysfunc(open(&ds.,in));
	 %let nobs=%sysfunc(attrn(&dsid,nobs));
	 %let rc=%sysfunc(close(&dsid));
%mend;

*-------------------------------------------------------------------------------
* Build CSV files separately
*-------------------------------------------------------------------------------;
%macro buildcsv (data=, records=);
	%let k = 0;
	%do i = 1 %TO &nobs. %by &records. ;
			%let k = %eval(&k+1);
					proc export data=&data (firstobs=&i obs=%eval(&i. +&records. -1))
						outfile = "./API_IMPORT_CSV/temp_in%eval(&i.-1).csv"
					dbms = csv replace;
			run;
	%end;
%mend buildcsv;

/* Mock "REDCap ready" dataset -- same shape CSVIMPORT expects for data=. */
data mydata;
	length subjid $10 site $4 sex $1 dx $40;
	input subjid $ site $ age sex $ dx $40.;
	datalines;
S00001 S01 45 M Acute_salicylate_overdose
S00002 S01 62 F Chronic_acetaminophen_toxicity
S00003 S02 29 M Unknown_ingestion
S00004 S02 71 F Envenomation
S00005 S03 38 M Carbon_monoxide_exposure
S00006 S03 54 F Polypharmacy_overdose
;
run;

%nobs(mydata);
%put NOTE: mydata has &nobs. observations;

/* Split into balanced 2-record chunks, the same way CSVIMPORT calls
   %buildcsv once %calc_CSV has decided how many observations belong
   in each API chunk. */
%buildcsv(data=mydata, records=2);

data _null_;
	infile "./API_IMPORT_CSV/temp_in0.csv"; input; put _infile_;
run;
data _null_;
	infile "./API_IMPORT_CSV/temp_in2.csv"; input; put _infile_;
run;
data _null_;
	infile "./API_IMPORT_CSV/temp_in4.csv"; input; put _infile_;
run;
