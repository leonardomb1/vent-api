-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Who the US sells to and buys from, by country, in the last 12 months it has or a
-- given year: dollars, the balance, and the average duty charged on what each
-- country sells there. Data from the US Census Bureau.

-- The year, from 2013; 0 for the last 12 months.
PARAM year INT DEFAULT 0;
-- How many countries to answer.
PARAM n INT DEFAULT 25;

WITH c AS (SELECT * FROM 's3://vent-data/serve/us_trade_countries.parquet'),
last AS (SELECT max(month) AS month FROM c),
t AS (
  SELECT c.country_code, sum(CASE WHEN c.flow = 'export' THEN c.usd ELSE 0 END) AS exports, sum(CASE WHEN c.flow = 'import' THEN c.usd ELSE 0 END) AS imports,
         sum(c.released_usd) AS released, sum(c.duty_usd) AS duty
  FROM c CROSS JOIN last
  WHERE CASE WHEN $year = 0 THEN c.month > last.month - INTERVAL 12 MONTH ELSE year(c.month) = $year END
  GROUP BY c.country_code
)
SELECT n.country, CAST(round(t.exports / 1e9, 2) AS DOUBLE) AS us_exports_usd_billion, CAST(round(t.imports / 1e9, 2) AS DOUBLE) AS us_imports_usd_billion,
       CAST(round((t.exports - t.imports) / 1e9, 2) AS DOUBLE) AS balance_usd_billion,
       CAST(round(100.0 * t.duty / NULLIF(t.released, 0), 1) AS DOUBLE) AS average_duty_pct, t.country_code
FROM t LEFT JOIN 's3://vent-data/serve/us_trade_country_names.parquet' n ON n.country_code = t.country_code
ORDER BY t.exports + t.imports DESC
LIMIT $n;
