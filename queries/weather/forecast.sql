-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One capital's forecast hour by hour from now, in Brasília time. Data from
-- Open-Meteo (CC BY 4.0).

@include '../_lib/weather_codes.sql';

-- The capital, as weather/now names it.
PARAM city STRING DEFAULT 'São Paulo';
-- How many hours ahead.
PARAM hours INT DEFAULT 48;

SELECT from_utc_timestamp(h.time, 'America/Sao_Paulo') AS time_brasilia,
       h.temperature_c, h.feels_like_c, h.rain_chance_pct, h.precipitation_mm,
       h.humidity_pct, h.wind_kmh, weather_text(h.weather_code) AS sky
FROM 's3://vent-data/serve/weather_hourly.parquet' h
JOIN 's3://vent-data/serve/capitals.parquet' c ON c.pos = h.pos
WHERE c.city = $city
  AND h.time >= date_trunc('hour', now())
  AND h.time < now() + INTERVAL ($hours) HOUR
ORDER BY h.time;
