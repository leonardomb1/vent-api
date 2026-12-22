-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Where the grid's electricity came from, day by day: hydro, thermal, wind and
-- solar, in average MW and as a share of what they produced together. Data from
-- ONS (hourly energy balance, whole grid).

-- How many days back.
PARAM days INT DEFAULT 14;

WITH d AS (
  SELECT CAST(time AS DATE) AS date,
         avg(hydro_mwavg) AS hydro, avg(thermal_mwavg) AS thermal,
         avg(wind_mwavg) AS wind, avg(solar_mwavg) AS solar
  FROM 's3://vent-data/serve/ons_balance.parquet'
  WHERE subsystem = 'SIN' AND time >= current_date - INTERVAL ($days) DAY
  GROUP BY CAST(time AS DATE)
)
SELECT date, hydro, thermal, wind, solar,
       CAST(round(100 * hydro / (hydro + thermal + wind + solar), 1) AS DOUBLE) AS hydro_pct,
       CAST(round(100 * thermal / (hydro + thermal + wind + solar), 1) AS DOUBLE) AS thermal_pct,
       CAST(round(100 * wind / (hydro + thermal + wind + solar), 1) AS DOUBLE) AS wind_pct,
       CAST(round(100 * solar / (hydro + thermal + wind + solar), 1) AS DOUBLE) AS solar_pct
FROM d
ORDER BY date;
