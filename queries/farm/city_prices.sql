-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What a farm product costs in each city, for its latest week, in R$ per kg,
-- cheapest first. Data from Conab (non-profit use, credit Conab) and IBGE.

-- The product, in Portuguese, as ARROZ, FEIJAO, UREIA or OLEO DIESEL.
PARAM product STRING DEFAULT 'ARROZ';
-- retail, wholesale, paid by farmer or received by farmer.
PARAM level STRING DEFAULT 'retail';
-- The state, as its two letters; empty for all.
PARAM uf STRING DEFAULT 'SP';
-- How many lines to answer.
PARAM n INT DEFAULT 50;

SELECT m.municipality, p.uf, p.product, p.variety, p.week_start, p.brl_per_kg
FROM 's3://vent-data/serve/conab_prices_weekly.parquet' p
JOIN 's3://vent-data/serve/municipalities.parquet' m ON m.municipality_id = p.municipality_id
WHERE p.product LIKE strip_accents(upper($product)) || '%' AND p.level = lower($level) AND ($uf = '' OR p.uf = upper($uf))
QUALIFY row_number() OVER (PARTITION BY p.product_id, p.municipality_id ORDER BY p.week_start DESC, p.quote) = 1
ORDER BY p.brl_per_kg
LIMIT $n;
