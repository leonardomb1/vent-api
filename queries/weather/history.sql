-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One capital's daily weather over the last days: maximum, minimum and mean
-- temperature and rain, from the archive (it settles about two days late). Data
-- from Open-Meteo (ERA5, CC BY 4.0).

-- The capital, as weather/now names it.
PARAM city STRING DEFAULT 'São Paulo';
-- How many days back.
PARAM days INT DEFAULT 30;

SELECT d.date, d.max_c, d.min_c, d.mean_c, d.precipitation_mm
FROM 's3://vent-data/serve/weather_daily.parquet' d
JOIN 's3://vent-data/serve/capitals.parquet' c ON c.pos = d.pos
WHERE c.city = $city AND d.date >= current_date - INTERVAL ($days) DAY
ORDER BY d.date;
