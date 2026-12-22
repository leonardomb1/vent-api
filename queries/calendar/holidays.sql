-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Brazil's national holidays from today, with how many days away each is.
-- Data from BrasilAPI.

SELECT date, name, type, CAST(date - current_date AS INT) AS days_away
FROM 's3://vent-data/serve/holidays.parquet'
WHERE date >= current_date
ORDER BY date;
