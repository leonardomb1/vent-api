-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The weather now in the 27 capitals, hottest first. Data from Open-Meteo
-- (CC BY 4.0).

@include '../_lib/weather_codes.sql';

SELECT c.city, c.uf, c.region, w.temperature_c, w.feels_like_c, w.humidity_pct,
       w.precipitation_mm, w.wind_kmh, weather_text(w.weather_code) AS sky, w.is_day,
       w.time AS time_utc, from_utc_timestamp(w.time, 'America/Sao_Paulo') AS time_brasilia
FROM 's3://vent-data/serve/weather_now.parquet' w
JOIN 's3://vent-data/serve/capitals.parquet' c ON c.pos = w.pos
ORDER BY w.temperature_c DESC;
