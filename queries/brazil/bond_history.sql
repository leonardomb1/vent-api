-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One Tesouro Direto bond type's buy rate over time, each maturity apart.

-- The bond type, as brazil/bonds names it, such as Tesouro IPCA+ or Tesouro Selic.
PARAM bond STRING DEFAULT 'Tesouro IPCA+';
-- How many days back.
PARAM days INT DEFAULT 365;

SELECT date, maturity, buy_rate_pct, buy_price
FROM 's3://vent-data/serve/tesouro.parquet'
WHERE bond = $bond AND date >= current_date - INTERVAL ($days) DAY
ORDER BY maturity, date;
