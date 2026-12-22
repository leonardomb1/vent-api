-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The weather one station measured, day by day since 2020: highest, lowest and mean
-- temperature, humidity, wind and pressure. A day with few `readings` may miss its
-- extremes. No rain: see SQL table climate_days, mostly the US, Canada, Australia
-- and Europe. Data from NOAA (GHCNh).

-- The station, from weather/stations; Viracopos airport, in Campinas, by default.
PARAM station_id STRING DEFAULT 'BRI0000SBKP';
-- The year.
PARAM year INT DEFAULT 2026;
-- How many days to answer.
PARAM n INT DEFAULT 60;

SELECT date, max_c, min_c, mean_c, humidity_pct, wind_m_s, max_wind_m_s, pressure_hpa, readings
FROM 's3://vent-data/serve/weather_station_days/${year}.parquet'
WHERE station_id = $station_id
ORDER BY date DESC
LIMIT $n;
