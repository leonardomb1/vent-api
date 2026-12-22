-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- US trade with one country month by month since 2013: exports, imports, balance and
-- the average duty charged. Data from the US Census Bureau.

-- The country's name in English, as Brazil, China or Mexico.
PARAM country STRING DEFAULT 'Brazil';
-- How many months to answer.
PARAM n INT DEFAULT 24;

SELECT c.month, max(n.country) AS country,
       CAST(round(sum(CASE WHEN c.flow = 'export' THEN c.usd ELSE 0 END) / 1e6, 1) AS DOUBLE) AS us_exports_usd_million,
       CAST(round(sum(CASE WHEN c.flow = 'import' THEN c.usd ELSE 0 END) / 1e6, 1) AS DOUBLE) AS us_imports_usd_million,
       CAST(round(sum(CASE WHEN c.flow = 'export' THEN c.usd ELSE -c.usd END) / 1e6, 1) AS DOUBLE) AS balance_usd_million,
       CAST(round(100.0 * sum(c.duty_usd) / NULLIF(sum(c.released_usd), 0), 1) AS DOUBLE) AS average_duty_pct
FROM 's3://vent-data/serve/us_trade_countries.parquet' c
JOIN 's3://vent-data/serve/us_trade_country_names.parquet' n ON n.country_code = c.country_code
WHERE lower(n.country) = lower($country)
GROUP BY c.month
ORDER BY c.month DESC
LIMIT $n;
