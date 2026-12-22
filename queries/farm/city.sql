-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What a Brazilian city grows and raises in a year: each crop's area, output, yield
-- and value, its herds, and its milk, eggs, honey and wool, worth the most first. Coffee
-- has its total and its two kinds, and pigs and chickens a total and a part: do not add
-- those up. IBGE (PAM and PPM), since 1974; values since 1994, in reais of the year.

-- The city's IBGE code, from cities/search.
PARAM municipality_id INT DEFAULT 5107925;
-- The year; 0 for the latest.
PARAM year INT DEFAULT 0;

LET y = CASE WHEN $year = 0 THEN CAST(strftime(current_date - INTERVAL 9 MONTH, '%Y') AS INT) - 1 ELSE $year END;

SELECT year, municipality, uf, kind, product, planted_ha, harvested_ha, quantity, unit, yield_kg_ha, value_brl
FROM 's3://vent-data/serve/farm_city/${y}.parquet'
WHERE municipality_id = $municipality_id
ORDER BY value_brl DESC NULLS LAST, kind, quantity DESC;
