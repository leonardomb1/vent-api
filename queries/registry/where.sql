-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Which Brazilian cities have most businesses of one activity, sole traders and
-- companies together: active ones, those per 10,000 people, and those opened and
-- closed over the last 12 months.

-- The activity's CNAE code, 7 digits, or its first digits for a wider group, such as 56 for food service.
PARAM activity_code STRING;
-- The state, as its two letters; '' for any.
PARAM uf STRING DEFAULT '';
-- Cities of at least this many people.
PARAM min_population INT DEFAULT 0;
-- How many cities to answer.
PARAM n INT DEFAULT 20;

WITH people AS (
  SELECT municipality_id, arg_max(population, year) AS population FROM 's3://vent-data/serve/municipal_economy.parquet' WHERE population IS NOT NULL GROUP BY 1
)
SELECT a.municipality_id, a.municipality, a.uf, p.population, sum(a.active) AS active,
       round(10000.0 * sum(a.active) / p.population, 1) AS active_per_10k_people,
       sum(a.opened_12m) AS opened_12m, sum(a.closed_12m) AS closed_12m
FROM 's3://vent-data/serve/cnpj_activity.parquet' a
JOIN people p ON p.municipality_id = a.municipality_id
WHERE starts_with(a.activity_code, $activity_code) AND ($uf = '' OR a.uf = upper($uf)) AND p.population >= $min_population
GROUP BY a.municipality_id, a.municipality, a.uf, p.population
ORDER BY active DESC, a.municipality_id
LIMIT $n;
