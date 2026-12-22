-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What US Treasury bonds yield, day by day since 1990, in % a year, and the gap
-- between 10 and 2 years, which below zero has often come before a recession. Data
-- from the US Treasury.

-- How many days to answer.
PARAM n INT DEFAULT 30;

SELECT date,
       max(CASE WHEN months = 3 THEN yield_pct END) AS month_3, max(CASE WHEN months = 12 THEN yield_pct END) AS year_1,
       max(CASE WHEN months = 24 THEN yield_pct END) AS year_2, max(CASE WHEN months = 60 THEN yield_pct END) AS year_5,
       max(CASE WHEN months = 120 THEN yield_pct END) AS year_10, max(CASE WHEN months = 360 THEN yield_pct END) AS year_30,
       CAST(round(max(CASE WHEN months = 120 THEN yield_pct END) - max(CASE WHEN months = 24 THEN yield_pct END), 2) AS DOUBLE) AS gap_10_2
FROM 's3://vent-data/serve/us_treasury_yields.parquet'
GROUP BY date
ORDER BY date DESC
LIMIT $n;
