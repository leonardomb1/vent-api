-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- How many formal jobs there are on 31 December of each year in Brazil, a state or a
-- city, civil servants included, and how many employers. A jump about 2019 to 2022 may
-- come of employers' move to another way of declaring. Labour ministry (RAIS), since 2006.

-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';
-- The city's IBGE code, from cities/search; 0 for the whole state or country.
PARAM municipality_id INT DEFAULT 0;
-- One section of the economy, as its letter from jobs/sectors; empty for all.
PARAM section STRING DEFAULT '';

SELECT year, sum(jobs) AS jobs, sum(employers) AS employers, sum(government_jobs) AS government_jobs, sum(statutory_jobs) AS statutory_jobs
FROM 's3://vent-data/serve/jobs_stock_city.parquet'
WHERE ($municipality_id = 0 OR municipality_id = $municipality_id) AND ($uf = '' OR $municipality_id <> 0 OR uf = upper($uf)) AND ($section = '' OR section = upper($section))
GROUP BY year
ORDER BY year DESC;
