-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Finds US statistical series by words in their name, across BEA (national
-- accounts), the Federal Reserve Board (rates, exchange, industry, credit, money)
-- and EIA (energy, the world's included). Use series_id with us/series.

-- Words in the name, in English, all of them.
PARAM q STRING DEFAULT 'crude oil production brazil';
-- bea, fed or eia; empty for all.
PARAM source STRING DEFAULT '';
-- year, quarter, month, week or day; empty for all.
PARAM frequency STRING DEFAULT '';
-- How many series to answer.
PARAM n INT DEFAULT 20;

WITH s AS (
  SELECT 'eia' AS source, series_id, name, units AS unit, frequency, first_period, last_period FROM 's3://vent-data/serve/eia_series.parquet'
  UNION ALL
  SELECT 'fed', series_id, name, unit, frequency, CAST(NULL AS VARCHAR), CAST(NULL AS VARCHAR) FROM 's3://vent-data/serve/us_fed_series.parquet'
  UNION ALL
  SELECT 'bea', series_id, name || ' (' || metric || ', ' || calculation || ')', CASE WHEN scale <> 0 THEN 'dollars or units' ELSE 'as named' END, CAST(NULL AS VARCHAR), first_table, CAST(NULL AS VARCHAR) FROM 's3://vent-data/serve/us_bea_series.parquet'
)
SELECT source, series_id, name, unit, frequency, first_period, last_period
FROM s
WHERE ($source = '' OR source = lower($source)) AND ($frequency = '' OR frequency = lower($frequency) OR source = 'bea')
  AND lower(name) LIKE '%' || replace(lower(trim($q)), ' ', '%') || '%'
ORDER BY length(name), series_id
LIMIT $n;
