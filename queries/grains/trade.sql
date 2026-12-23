-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Brazil's exports or imports of a grain, soy meal or soy oil since 1997, by month, year,
-- country or state: tonnes, dollars and the average price a tonne. MDIC (Comex Stat).

-- soybeans, soybean meal, soybean oil, corn, wheat, rice or beans.
PARAM product STRING DEFAULT 'soybeans';
-- export or import.
PARAM flow STRING DEFAULT 'export';
-- year, month, country or state: what each line is.
PARAM by STRING DEFAULT 'year';
-- Only this country, by its name in English, as China; empty for all.
PARAM country STRING DEFAULT '';
-- Only this state, as its two letters; empty for all.
PARAM uf STRING DEFAULT '';
-- The first year; with country or state, lines add up from it on.
PARAM from_year INT DEFAULT 2020;
-- How many lines to answer.
PARAM n INT DEFAULT 100;

WITH a AS (
  SELECT CASE lower($by) WHEN 'month' THEN substr(CAST(month AS VARCHAR), 1, 7) WHEN 'country' THEN country WHEN 'state' THEN uf ELSE CAST(year(month) AS VARCHAR) END AS line,
         tonnes, usd, month
  FROM 's3://vent-data/serve/brazil_grain_trade.parquet'
  WHERE product = lower($product) AND flow = lower($flow) AND month >= make_date($from_year, 1, 1) AND ($uf = '' OR uf = upper($uf)) AND ($country = '' OR lower(country) = lower($country))
)
SELECT line, round(sum(tonnes), 1) AS tonnes, sum(usd) AS usd, round(sum(usd) / NULLIF(sum(tonnes), 0), 2) AS usd_tonne, min(month) AS from_month, max(month) AS to_month
FROM a GROUP BY line
ORDER BY CASE WHEN lower($by) IN ('country', 'state') THEN sum(tonnes) END DESC, line DESC
LIMIT $n;
