-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What the US buys from or sells to one country, or all, in a year, by product:
-- dollars and the average duty. Its 6-digit codes are the same as the first 6 of
-- Brazil's in trade/top and trade/partners. Data from the US Census Bureau.

-- import or export, as the US sees it.
PARAM flow STRING DEFAULT 'import';
-- The country's name in English; empty for all.
PARAM country STRING DEFAULT 'Brazil';
-- The year, from 2013; the year in progress stops at `last_month`.
PARAM year INT DEFAULT 2026;
-- The first digits of the code, as 09 or 0901; empty for all.
PARAM code STRING DEFAULT '';
-- 2, 4 or 6: how fine the products are.
PARAM digits INT DEFAULT 4;
-- How many products to answer.
PARAM n INT DEFAULT 20;

WITH k AS (
  SELECT country_code FROM 's3://vent-data/serve/us_trade_country_names.parquet' WHERE lower(country) = lower($country)
),
t AS (
  SELECT substr(m.code, 1, $digits) AS code, sum(m.usd) AS usd, sum(m.released_usd) AS released, sum(m.duty_usd) AS duty, max(m.month) AS last_month
  FROM 's3://vent-data/serve/us_trade_monthly/${year}.parquet' m
  WHERE m.flow = lower($flow) AND ($code = '' OR m.code LIKE $code || '%') AND ($country = '' OR m.country_code IN (SELECT country_code FROM k))
  GROUP BY substr(m.code, 1, $digits)
)
SELECT t.code, c.name AS product, t.usd, CAST(round(100.0 * t.usd / NULLIF(sum(t.usd) OVER (), 0), 1) AS DOUBLE) AS share_pct,
       CAST(round(100.0 * t.duty / NULLIF(t.released, 0), 1) AS DOUBLE) AS average_duty_pct, t.last_month
FROM t LEFT JOIN 's3://vent-data/serve/us_trade_codes.parquet' c ON c.code = t.code
ORDER BY t.usd DESC
LIMIT $n;
