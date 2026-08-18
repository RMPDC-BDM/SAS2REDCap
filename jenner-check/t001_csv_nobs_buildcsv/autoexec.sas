/* cap input rows for the captured run */
options obs=100;

/* the original macro creates this directory itself via 'options dlcreatedir;'
   and a libname pointed at &dir.\API_IMPORT_CSV -- replicate that locally
   so the relative paths in script.sas resolve. */
options dlcreatedir;
libname _mk "./API_IMPORT_CSV";
options nodlcreatedir;
