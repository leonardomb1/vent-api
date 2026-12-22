-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What one Brazilian port, airport or border handles, by product group and main
-- country, in a year. Data from MDIC (Comex Stat).

-- Words in the office's name: 'PORTO DE SANTOS', PARANAGUA, VIRACOPOS, GUARULHOS.
PARAM office STRING DEFAULT 'PORTO DE SANTOS';
-- export or import.
PARAM flow STRING DEFAULT 'export';
-- The year, from 1997.
PARAM year INT DEFAULT 2026;
-- How many groups to answer.
PARAM n INT DEFAULT 20;

WITH t AS (
  SELECT sh4, country_code, sum(usd) AS usd, sum(kg) AS kg FROM 's3://vent-data/serve/trade_ports/${year}.parquet'
  WHERE flow = lower($flow) AND office LIKE '%' || strip_accents(upper($office)) || '%'
  GROUP BY sh4, country_code
),
g AS (SELECT sh4, sum(usd) AS usd, sum(kg) AS kg FROM t GROUP BY sh4),
b AS (SELECT sh4, country_code, row_number() OVER (PARTITION BY sh4 ORDER BY usd DESC) AS r FROM t),
names AS (SELECT sh4, max(sh4_en) AS product, max(sh4_pt) AS produto FROM 's3://vent-data/serve/trade_ncm.parquet' GROUP BY sh4)
SELECT g.sh4, names.product, names.produto, CAST(round(g.usd / 1e6, 1) AS DOUBLE) AS usd_million, CAST(round(g.kg / 1000.0, 0) AS DOUBLE) AS tonnes,
       CAST(round(100.0 * g.usd / sum(g.usd) OVER (), 1) AS DOUBLE) AS share_pct, c.name_en AS main_country
FROM g LEFT JOIN names ON names.sh4 = g.sh4 LEFT JOIN b ON b.sh4 = g.sh4 AND b.r = 1
LEFT JOIN 's3://vent-data/serve/trade_country_names.parquet' c ON c.country_code = b.country_code
ORDER BY g.usd DESC
LIMIT $n;
