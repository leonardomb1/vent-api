-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Earthquakes worldwide per day, by magnitude band. Data from USGS.

-- How many days back.
PARAM days INT DEFAULT 30;

SELECT CAST(time AS DATE) AS day_utc,
       count(*) AS all_quakes,
       sum(CASE WHEN mag >= 4.5 THEN 1 ELSE 0 END) AS m4_5_plus,
       sum(CASE WHEN mag >= 6 THEN 1 ELSE 0 END) AS m6_plus,
       max(mag) AS strongest
FROM 's3://vent-data/serve/quakes.parquet'
WHERE time >= current_date - INTERVAL ($days) DAY AND event_type = 'earthquake'
GROUP BY CAST(time AS DATE)
ORDER BY day_utc;
