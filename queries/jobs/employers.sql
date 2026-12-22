-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What people work at in Brazil, a state or a city: its activities with the most
-- formal jobs on 31 December of a year, how many employers each has, and its share of
-- the place's jobs. Names are in Portuguese (CNAE). Labour ministry (RAIS), since 2006.

-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';
-- The city's IBGE code, from cities/search; 0 for the whole state or country.
PARAM municipality_id INT DEFAULT 0;
-- The year; 0 for the latest.
PARAM year INT DEFAULT 0;
-- How many activities to answer.
PARAM n INT DEFAULT 30;

LET y = (SELECT CASE WHEN $year = 0 THEN max(year) ELSE $year END FROM 's3://vent-data/serve/jobs_stock_city.parquet');

WITH a AS (
  SELECT activity_code, activity, sector, sum(jobs) AS jobs, sum(employers) AS employers
  FROM 's3://vent-data/serve/jobs_stock/'
  WHERE year = $y AND ($municipality_id = 0 OR municipality_id = $municipality_id) AND ($uf = '' OR $municipality_id <> 0 OR uf = upper($uf))
  GROUP BY activity_code, activity, sector
)
SELECT $y AS year, activity_code, activity, sector, jobs, employers, CAST(round(100.0 * jobs / sum(jobs) OVER (), 2) AS DOUBLE) AS share_pct
FROM a
ORDER BY jobs DESC
LIMIT $n;
