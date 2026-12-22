-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What the US government took in and spent in a fiscal year (October to September),
-- by kind of tax or purpose, in billion dollars. The year in progress stops at
-- `months`. Data from the US Treasury.

-- The fiscal year, from 2016.
PARAM year INT DEFAULT 2026;

SELECT flow, category, CAST(round(CAST(sum(usd) AS DOUBLE) / 1e9, 1) AS DOUBLE) AS usd_billion, count(DISTINCT month) AS months
FROM 's3://vent-data/serve/us_federal_budget.parquet'
WHERE fiscal_year = $year
GROUP BY flow, category, is_total
ORDER BY flow DESC, is_total DESC, usd_billion DESC;
