-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The countries Brazil sold a product to, or bought it from, in a year, largest
-- first: dollars, tonnes, average price and share. Data from MDIC (Comex Stat).

-- The product's code, or its first digits for a group; empty for everything.
PARAM ncm STRING DEFAULT '1201';
-- export or import.
PARAM flow STRING DEFAULT 'export';
-- The year, from 1997.
PARAM year INT DEFAULT 2026;
-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';
-- How many countries to answer.
PARAM n INT DEFAULT 20;

WITH t AS (
  SELECT country_code, sum(usd) AS usd, sum(kg) AS kg
  FROM 's3://vent-data/serve/trade_monthly/${year}.parquet'
  WHERE ($ncm = '' OR ncm LIKE $ncm || '%') AND flow = lower($flow) AND ($uf = '' OR uf = upper($uf))
  GROUP BY country_code
)
SELECT c.name_en AS country, c.name_pt AS pais, t.usd, CAST(round(t.kg / 1000.0, 1) AS DOUBLE) AS tonnes,
       CAST(round(1000.0 * t.usd / NULLIF(t.kg, 0), 2) AS DOUBLE) AS usd_per_tonne,
       CAST(round(100.0 * t.usd / NULLIF(sum(t.usd) OVER (), 0), 1) AS DOUBLE) AS share_pct
FROM t LEFT JOIN 's3://vent-data/serve/trade_country_names.parquet' c ON c.country_code = t.country_code
ORDER BY t.usd DESC
LIMIT $n;
