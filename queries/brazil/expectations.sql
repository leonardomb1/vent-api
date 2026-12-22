-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What the market expects (Banco Central's Focus survey): for one indicator, the
-- latest median for each coming year, and how it moved over four weeks.

-- IPCA, Selic, PIB Total or Câmbio.
PARAM indicator STRING DEFAULT 'IPCA';

WITH f AS (
  SELECT date, reference_year, median, mean, min, max, respondents
  FROM 's3://vent-data/serve/focus.parquet'
  WHERE indicator = $indicator AND base = 0
),
latest AS (SELECT max(date) AS d FROM f),
before AS (
  SELECT reference_year, median AS median_4w_ago,
         row_number() OVER (PARTITION BY reference_year ORDER BY date DESC) AS rn
  FROM f WHERE date <= (SELECT d FROM latest) - INTERVAL 28 DAY
)
SELECT f.date AS survey_day, f.reference_year, f.median, f.mean, f.min, f.max, f.respondents,
       b.median_4w_ago,
       CAST(round(f.median - b.median_4w_ago, 4) AS DOUBLE) AS change_4w
FROM f
JOIN latest ON f.date = latest.d
LEFT JOIN before b ON b.reference_year = f.reference_year AND b.rn = 1
ORDER BY f.reference_year;
