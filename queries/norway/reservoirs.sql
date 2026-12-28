-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- How full the reservoirs behind Norway's power plants are this week, against the
-- same week of the last twenty years: the main sign of where its power price goes.
-- NO is all Norway; NO1 east, NO2 south-west, NO3 middle, NO4 north, NO5 west. Data
-- from NVE (NLOD).

WITH d AS (SELECT area, date, iso_year, iso_week, full_pct, stored_twh, capacity_twh FROM 's3://vent-data/serve/norway_reservoirs.parquet' WHERE area LIKE 'NO%'),
l AS (SELECT * FROM d QUALIFY row_number() OVER (PARTITION BY area ORDER BY date DESC) = 1),
w AS (SELECT area, full_pct AS week_before FROM d QUALIFY row_number() OVER (PARTITION BY area ORDER BY date DESC) = 2),
h AS (SELECT d.area, avg(d.full_pct) AS usual_pct, min(d.full_pct) AS lowest_pct, max(d.full_pct) AS highest_pct FROM d JOIN l ON l.area = d.area AND l.iso_week = d.iso_week AND d.iso_year BETWEEN l.iso_year - 20 AND l.iso_year - 1 GROUP BY d.area)
SELECT l.area, l.date, l.full_pct, w.week_before, h.usual_pct, h.lowest_pct, h.highest_pct, l.stored_twh, l.capacity_twh
FROM l JOIN h ON h.area = l.area JOIN w ON w.area = l.area
ORDER BY l.area;
