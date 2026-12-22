-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The electricity bill's tariff flag each month (green, yellow, red 1, red 2,
-- scarcity) and what it added, in R$ per MWh. Data from ANEEL (ODbL).

-- How many months to answer.
PARAM n INT DEFAULT 24;

SELECT month, flag, extra_brl_mwh FROM 's3://vent-data/serve/aneel_flags.parquet' ORDER BY month DESC LIMIT $n;
