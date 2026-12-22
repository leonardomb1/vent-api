-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Brazil's oil and gas output month by month, on land and at sea: oil in
-- thousand barrels a day, gas in million m³ a day, for one state or all. Data
-- from ANP.

-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';
-- How many months back.
PARAM months INT DEFAULT 24;

SELECT month,
       CAST(round(sum(CASE WHEN product = 'oil' THEN volume END) * 6.28981 / 1000 / max(day(last_day(month))), 1) AS DOUBLE) AS oil_thousand_bbl_day,
       CAST(round(sum(CASE WHEN product = 'oil' AND place = 'sea' THEN volume END) * 6.28981 / 1000 / max(day(last_day(month))), 1) AS DOUBLE) AS oil_at_sea_thousand_bbl_day,
       CAST(round(sum(CASE WHEN product = 'gas' THEN volume END) / 1000 / max(day(last_day(month))), 2) AS DOUBLE) AS gas_million_m3_day,
       CAST(round(sum(CASE WHEN product = 'gas_flared' THEN volume END) / 1000 / max(day(last_day(month))), 2) AS DOUBLE) AS gas_flared_million_m3_day
FROM 's3://vent-data/serve/anp_production.parquet'
WHERE ($uf = '' OR uf = upper($uf)) AND month >= current_date - INTERVAL ($months) MONTH
GROUP BY month
ORDER BY month DESC;
