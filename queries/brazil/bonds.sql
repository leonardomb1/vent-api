-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Tesouro Direto today: every bond on sale, its rate and price on the latest
-- day, and its rate a month before. Data from Tesouro Transparente.

WITH t AS (SELECT * FROM 's3://vent-data/serve/tesouro.parquet'),
latest AS (SELECT max(date) AS d FROM t),
month_ago AS (
  SELECT bond, maturity, buy_rate_pct AS buy_rate_month_ago,
         row_number() OVER (PARTITION BY bond, maturity ORDER BY date DESC) AS rn
  FROM t WHERE date <= (SELECT d FROM latest) - INTERVAL 30 DAY
)
SELECT t.date, t.bond, t.maturity, t.buy_rate_pct, t.sell_rate_pct, t.buy_price, t.sell_price,
       m.buy_rate_month_ago
FROM t
JOIN latest ON t.date = latest.d
LEFT JOIN month_ago m ON m.bond = t.bond AND m.maturity = t.maturity AND m.rn = 1
ORDER BY t.bond, t.maturity;
