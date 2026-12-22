-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The US federal debt at the end of each month since 1993, in billion dollars, and
-- how much it grew over the year. Data from the US Treasury.

-- How many months to answer.
PARAM n INT DEFAULT 24;

WITH m AS (
  SELECT date, total_usd, held_by_public_usd FROM 's3://vent-data/serve/us_federal_debt.parquet'
  QUALIFY row_number() OVER (PARTITION BY date_trunc('month', date) ORDER BY date DESC) = 1
),
g AS (
  SELECT date, total_usd, held_by_public_usd, lag(total_usd, 12) OVER (ORDER BY date) AS before FROM m
)
SELECT date, CAST(round(CAST(total_usd AS DOUBLE) / 1e9, 1) AS DOUBLE) AS total_usd_billion,
       CAST(round(CAST(held_by_public_usd AS DOUBLE) / 1e9, 1) AS DOUBLE) AS held_by_public_usd_billion,
       CAST(round(100 * (CAST(total_usd AS DOUBLE) / CAST(before AS DOUBLE) - 1), 1) AS DOUBLE) AS growth_12_months_pct
FROM g
ORDER BY date DESC
LIMIT $n;
