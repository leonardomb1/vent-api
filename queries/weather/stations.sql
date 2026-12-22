-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The weather stations nearest a point, with how fresh their readings are this
-- year. Use station_id with weather/station_days. Data from NOAA (GHCNh).

-- The point; Indaiatuba, in São Paulo, by default.
PARAM lat DOUBLE DEFAULT -23.09;
PARAM lon DOUBLE DEFAULT -47.22;
-- How many stations to answer.
PARAM n INT DEFAULT 10;

LET y = strftime(current_date - INTERVAL 10 DAY, '%Y');

WITH d AS (
  SELECT station_id, max(date) AS last_day, count(*) AS days FROM 's3://vent-data/serve/weather_station_days/${y}.parquet' GROUP BY station_id
)
SELECT s.station_id, s.name, s.country, s.airport,
       CAST(round(6371 * 2 * asin(sqrt(power(sin(radians(s.latitude - $lat) / 2), 2) + cos(radians($lat)) * cos(radians(s.latitude)) * power(sin(radians(s.longitude - $lon) / 2), 2))), 1) AS DOUBLE) AS km_away,
       s.elevation_m, d.last_day, d.days
FROM 's3://vent-data/serve/weather_stations.parquet' s
JOIN d ON d.station_id = s.station_id
ORDER BY km_away
LIMIT $n;
