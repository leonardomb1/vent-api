-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The exchange rate between any two of some 40 currencies, day by day since 1999,
-- worked out through the euro: how much of `quote` one `base` buys. The European
-- Central Bank's reference rates, for information and not for transactions.

-- The currency, as USD, BRL, EUR, CNY or ARS where the ECB quotes it.
PARAM base STRING DEFAULT 'USD';
PARAM quote STRING DEFAULT 'BRL';
-- How many days to answer.
PARAM n INT DEFAULT 30;

WITH r AS (
  SELECT date, currency, per_euro FROM 's3://vent-data/serve/ecb_fx.parquet' WHERE currency IN (upper($base), upper($quote))
  UNION ALL
  SELECT DISTINCT date, 'EUR', CAST(1 AS DOUBLE) FROM 's3://vent-data/serve/ecb_fx.parquet' WHERE currency = 'USD' AND 'EUR' IN (upper($base), upper($quote))
)
SELECT b.date, CAST(round(q.per_euro / b.per_euro, 5) AS DOUBLE) AS rate
FROM r b JOIN r q ON q.date = b.date AND q.currency = upper($quote)
WHERE b.currency = upper($base)
ORDER BY b.date DESC
LIMIT $n;
