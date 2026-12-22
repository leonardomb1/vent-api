-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Earthquakes within a distance of a point (São Paulo by default) over the
-- last days, nearest first, with the great-circle distance. Data from USGS.

-- Latitude of the point.
PARAM lat DOUBLE DEFAULT -23.55;
-- Longitude of the point.
PARAM lon DOUBLE DEFAULT -46.63;
-- How far, in km.
PARAM km INT DEFAULT 3000;
-- How many days back.
PARAM days INT DEFAULT 30;

WITH q AS (
  SELECT time, mag, place, lat AS qlat, lon AS qlon, depth_km, url,
         2 * 6371 * asin(sqrt(
           power(sin(radians(lat - $lat) / 2), 2)
           + cos(radians($lat)) * cos(radians(lat)) * power(sin(radians(lon - $lon) / 2), 2))) AS distance_km
  FROM 's3://vent-data/serve/quakes.parquet'
  WHERE time >= now() - INTERVAL ($days) DAY AND event_type = 'earthquake'
)
SELECT time AS time_utc, mag, place, CAST(round(distance_km, 0) AS INT) AS distance_km, qlat AS lat, qlon AS lon, depth_km, url
FROM q
WHERE distance_km <= $km
ORDER BY distance_km;
