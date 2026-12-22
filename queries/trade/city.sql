-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What a Brazilian city's companies exported or imported in a year, by product
-- group (the code's first 4 digits), largest first, and to or from where. A city
-- here is where the exporting or importing company is, not where the goods were
-- made. Data from MDIC (Comex Stat) and IBGE.

-- The city's name.
PARAM city STRING DEFAULT 'Indaiatuba';
-- The state, as its two letters.
PARAM uf STRING DEFAULT 'SP';
-- export or import.
PARAM flow STRING DEFAULT 'export';
-- The year, from 1997.
PARAM year INT DEFAULT 2026;
-- How many groups to answer.
PARAM n INT DEFAULT 20;

WITH m AS (
  SELECT municipality_id FROM 's3://vent-data/serve/municipalities.parquet'
  WHERE uf = upper($uf) AND strip_accents(lower(municipality)) = strip_accents(lower($city))
),
t AS (
  SELECT c.sh4, c.country_code, sum(c.usd) AS usd, sum(c.kg) AS kg
  FROM 's3://vent-data/serve/trade_cities/${year}.parquet' c
  WHERE c.municipality_id IN (SELECT municipality_id FROM m) AND c.flow = lower($flow)
  GROUP BY c.sh4, c.country_code
),
g AS (
  SELECT sh4, sum(usd) AS usd, sum(kg) AS kg FROM t GROUP BY sh4
),
best AS (
  SELECT t.sh4, n.name_en AS country, row_number() OVER (PARTITION BY t.sh4 ORDER BY t.usd DESC) AS r
  FROM t LEFT JOIN 's3://vent-data/serve/trade_country_names.parquet' n ON n.country_code = t.country_code
),
names AS (
  SELECT sh4, max(sh4_en) AS product, max(sh4_pt) AS produto FROM 's3://vent-data/serve/trade_ncm.parquet' GROUP BY sh4
)
SELECT g.sh4, names.product, names.produto, g.usd, CAST(round(g.kg / 1000.0, 1) AS DOUBLE) AS tonnes,
       CAST(round(100.0 * g.usd / NULLIF(sum(g.usd) OVER (), 0), 1) AS DOUBLE) AS share_pct,
       b.country AS main_country
FROM g
LEFT JOIN names ON names.sh4 = g.sh4
LEFT JOIN best b ON b.sh4 = g.sh4 AND b.r = 1
ORDER BY g.usd DESC
LIMIT $n;
