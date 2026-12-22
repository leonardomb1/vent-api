-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Does heat drive demand? The Southeast/Midwest's electricity load, month by
-- month, beside São Paulo's average daily maximum temperature
-- (energy/heat_by_year gives the correlation). Data from ONS and Open-Meteo
-- (ERA5).

-- The first year.
PARAM from_year INT DEFAULT 2015;

WITH days AS (
  SELECT l.date, l.load_mwavg, w.max_c
  FROM 's3://vent-data/serve/ons_load.parquet' l
  JOIN 's3://vent-data/serve/weather_daily.parquet' w ON w.date = l.date AND w.pos = 24
  WHERE l.subsystem = 'SE' AND year(l.date) >= $from_year
)
SELECT year(date) AS year,
       month(date) AS month,
       CAST(round(avg(load_mwavg), 0) AS DOUBLE) AS se_load_mwavg,
       CAST(round(avg(max_c), 1) AS DOUBLE) AS sao_paulo_max_c,
       count(*) AS days
FROM days
GROUP BY year(date), month(date)
ORDER BY year, month;
