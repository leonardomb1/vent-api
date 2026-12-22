-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What people die of in Brazil or a state in a year, most deaths first:
-- cause by ICD-10 code with its name in Portuguese, deaths, share of all, and deaths
-- per 100,000 people. By where the person lived. The latest year or two are
-- preliminary: last_month says how far the year goes. DATASUS (SIM).

-- The year, from 1996.
PARAM year INT DEFAULT 2024;
-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';
-- How many causes to answer.
PARAM n INT DEFAULT 20;

WITH d AS (
  SELECT cause_code, sum(deaths) AS deaths FROM 's3://vent-data/serve/deaths_state/${year}.parquet'
  WHERE $uf = '' OR uf = upper($uf)
  GROUP BY cause_code
),
t AS (SELECT sum(deaths) AS total FROM d),
reach AS (SELECT max(month) AS last_month FROM 's3://vent-data/serve/deaths_state/${year}.parquet'),
p AS (
  SELECT sum(people) AS people FROM 's3://vent-data/serve/population_ages.parquet'
  WHERE year = $year AND ($uf = '' OR uf = upper($uf))
)
SELECT d.cause_code, c.name AS cause, d.deaths, round(100.0 * d.deaths / t.total, 2) AS share_pct,
       round(100000.0 * d.deaths / p.people, 1) AS per_100k, reach.last_month
FROM d CROSS JOIN t CROSS JOIN p CROSS JOIN reach
LEFT JOIN 's3://vent-data/serve/disease_codes.parquet' c ON c.code = d.cause_code
ORDER BY d.deaths DESC, d.cause_code
LIMIT $n;
