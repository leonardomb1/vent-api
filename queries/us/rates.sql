-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- US interest rates day by day: the federal funds rate, which the Federal Reserve
-- steers, and what banks charge their best clients (prime), which is published some
-- days later and carried forward until then. Data from the Federal Reserve Board
-- (H.15).

-- How many days to answer.
PARAM n INT DEFAULT 30;

WITH d AS (
  SELECT date, max(CASE WHEN series_id = 'RIFSPFF_N.B' THEN value END) AS funds, max(CASE WHEN series_id = 'RIFSPBLP_N.B' THEN value END) AS prime
  FROM 's3://vent-data/serve/us_fed_data.parquet'
  WHERE series_id IN ('RIFSPFF_N.B', 'RIFSPBLP_N.B') AND date >= DATE '1990-01-01'
  GROUP BY date
),
g AS (
  SELECT date, funds, prime, count(prime) OVER (ORDER BY date) AS k FROM d
)
SELECT date, funds AS federal_funds_pct, max(prime) OVER (PARTITION BY k) AS prime_pct
FROM g
ORDER BY date DESC
LIMIT $n;
