-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Fire hotspots near a point (Brasília by default) over the last days, nearest
-- first. Data from INPE (Programa Queimadas).

-- Latitude of the point.
PARAM lat DOUBLE DEFAULT -15.79;
-- Longitude of the point.
PARAM lon DOUBLE DEFAULT -47.88;
-- How far, in km.
PARAM km INT DEFAULT 200;
-- How many days back (UTC days).
PARAM days INT DEFAULT 3;

WITH f AS (
  SELECT time, lat AS flat, lon AS flon, municipality, state, biome, frp_mw, satellite,
         2 * 6371 * asin(sqrt(
           power(sin(radians(lat - $lat) / 2), 2)
           + cos(radians($lat)) * cos(radians(lat)) * power(sin(radians(lon - $lon) / 2), 2))) AS distance_km
  FROM 's3://vent-data/serve/fires.parquet'
  WHERE time >= current_date - INTERVAL ($days) DAY
)
SELECT time AS time_utc, CAST(round(distance_km, 1) AS DOUBLE) AS distance_km, municipality, state, biome,
       frp_mw, flat AS lat, flon AS lon, satellite
FROM f
WHERE distance_km <= $km
ORDER BY distance_km;
