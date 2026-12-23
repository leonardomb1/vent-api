-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The Sun's latest flares, strongest class first or latest first. Classes go A, B, C,
-- M and X, each ten times the one before; M and X may black out radio. Kept since
-- December 2026. Data from NOAA's Space Weather Prediction Center.

-- How many days back.
PARAM days INT DEFAULT 30;
-- true for the strongest first, false for the latest.
PARAM strongest BOOL DEFAULT false;
-- How many flares to answer.
PARAM n INT DEFAULT 30;

WITH f AS (
  SELECT *, CASE substr(class, 1, 1) WHEN 'X' THEN 1000 WHEN 'M' THEN 100 WHEN 'C' THEN 10 WHEN 'B' THEN 1 ELSE 0.1 END * coalesce(try_cast(substr(class, 2) AS DOUBLE), 1) AS strength
  FROM 's3://vent-data/serve/solar_flares.parquet' WHERE peaked_at >= now() - INTERVAL ($days) DAY
  QUALIFY row_number() OVER (PARTITION BY peaked_at ORDER BY satellite DESC) = 1
)
SELECT class, began_at, peaked_at, ended_at, sun_position, sunspot_region, satellite FROM f
ORDER BY CASE WHEN $strongest THEN strength ELSE 0 END DESC, peaked_at DESC
LIMIT $n;
