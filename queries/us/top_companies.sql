-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The largest companies that report to the US SEC in a year, by revenue, profit or
-- assets. The year is the calendar's that most of the company's own falls in. Data
-- from the SEC.

-- The year, from 2009.
PARAM year INT DEFAULT 2025;
-- revenue, profit or assets.
PARAM by STRING DEFAULT 'revenue';
-- The first digits of the industry code (SIC): 28 chemicals and drugs, 60 banks, 737 software; empty for all.
PARAM sic STRING DEFAULT '';
-- How many companies to answer.
PARAM n INT DEFAULT 25;

SELECT c.company, c.tickers, c.sic, c.country, a.end_date AS year_ended,
       CAST(round(a.revenue_usd / 1e9, 2) AS DOUBLE) AS revenue_usd_billion, CAST(round(a.net_income_usd / 1e9, 2) AS DOUBLE) AS net_income_usd_billion,
       CAST(round(a.assets_usd / 1e9, 2) AS DOUBLE) AS assets_usd_billion
FROM 's3://vent-data/serve/us_company_accounts.parquet' a
JOIN 's3://vent-data/serve/us_companies.parquet' c ON c.cik = a.cik
WHERE a.period = 'year' AND a.frame = 'CY' || CAST($year AS VARCHAR) AND ($sic = '' OR c.sic LIKE $sic || '%')
ORDER BY CASE lower($by) WHEN 'profit' THEN a.net_income_usd WHEN 'assets' THEN a.assets_usd ELSE a.revenue_usd END DESC NULLS LAST
LIMIT $n;
