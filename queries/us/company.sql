-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One US listed company's accounts year by year or quarter by quarter since 2009:
-- revenue, profit, cash flow, assets, debt, with its margin and growth. A company
-- names its lines its own way, so one may be empty; every figure it reports is in
-- the SQL table us_company_facts. A fourth quarter is rarely reported alone. Data
-- from the SEC.

-- Its ticker, or its cik number.
PARAM company STRING DEFAULT 'AAPL';
-- year or quarter.
PARAM period STRING DEFAULT 'year';
-- How many periods to answer.
PARAM n INT DEFAULT 12;

WITH c AS (
  SELECT cik, company FROM 's3://vent-data/serve/us_companies.parquet'
  WHERE ', ' || lower(COALESCE(tickers, '')) || ',' LIKE '%, ' || lower($company) || ',%' OR CAST(cik AS VARCHAR) = $company
),
a AS (
  SELECT c.company AS name, x.*, lag(x.revenue_usd) OVER (PARTITION BY x.cik ORDER BY x.end_date) AS before
  FROM 's3://vent-data/serve/us_company_accounts.parquet' x JOIN c ON c.cik = x.cik
  WHERE x.period = lower($period)
)
SELECT name AS company, end_date, CAST(round(revenue_usd / 1e6, 1) AS DOUBLE) AS revenue_usd_million,
       CASE WHEN $period = 'year' THEN CAST(round(100 * (revenue_usd / NULLIF(before, 0) - 1), 1) AS DOUBLE) END AS revenue_growth_pct,
       CAST(round(operating_income_usd / 1e6, 1) AS DOUBLE) AS operating_income_usd_million, CAST(round(net_income_usd / 1e6, 1) AS DOUBLE) AS net_income_usd_million,
       CAST(round(100 * net_income_usd / NULLIF(revenue_usd, 0), 1) AS DOUBLE) AS net_margin_pct, diluted_eps_usd,
       CAST(round(operating_cash_flow_usd / 1e6, 1) AS DOUBLE) AS operating_cash_flow_usd_million, CAST(round(assets_usd / 1e6, 1) AS DOUBLE) AS assets_usd_million,
       CAST(round(equity_usd / 1e6, 1) AS DOUBLE) AS equity_usd_million, CAST(round(cash_usd / 1e6, 1) AS DOUBLE) AS cash_usd_million,
       CAST(round(long_term_debt_usd / 1e6, 1) AS DOUBLE) AS long_term_debt_usd_million, filed_on
FROM a
ORDER BY end_date DESC
LIMIT $n;
