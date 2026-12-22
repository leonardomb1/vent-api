-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Fuel prices at Brazilian stations from ANP's weekly survey, by state, over the
-- last days: how many stations were surveyed and the average, lowest and
-- highest sale price. Products: GASOLINA, GASOLINA ADITIVADA, ETANOL, DIESEL,
-- DIESEL S10, GNV (natural gas, per m³), GLP (13 kg bottle).

-- The product, as ANP names it.
PARAM product STRING DEFAULT 'GASOLINA';
-- How many days back.
PARAM days INT DEFAULT 7;

SELECT state, count(DISTINCT cnpj) AS stations, count(*) AS prices,
       CAST(round(avg(CAST(sale_price AS DOUBLE)), 3) AS DOUBLE) AS avg_price,
       min(sale_price) AS min_price, max(sale_price) AS max_price, max(unit) AS unit
FROM 's3://vent-data/serve/anp_fuel_prices.parquet'
WHERE product = upper($product) AND date >= current_date - INTERVAL ($days) DAY
GROUP BY state
ORDER BY avg_price;
