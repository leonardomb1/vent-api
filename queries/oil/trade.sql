-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Oil, fuels, ethanol and gas Brazil imports and exports, year by year: volume,
-- value and average price. Volumes are in m³, natural gas in thousand m³; prices
-- are the value over the volume, so what was paid at the border. Data from ANP.

-- oil, fuels, ethanol or gas.
PARAM kind STRING DEFAULT 'oil';
-- The first year.
PARAM from_year INT DEFAULT 2015;

SELECT year(month) AS year, product, flow, max(unit) AS unit,
       CAST(round(sum(volume), 0) AS DOUBLE) AS volume, CAST(round(sum(usd) / 1e6, 1) AS DOUBLE) AS usd_million,
       CAST(round(sum(usd) / NULLIF(sum(volume), 0), 2) AS DOUBLE) AS usd_per_unit,
       CAST(round(CASE WHEN $kind = 'oil' THEN sum(usd) / NULLIF(sum(volume), 0) / 6.28981 END, 2) AS DOUBLE) AS usd_per_barrel,
       max(month) AS last_month
FROM 's3://vent-data/serve/anp_trade.parquet'
WHERE kind = lower($kind) AND year(month) >= $from_year
GROUP BY year(month), product, flow
ORDER BY year DESC, usd_million DESC;
