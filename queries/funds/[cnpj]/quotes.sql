-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- An investment fund class's daily report from CVM, day by day: quota, net
-- assets, the day's inflows, outflows and net flow, shareholders, and the
-- quota's change from the day before (its daily return, before taxes). The CNPJ
-- is the class's 14 digits; a class with subclasses reports each apart.

-- The fund class's CNPJ, 14 digits.
PARAM cnpj STRING;
-- How many days back.
PARAM days INT DEFAULT 90;
-- The subclass, as CVM names it; '' for the class itself.
PARAM subclass STRING DEFAULT '';

WITH q AS (
  SELECT date, quota, net_assets, inflows, outflows, shareholders
  FROM 's3://vent-data/serve/cvm_fund_quotes_by_fund.parquet'
  WHERE cnpj_id = try_cast($cnpj AS BIGINT) AND cnpj = $cnpj AND subclass = $subclass AND date >= current_date - INTERVAL ($days + 10) DAY
),
r AS (
  SELECT date, quota, net_assets, inflows, outflows, inflows - outflows AS net_flow, shareholders,
         CAST(round(100 * (CAST(quota AS DOUBLE) / CAST(lag(quota) OVER (ORDER BY date) AS DOUBLE) - 1), 4) AS DOUBLE) AS return_pct
  FROM q
)
SELECT * FROM r WHERE date >= current_date - INTERVAL ($days) DAY ORDER BY date;
