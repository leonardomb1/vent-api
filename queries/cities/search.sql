-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Finds Brazilian cities by name: each one's IBGE code (the municipality_id
-- other endpoints take), state, region and latest population.

-- Words in the city's name, accents and case aside.
PARAM q STRING;
-- How many cities to answer.
PARAM n INT DEFAULT 20;

WITH people AS (
  SELECT municipality_id, arg_max(population, year) AS population FROM 's3://vent-data/serve/municipal_economy.parquet' WHERE population IS NOT NULL GROUP BY 1
)
SELECT m.municipality_id, m.municipality, m.uf, m.region, p.population
FROM 's3://vent-data/serve/municipalities.parquet' m
LEFT JOIN people p ON p.municipality_id = m.municipality_id
WHERE upper(strip_accents(m.municipality)) LIKE '%' || upper(strip_accents($q)) || '%'
ORDER BY p.population DESC
LIMIT $n;
