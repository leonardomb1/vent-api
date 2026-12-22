-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The Banco Central series the API carries, with how far back each goes and its
-- latest day.

SELECT s.code, s.name, s.unit, s.frequency, s.topic,
       min(d.date) AS first_day, max(d.date) AS last_day, count(*) AS values
FROM 's3://vent-data/serve/bcb_series.parquet' s
JOIN 's3://vent-data/serve/bcb_sgs.parquet' d ON d.code = s.code
WHERE d.date <= current_date
GROUP BY s.code, s.name, s.unit, s.frequency, s.topic
ORDER BY s.topic, s.code;
