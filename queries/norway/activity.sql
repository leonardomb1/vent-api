-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What people work with in a Norwegian municipality, or in all Norway: workplaces
-- and staff by activity, most staff first. A workplace counts its paid employees,
-- known from five up. Data from Brønnøysundregistrene (NLOD).

-- A municipality's name, as STAVANGER; empty for all Norway.
PARAM municipality STRING DEFAULT 'STAVANGER';
-- How many digits of the activity's code: 2 for broad groups, 5 for the finest.
PARAM digits INT DEFAULT 5;
-- How many activities to answer.
PARAM n INT DEFAULT 25;

SELECT substr(activity_code, 1, CASE WHEN $digits <= 2 THEN 2 ELSE $digits + 1 END) AS activity_code, max(activity) AS example, count(*) AS workplaces, sum(employees) AS employees
FROM 's3://vent-data/serve/norway_workplaces.parquet'
WHERE activity_code IS NOT NULL AND ($municipality = '' OR municipality = upper($municipality))
GROUP BY substr(activity_code, 1, CASE WHEN $digits <= 2 THEN 2 ELSE $digits + 1 END)
ORDER BY employees DESC NULLS LAST
LIMIT $n;
