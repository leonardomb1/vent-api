-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The air in the 27 capitals at the latest hour measured, worst first, with the
-- US AQI category. Data from Open-Meteo (CAMS, CC BY 4.0).

WITH a AS (
  SELECT *, row_number() OVER (PARTITION BY pos ORDER BY time DESC) AS rn
  FROM 's3://vent-data/serve/air_hourly.parquet'
  WHERE time <= now()
)
SELECT c.city, c.uf, a.us_aqi,
       CASE WHEN a.us_aqi <= 50 THEN 'good'
            WHEN a.us_aqi <= 100 THEN 'moderate'
            WHEN a.us_aqi <= 150 THEN 'unhealthy for sensitive groups'
            WHEN a.us_aqi <= 200 THEN 'unhealthy'
            WHEN a.us_aqi <= 300 THEN 'very unhealthy'
            ELSE 'hazardous' END AS category,
       a.pm2_5, a.pm10, a.ozone, a.no2, a.co,
       from_utc_timestamp(a.time, 'America/Sao_Paulo') AS time_brasilia
FROM a
JOIN 's3://vent-data/serve/capitals.parquet' c ON c.pos = a.pos
WHERE a.rn = 1
ORDER BY a.us_aqi DESC;
