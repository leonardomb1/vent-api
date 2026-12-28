-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What people do for a living in a French commune, a department or all France: open
-- places of business by activity, how many are sole traders, how many have staff
-- and how many opened in the last twelve months. Data from INSEE (Sirene).

-- A commune's name in capitals, as BORDEAUX; empty for all.
PARAM commune STRING DEFAULT 'BORDEAUX';
-- A department's number, as 33 or 2A; empty for all. Many communes share a name.
PARAM department STRING DEFAULT '33';
-- The start of an activity code (NAF), as 56 for restaurants; empty for all.
PARAM activity STRING DEFAULT '';
-- How many activities to answer.
PARAM n INT DEFAULT 25;

WITH g AS (
  SELECT substr(activity_code, 1, 5) AS code, count(*) AS places, sum(CASE WHEN sole_trader THEN 1 ELSE 0 END) AS sole_traders, sum(CASE WHEN employees_min > 0 THEN 1 ELSE 0 END) AS with_staff,
         sum(CASE WHEN created >= as_of - INTERVAL 12 MONTH THEN 1 ELSE 0 END) AS opened_last_year
  FROM 's3://vent-data/serve/france_establishments.parquet'
  WHERE ($department = '' OR department = upper($department)) AND ($commune = '' OR commune = upper($commune)) AND ($activity = '' OR activity_code LIKE $activity || '%') AND activity_code IS NOT NULL
  GROUP BY substr(activity_code, 1, 5)
)
SELECT g.code AS activity_code, a.name AS activity, g.places, g.sole_traders, g.with_staff, g.opened_last_year
FROM g LEFT JOIN 's3://vent-data/serve/nace_activities.parquet' a ON a.version = 2008 AND a.code = g.code
ORDER BY g.places DESC
LIMIT $n;
