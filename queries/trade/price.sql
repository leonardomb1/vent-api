-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What a product was worth at Brazil's border, month by month since 1997: dollars,
-- tonnes and the average price a tonne (value over weight, FOB). It follows market
-- prices some weeks behind and moves with the mix of qualities, so it is not a
-- quote. Iron ore is 26011100, crude oil 27090010, soy 12019000, corn 10059010,
-- coffee 09011110, sugar 17011400, beef 02023000, gold 71081210. Data from MDIC
-- (Comex Stat).

-- The product's code, or its first 2, 4 or 6 digits for a group.
PARAM ncm STRING DEFAULT '26011100';
-- export or import.
PARAM flow STRING DEFAULT 'export';
-- How many months back.
PARAM months INT DEFAULT 24;

SELECT month, sum(usd) AS usd, CAST(round(sum(kg) / 1000.0, 1) AS DOUBLE) AS tonnes,
       CAST(round(1000.0 * sum(usd) / NULLIF(sum(kg), 0), 2) AS DOUBLE) AS usd_per_tonne
FROM 's3://vent-data/serve/trade_products.parquet'
WHERE ncm LIKE $ncm || '%' AND flow = lower($flow) AND month >= current_date - INTERVAL ($months) MONTH
GROUP BY month
ORDER BY month DESC;
