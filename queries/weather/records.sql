-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Each capital's hottest and wettest days since 2000, from the archive. Data
-- from Open-Meteo (ERA5, CC BY 4.0).

WITH d AS (
  SELECT c.city, c.uf, w.date, w.max_c, w.precipitation_mm,
         row_number() OVER (PARTITION BY w.pos ORDER BY w.max_c DESC) AS hot_rank,
         row_number() OVER (PARTITION BY w.pos ORDER BY w.precipitation_mm DESC) AS wet_rank
  FROM 's3://vent-data/serve/weather_daily.parquet' w
  JOIN 's3://vent-data/serve/capitals.parquet' c ON c.pos = w.pos
)
SELECT h.city, h.uf, h.date AS hottest_day, h.max_c AS hottest_max_c,
       r.date AS wettest_day, r.precipitation_mm AS wettest_mm
FROM d h
JOIN d r ON r.city = h.city AND r.wet_rank = 1
WHERE h.hot_rank = 1
ORDER BY h.max_c DESC;
