-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What a farm product costs in Brazil, by state and month, in R$ per kg: received
-- or paid by the farmer, wholesale or retail. Conab prices each package it
-- follows, so a product may have several lines, told apart by `variety`. About
-- one year back for now; it grows from here. Data from Conab (non-profit use,
-- credit Conab).

-- The product, in Portuguese, as SOJA, MILHO, BOI, CAFE or ARROZ.
PARAM product STRING DEFAULT 'SOJA';
-- received by farmer, paid by farmer, wholesale or retail.
PARAM level STRING DEFAULT 'received by farmer';
-- The state, as its two letters; empty for all.
PARAM uf STRING DEFAULT '';
-- How many months back.
PARAM months INT DEFAULT 3;

SELECT month, uf, product, variety, brl_per_kg, CAST(round(brl_per_kg * 60, 2) AS DOUBLE) AS brl_per_60_kg
FROM 's3://vent-data/serve/conab_prices_monthly.parquet'
WHERE product LIKE strip_accents(upper($product)) || '%' AND level = lower($level) AND ($uf = '' OR uf = upper($uf))
  AND month >= current_date - INTERVAL ($months) MONTH
ORDER BY month DESC, product, variety, uf;
