-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The US economy quarter by quarter since 1947: GDP in dollars at annual rate, its
-- growth after inflation, and what moved it. Data from BEA (NIPA tables 1.1.1 and
-- 1.1.5).

-- How many quarters to answer.
PARAM n INT DEFAULT 12;

SELECT date AS quarter,
       CAST(round(max(CASE WHEN series_id = 'A191RC' THEN value END) / 1e9, 1) AS DOUBLE) AS gdp_usd_billion,
       max(CASE WHEN series_id = 'A191RL' THEN value END) AS real_growth_pct,
       max(CASE WHEN series_id = 'DPCERL' THEN value END) AS consumer_spending_growth_pct,
       max(CASE WHEN series_id = 'A006RL' THEN value END) AS investment_growth_pct,
       max(CASE WHEN series_id = 'A822RL' THEN value END) AS government_growth_pct,
       max(CASE WHEN series_id = 'A020RL' THEN value END) AS exports_growth_pct,
       max(CASE WHEN series_id = 'A021RL' THEN value END) AS imports_growth_pct
FROM 's3://vent-data/serve/us_bea_data.parquet'
WHERE series_id IN ('A191RC', 'A191RL', 'DPCERL', 'A006RL', 'A822RL', 'A020RL', 'A021RL') AND frequency = 'quarter'
GROUP BY date
ORDER BY date DESC
LIMIT $n;
