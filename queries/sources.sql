-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Where every answer comes from: each table, its rows, when it was last
-- refreshed and how far its data reaches, who publishes it and under what
-- terms. A table refreshed long ago means its source or its load is failing:
-- the last good data keeps being served. The counts come from a summary
-- rewritten every half hour (`summarized_at`).

SELECT table_name, endpoints, rows, data_reaches, last_refresh_utc,
       CAST(date_diff('minute', last_refresh_utc, now()) AS INT) AS minutes_since_refresh,
       expected_refresh, publisher, terms, summarized_at
FROM 's3://vent-data/serve/sources.parquet'
ORDER BY publisher, table_name;
