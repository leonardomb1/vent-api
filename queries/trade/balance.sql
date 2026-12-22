-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Brazil's exports, imports and trade balance month by month since 1997, in
-- million dollars FOB, for the country or one state. Data from MDIC (Comex Stat).

-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';
-- How many months back.
PARAM months INT DEFAULT 24;

SELECT month,
       CAST(round(sum(CASE WHEN flow = 'export' THEN usd ELSE 0 END) / 1e6, 1) AS DOUBLE) AS exports_usd_million,
       CAST(round(sum(CASE WHEN flow = 'import' THEN usd ELSE 0 END) / 1e6, 1) AS DOUBLE) AS imports_usd_million,
       CAST(round(sum(CASE WHEN flow = 'export' THEN usd ELSE -usd END) / 1e6, 1) AS DOUBLE) AS balance_usd_million
FROM 's3://vent-data/serve/trade_states.parquet'
WHERE ($uf = '' OR uf = upper($uf)) AND month >= current_date - INTERVAL ($months) MONTH
GROUP BY month
ORDER BY month DESC;
