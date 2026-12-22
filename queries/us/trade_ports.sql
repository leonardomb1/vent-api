-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- By which US ports, airports and borders goods come from, or go to, one country in
-- a year: dollars and how much went by sea and by air. Data from the US Census
-- Bureau.

-- import or export, as the US sees it.
PARAM flow STRING DEFAULT 'import';
-- The country's name in English; empty for all.
PARAM country STRING DEFAULT 'Brazil';
-- The year, from 2013.
PARAM year INT DEFAULT 2026;
-- The first digits of the product's code; empty for all.
PARAM code STRING DEFAULT '';
-- How many ports to answer.
PARAM n INT DEFAULT 25;

SELECT n.port, CAST(round(sum(p.usd) / 1e6, 1) AS DOUBLE) AS usd_million, CAST(round(100.0 * sum(p.usd) / sum(sum(p.usd)) OVER (), 1) AS DOUBLE) AS share_pct,
       CAST(round(100.0 * sum(p.sea_usd) / sum(p.usd), 0) AS DOUBLE) AS by_sea_pct, CAST(round(100.0 * sum(p.air_usd) / sum(p.usd), 0) AS DOUBLE) AS by_air_pct,
       CAST(round(sum(p.sea_kg + p.air_kg) / 1000.0, 0) AS DOUBLE) AS sea_air_tonnes, max(p.month) AS last_month, p.port_code
FROM 's3://vent-data/serve/us_trade_ports/${year}.parquet' p
LEFT JOIN 's3://vent-data/serve/us_trade_port_names.parquet' n ON n.port_code = p.port_code
WHERE p.flow = lower($flow) AND ($code = '' OR p.hs6 LIKE $code || '%')
  AND ($country = '' OR p.country_code IN (SELECT country_code FROM 's3://vent-data/serve/us_trade_country_names.parquet' WHERE lower(country) = lower($country)))
GROUP BY n.port, p.port_code
ORDER BY usd_million DESC
LIMIT $n;
