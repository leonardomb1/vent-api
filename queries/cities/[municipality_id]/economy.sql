-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One Brazilian city's economy by year, from 2002: population, GDP, GDP a
-- person, and the value added by farming, industry, services and government, in
-- reais of each year (IBGE). GDP comes out about two years after the year.

-- The city's IBGE code, 7 digits (cities/search finds it).
PARAM municipality_id INT;
-- The first year.
PARAM from_year INT DEFAULT 2010;

SELECT year, municipality, uf, population, population_source, gdp_brl, gdp_per_capita_brl, farming_brl, industry_brl, services_brl, government_brl, taxes_brl
FROM 's3://vent-data/serve/municipal_economy.parquet'
WHERE municipality_id = $municipality_id AND year >= $from_year
ORDER BY year DESC;
