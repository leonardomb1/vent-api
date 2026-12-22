-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The US job market month by month: unemployment, jobs gained, pay and openings.
-- Recent months are revised later. Seasons taken out. Data from the BLS; BLS.gov
-- cannot vouch for analyses made after the data left it.

-- How many months to answer.
PARAM n INT DEFAULT 24;

WITH d AS (
  SELECT date,
         max(CASE WHEN series_id = 'LNS14000000' THEN value END) AS unemployment_pct,
         max(CASE WHEN series_id = 'LNS11300000' THEN value END) AS participation_pct,
         max(CASE WHEN series_id = 'CES0000000001' THEN value END) AS jobs_thousand,
         max(CASE WHEN series_id = 'CES0500000003' THEN value END) AS pay_usd_hour,
         max(CASE WHEN series_id = 'JTS000000000000000JOL' THEN value END) AS openings_thousand
  FROM 's3://vent-data/serve/us_labor_data.parquet'
  GROUP BY date
),
g AS (
  SELECT *, lag(jobs_thousand) OVER (ORDER BY date) AS jobs_before, lag(pay_usd_hour, 12) OVER (ORDER BY date) AS pay_before FROM d
)
SELECT date AS month, unemployment_pct, participation_pct, jobs_thousand,
       CAST(round(jobs_thousand - jobs_before, 0) AS DOUBLE) AS jobs_gained_thousand, pay_usd_hour,
       CAST(round(100 * (pay_usd_hour / pay_before - 1), 1) AS DOUBLE) AS pay_up_12_months_pct, openings_thousand
FROM g
ORDER BY date DESC
LIMIT $n;
