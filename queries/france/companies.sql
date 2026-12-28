-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Finds French companies, associations and public bodies by name, those with most
-- staff first. For one by its number use france/company. Data from INSEE (Sirene,
-- Licence Ouverte), once a month.

-- Words in the name.
PARAM q STRING DEFAULT 'airbus';
-- The start of an activity code (NAF): 62.01 programming, 10.71 bakeries.
PARAM activity STRING DEFAULT '';
-- Closed ones too.
PARAM closed BOOL DEFAULT false;
-- How many to answer.
PARAM n INT DEFAULT 20;

WITH c AS (
  SELECT siren, name, short_name, activity_code, size_class, employees_min, created, open, closed
  FROM 's3://vent-data/serve/france_companies.parquet'
  WHERE NOT sole_trader AND upper(name) LIKE '%' || replace(upper(trim($q)), ' ', '%') || '%' AND ($activity = '' OR activity_code LIKE $activity || '%') AND (open OR $closed)
  ORDER BY employees_min DESC NULLS LAST, name
  LIMIT $n
)
SELECT c.siren, c.name, c.short_name, c.activity_code, a.name AS activity, c.size_class, c.employees_min, c.created, c.open, c.closed
FROM c LEFT JOIN 's3://vent-data/serve/nace_activities.parquet' a ON a.version = 2008 AND a.code = substr(c.activity_code, 1, 5)
ORDER BY c.employees_min DESC NULLS LAST, c.name;
