-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The real against the dollar, the euro and the pound (PTAX, sell), day by day,
-- with the dollar's change from the day before. Data from the Banco Central.

-- How many days back.
PARAM days INT DEFAULT 30;

WITH fx AS (
  SELECT date,
         max(CASE WHEN code = 1 THEN value END) AS usd,
         max(CASE WHEN code = 21619 THEN value END) AS eur,
         max(CASE WHEN code = 21623 THEN value END) AS gbp
  FROM 's3://vent-data/serve/bcb_sgs.parquet'
  WHERE code IN (1, 21619, 21623) AND date >= current_date - INTERVAL ($days + 7) DAY
  GROUP BY date
),
changes AS (
  SELECT date, usd, eur, gbp,
         CAST(round(100 * (usd / lag(usd) OVER (ORDER BY date) - 1), 3) AS DOUBLE) AS usd_change_pct
  FROM fx
)
SELECT date, usd, eur, gbp, usd_change_pct
FROM changes
WHERE date >= current_date - INTERVAL ($days) DAY
ORDER BY date;
