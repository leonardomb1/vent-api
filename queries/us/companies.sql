-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Finds companies that report to the US SEC by name or ticker, with their latest
-- year: revenue, profit and assets, largest first. Use the ticker or cik with
-- us/company. Data from the SEC.

-- Words in the name, or a ticker.
PARAM q STRING DEFAULT 'apple';
-- The country where it is run, as its two letters (US, BR, IE); empty for all.
PARAM country STRING DEFAULT '';
-- How many companies to answer.
PARAM n INT DEFAULT 20;

WITH y AS (
  SELECT cik, end_date, revenue_usd, net_income_usd, assets_usd FROM 's3://vent-data/serve/us_company_accounts.parquet'
  WHERE period = 'year'
  QUALIFY row_number() OVER (PARTITION BY cik ORDER BY end_date DESC) = 1
)
SELECT c.company, c.tickers, c.exchange, c.city, c.state, c.country, c.sic, y.end_date AS year_ended,
       CAST(round(y.revenue_usd / 1e9, 3) AS DOUBLE) AS revenue_usd_billion, CAST(round(y.net_income_usd / 1e9, 3) AS DOUBLE) AS net_income_usd_billion,
       CAST(round(y.assets_usd / 1e9, 3) AS DOUBLE) AS assets_usd_billion, c.cik
FROM 's3://vent-data/serve/us_companies.parquet' c
LEFT JOIN y ON y.cik = c.cik
WHERE (lower(c.company) LIKE '%' || lower($q) || '%' OR ', ' || lower(COALESCE(c.tickers, '')) || ',' LIKE '%, ' || lower($q) || ',%')
  AND ($country = '' OR c.country = upper($country))
ORDER BY y.assets_usd DESC NULLS LAST
LIMIT $n;
