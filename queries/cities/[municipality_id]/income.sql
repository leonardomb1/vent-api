-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What a city of São Paulo state takes in, month by month: each tax and transfer,
-- largest first. ISS, the tax on services, and ITBI, on property sales, show how
-- business and real estate go. Moves between the city's own bodies are left out.
-- All cities but the capital, since 2008. Data from the state audit court (TCE-SP).

-- The city's IBGE code, 7 digits (cities/search finds it); 3520509 is Indaiatuba.
PARAM municipality_id INT;
-- Words in the income's name, in Portuguese: issqn (services), inter vivos (ITBI),
-- predial (IPTU), icms, ipva; '' for any.
PARAM q STRING DEFAULT '';
-- The year.
PARAM year INT DEFAULT 2026;
-- How many rows to answer.
PARAM n INT DEFAULT 100;

SELECT month, subcategory, source, item, sum(brl) AS brl
FROM 's3://vent-data/serve/sp_city_income/${year}.parquet'
WHERE municipality_id = $municipality_id AND NOT between_bodies AND upper(strip_accents(item)) LIKE '%' || upper(strip_accents($q)) || '%'
GROUP BY month, subcategory, source, item
ORDER BY month DESC, brl DESC
LIMIT $n;
