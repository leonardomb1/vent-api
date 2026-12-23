-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- How closely the Southeast/Midwest's daily electricity load follows São
-- Paulo's daily maximum temperature (Congonhas airport), year by year since 2020: Pearson's r over the year's
-- days (1 moves together, 0 unrelated), and the load on the hottest days
-- against the rest. Data from ONS and NOAA.

-- The first year.
PARAM from_year INT DEFAULT 2020;

WITH days AS (
  SELECT year(l.date) AS year, l.load_mwavg AS x, w.max_c AS y
  FROM 's3://vent-data/serve/ons_load.parquet' l
  JOIN (SELECT date, max_c FROM 's3://vent-data/serve/weather_station_days/' WHERE station_id = 'BRI0000SBSP' AND max_c IS NOT NULL) w ON w.date = l.date
  WHERE l.subsystem = 'SE' AND year(l.date) >= $from_year
),
stats AS (
  SELECT year, count(*) AS n, avg(x) AS ax, avg(y) AS ay, avg(x * y) AS axy, avg(x * x) AS axx, avg(y * y) AS ayy,
         percentile_cont(0.9) WITHIN GROUP (ORDER BY y) AS hot_c
  FROM days GROUP BY year
),
hot AS (
  SELECT d.year,
         avg(CASE WHEN d.y >= s.hot_c THEN d.x END) AS load_hot,
         avg(CASE WHEN d.y < s.hot_c THEN d.x END) AS load_rest
  FROM days d JOIN stats s ON s.year = d.year
  GROUP BY d.year
)
SELECT s.year, s.n AS days,
       CAST(round((s.axy - s.ax * s.ay) / (sqrt(s.axx - s.ax * s.ax) * sqrt(s.ayy - s.ay * s.ay)), 3) AS DOUBLE) AS pearson_r,
       CAST(round(s.hot_c, 1) AS DOUBLE) AS hottest_10pct_from_c,
       CAST(round(100 * (h.load_hot / h.load_rest - 1), 1) AS DOUBLE) AS load_on_hot_days_pct_more
FROM stats s JOIN hot h ON h.year = s.year
ORDER BY s.year;
