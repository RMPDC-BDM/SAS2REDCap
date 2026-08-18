/* Adapted from REDCap_API_Importer_XML.sas (RMPDC-BDM/SAS2REDCap) -- the
   %split macro is copied verbatim. It is credited in the original file to
   a SUGI27 paper (http://www2.sas.com/proceedings/sugi27/p083-27.pdf) and
   is the piece of %XMLIMPORT that divides a large "REDCap ready" dataset
   into &datanumb. balanced chunks (so each XML POST to the REDCap API
   stays under the configured filesize limit). It is pure DATA step logic
   -- no proc http involved -- so it's testable standalone against a small
   mock dataset shaped like the data= the macro expects. */

*-------------------------------------------------------------------------------
* MACRO: Split the datasets up according to the resolved datanumb value from %calc
*			SPLIT MACRO FROM: http://www2.sas.com/proceedings/sugi27/p083-27.pdf
*-------------------------------------------------------------------------------;
%macro split(ndsn=&datanumb., data=);
	data %do i = 1 %to &ndsn.; dsn&i. %end; ;
		retain x;
		set &data nobs=nobs;
		if _N_ = 1 then
			do;
				if mod(nobs,&ndsn.) eq 0
					then x=int(nobs/&ndsn.);
				else x=int(nobs/&ndsn.)+1;
			end;
		if _N_ le x then output dsn1;
			%do i = 2 %to &ndsn.;
				else if _N_ le (&i.*x)
				then output dsn&i.;
			%end;
		drop x;
	run;
%mend split;

/* Mock "REDCap ready" dataset -- same shape XMLIMPORT expects for data=. */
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
S00007 S04 19 M Household_chemical_exposure
S00008 S04 66 F Opioid_overdose
S00009 S05 33 M Pesticide_exposure
;
run;

/* Same call shape %XMLIMPORT uses internally: %split(data=&data); after
   %calc has resolved &datanumb. -- here we fix datanumb=3 the way %calc
   would for a dataset just over the configured filesize threshold. */
%let datanumb = 3;
%split(data=mydata);

proc print data=dsn1 noobs label;
	title "dsn1 -- first balanced chunk from split(data=mydata)";
run;
proc print data=dsn2 noobs label;
	title "dsn2 -- second balanced chunk";
run;
proc print data=dsn3 noobs label;
	title "dsn3 -- third balanced chunk";
run;
