-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Space weather now and for the next three days: each three hours' Kp, seen or
-- forecast, and the magnetic storm it makes, G1 minor to G5 extreme. Storms trouble
-- power grids, GPS and radio, and bring auroras. Data from NOAA's Space Weather
-- Prediction Center, whose page is the official word: www.swpc.noaa.gov.

-- How many hours back to begin.
PARAM hours_back INT DEFAULT 24;

SELECT starts_at AS starts_at_utc, kp, storm_g, status, fetched_at
FROM 's3://vent-data/serve/space_weather_kp.parquet'
WHERE starts_at >= now() - INTERVAL ($hours_back) HOUR
ORDER BY starts_at;
