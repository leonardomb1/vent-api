-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Electricity load day by day, by subsystem and for the whole grid (SIN), in
-- average MW. Data from ONS.

-- How many days back.
PARAM days INT DEFAULT 30;

SELECT date,
       sum(load_mwavg) AS sin,
       max(CASE WHEN subsystem = 'SE' THEN load_mwavg END) AS southeast_midwest,
       max(CASE WHEN subsystem = 'S' THEN load_mwavg END) AS south,
       max(CASE WHEN subsystem = 'NE' THEN load_mwavg END) AS northeast,
       max(CASE WHEN subsystem = 'N' THEN load_mwavg END) AS north
FROM 's3://vent-data/serve/ons_load.parquet'
WHERE date >= current_date - INTERVAL ($days) DAY
GROUP BY date
ORDER BY date;
