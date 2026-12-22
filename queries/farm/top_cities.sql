-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The Brazilian cities that grow or raise the most of a product in a year, with their
-- share of the country's. IBGE (PAM and PPM), since 1974.

-- Words the product's name starts with, in Portuguese, as Soja, Milho, Bovino, Leite,
-- Café (em grão) Total or Suíno - total, accents and case aside.
PARAM product STRING DEFAULT 'Soja';
-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';
-- The year; 0 for the latest.
PARAM year INT DEFAULT 0;
-- How many cities to answer.
PARAM n INT DEFAULT 20;

LET y = CASE WHEN $year = 0 THEN CAST(strftime(current_date - INTERVAL 9 MONTH, '%Y') AS INT) - 1 ELSE $year END;

WITH a AS (
  SELECT *, sum(quantity) OVER (PARTITION BY product_id) AS brazil, min(length(product)) OVER () AS shortest
  FROM 's3://vent-data/serve/farm_city/${y}.parquet'
  WHERE upper(strip_accents(product)) LIKE upper(strip_accents($product)) || '%'
)
SELECT year, municipality_id, municipality, uf, product, quantity, unit, round(100 * quantity / brazil, 2) AS share_pct, harvested_ha, yield_kg_ha, value_brl
FROM a
WHERE length(product) = shortest AND ($uf = '' OR uf = upper($uf)) AND quantity > 0
ORDER BY quantity DESC
LIMIT $n;
