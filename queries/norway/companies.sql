-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Finds Norwegian companies, associations and public bodies by name, activity or
-- place, those with most staff first. For one by its number use norway/company. Data
-- from Brønnøysundregistrene (NLOD).

-- Words in the name; empty for any.
PARAM q STRING DEFAULT 'laks';
-- The start of an activity code (Norway's SN, as NACE): 03 fishing, 62 software.
PARAM activity STRING DEFAULT '';
-- A municipality's name, as BERGEN; empty for all.
PARAM municipality STRING DEFAULT '';
-- Only those with at least this many employees.
PARAM min_employees INT DEFAULT 0;
-- How many to answer.
PARAM n INT DEFAULT 20;

SELECT org_number, name, form, activity_code, activity, employees, municipality, founded, bankrupt, closing, website
FROM 's3://vent-data/serve/norway_companies.parquet'
WHERE ($q = '' OR upper(name) LIKE '%' || replace(upper(trim($q)), ' ', '%') || '%') AND ($activity = '' OR activity_code LIKE $activity || '%')
  AND ($municipality = '' OR municipality = upper($municipality)) AND COALESCE(employees, 0) >= $min_employees
ORDER BY employees DESC NULLS LAST, name
LIMIT $n;
