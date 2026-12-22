-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Earthquakes worldwide in the last hours, strongest first. Data from USGS.

-- The smallest magnitude.
PARAM min_mag DOUBLE DEFAULT 4.5;
-- How many hours back.
PARAM hours INT DEFAULT 48;

SELECT time AS time_utc, mag, mag_type, place, lat, lon, depth_km, alert, tsunami, felt_reports, url
FROM 's3://vent-data/serve/quakes.parquet'
WHERE mag >= $min_mag AND time >= now() - INTERVAL ($hours) HOUR AND event_type = 'earthquake'
ORDER BY mag DESC, time DESC;
