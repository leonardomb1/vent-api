-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Norway's oil and gas year by year since 1971, all fields or one: oil, NGL and
-- condensate in millions of m3, gas in billions, and all as oil equivalents. The
-- year under way has only the months published. Data from the Norwegian Offshore
-- Directorate (NLOD).

-- A field's name, as TROLL; empty for all.
PARAM field STRING DEFAULT '';
-- How many years to answer, newest first.
PARAM n INT DEFAULT 20;

SELECT year(month) AS year, sum(oil_million_m3) AS oil_million_m3, sum(gas_billion_m3) AS gas_billion_m3, sum(ngl_million_m3 + condensate_million_m3) AS ngl_condensate_million_m3,
       sum(oil_equivalent_million_m3) AS oil_equivalent_million_m3, count(DISTINCT field) AS fields, count(DISTINCT month) AS months
FROM 's3://vent-data/serve/norway_oil_production.parquet'
WHERE $field = '' OR field = upper($field)
GROUP BY year(month)
ORDER BY year DESC
LIMIT $n;
