-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One Banco Central series over the last days (brazil/catalog lists the codes).

-- SGS code, such as 1 (dollar), 432 (Selic target) or 433 (IPCA, month).
PARAM code INT DEFAULT 1;
-- How many days back.
PARAM days INT DEFAULT 365;

SELECT d.date, d.value, s.name, s.unit
FROM 's3://vent-data/serve/bcb_sgs.parquet' d
JOIN 's3://vent-data/serve/bcb_series.parquet' s ON s.code = d.code
WHERE d.code = $code AND d.date BETWEEN current_date - INTERVAL ($days) DAY AND current_date
ORDER BY d.date;
