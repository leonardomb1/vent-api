-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Official exchange rates (PTAX) of the Banco Central for one currency, day by
-- day: the closing buy and sell rates in reais and the parity against the
-- dollar, with the sell rate's change from the day before. Currencies: USD, EUR,
-- GBP, JPY, CHF, CAD, AUD, DKK, NOK, SEK.

-- The currency, as its ISO code.
PARAM currency STRING DEFAULT 'USD';
-- How many days back.
PARAM days INT DEFAULT 30;

WITH closing AS (
  SELECT date, buy_brl, sell_brl, buy_usd_parity, sell_usd_parity
  FROM 's3://vent-data/serve/ptax.parquet'
  WHERE currency = upper($currency) AND bulletin = 'Fechamento' AND date >= current_date - INTERVAL ($days + 7) DAY
),
changes AS (
  SELECT date, buy_brl, sell_brl, buy_usd_parity, sell_usd_parity,
         CAST(round(100 * (CAST(sell_brl AS DOUBLE) / CAST(lag(sell_brl) OVER (ORDER BY date) AS DOUBLE) - 1), 3) AS DOUBLE) AS sell_change_pct
  FROM closing
)
SELECT * FROM changes
WHERE date >= current_date - INTERVAL ($days) DAY
ORDER BY date;
