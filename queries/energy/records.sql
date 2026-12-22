-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The days the whole grid (SIN) used the most electricity, since 2000. Data
-- from ONS.

-- How many days.
PARAM n INT DEFAULT 10;

SELECT date, sum(load_mwavg) AS sin_mwavg
FROM 's3://vent-data/serve/ons_load.parquet'
GROUP BY date
HAVING count(*) = 4
ORDER BY sin_mwavg DESC
LIMIT $n;
