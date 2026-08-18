/* Adapted from RCap_API_Exporter.sas (RMPDC-BDM/SAS2REDCap), inside
   %REDCapToSAS. The DATA steps below are copied verbatim from the block
   that turns a REDCap metadata (data dictionary) export into format-ready
   start/label pairs for radio, checkbox and dropdown fields -- the piece
   %REDCapToSAS runs right after pulling metadata via the API, before it
   ever calls proc format. It is pure DATA step logic, so it is testable
   standalone against a small mock metadata dataset shaped the way a
   REDCap metadata export would be after %export_content(metadata,...)
   and the CSV import in the original file.

   The metadata below (field names, forms, choice labels) is entirely
   invented for this test -- it is not data from any REDCap project. */

data metadata;
	length field_name $100 form_name $250 field_type $250 field_label $2500
	       select_choices_or_calculations $5000;
	infile datalines dsd dlm='~' truncover;
	input field_name $ form_name $ field_type $ field_label $ select_choices_or_calculations $;
	order+1;
	datalines;
enroll_site~demographics~radio~Enrollment Site~1, Site A | 2, Site B | 3, Site C
consent_type~demographics~checkbox~Consent Type~1, Written | 2, Verbal | 3, Electronic
visit_status~followup~dropdown~Visit Status~1, Scheduled | 2, Completed | 3, Missed
age_group~demographics~radio~Age Group~1, Under 18 | 2, 18 to 64 | 3, 65 plus
;
run;

*What is the max number of selections within the data dictionary? I need to count the '|' values;
data pipe_count;
	set metadata;
	pipe_numb = countc(select_choices_or_calculations, '|');
run;
proc means data=pipe_count noprint;
	var pipe_numb;
	output out=pipe_numb_max(drop=_:) max=maxpipe;
run;

data _null_;
	set pipe_numb_max;
	call symputx('maxpipe', maxpipe+1);
run; %put &maxpipe.;

*Split out the metadata checkbox selections (array within array here);
data metadata_splitout;
	set metadata;
	length field1 - field&maxpipe. formata1 - formata&maxpipe. formatb1 - formatb&maxpipe. $500.;
	array x{*} $ field1 - field&maxpipe.;
	array y{*} $ formata1 - formata&maxpipe.;
	array z{*} $ formatb1 - formatb&maxpipe.;

	if field_type in('radio', 'checkbox', 'dropdown') then
		do i = 1 to &maxpipe.;
			x(i) = scan(select_choices_or_calculations, i, '|');

			y(i) = scan(x(i), 1, ',');
			z(i) = strip(tranwrd(x(i), scan(x(i), 1, ',')||',', ''));
		end;

	drop i;
run;

data formatted_fields;
	set metadata_splitout;
	array start_a{*} formata1 - formata&maxpipe.;
	array label_a{*} formatb1 - formatb&maxpipe.;
	do i = 1 to &maxpipe.;
		start = strip(start_a(i));
		label = strip(label_a(i));
		if missing(start) then delete;
		if field_type = 'checkbox' then chbox_order = i;

		output;
	end;
	keep order field_name field_type field_label form_name start label chbox_order;
run;

proc sort data=formatted_fields;
	by field_name start;
run;

proc print data=formatted_fields noobs label;
	title "formatted_fields -- REDCap choice metadata exploded into format-ready start/label pairs";
run;
