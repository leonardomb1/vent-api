-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The national average price of one fuel week by week, from ANP's survey of
-- Brazilian stations: the week, stations surveyed and the average, lowest and
-- highest sale price.

-- The product, as ANP names it (GASOLINA, ETANOL, DIESEL S10, GLP, ...).
PARAM product STRING DEFAULT 'GASOLINA';
-- How many weeks back.
PARAM weeks INT DEFAULT 26;

SELECT CAST(date_trunc('week', date) AS DATE) AS week, count(DISTINCT cnpj) AS stations,
       CAST(round(avg(CAST(sale_price AS DOUBLE)), 3) AS DOUBLE) AS avg_price,
       min(sale_price) AS min_price, max(sale_price) AS max_price
FROM 's3://vent-data/serve/anp_fuel_prices.parquet'
WHERE product = upper($product) AND date >= current_date - INTERVAL ($weeks * 7) DAY
GROUP BY date_trunc('week', date)
ORDER BY week;
