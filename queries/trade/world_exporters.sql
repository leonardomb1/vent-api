-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Who sells or buys a product in the world: each country's dollars, tonnes, average
-- price and share of the world's trade in it, in one year; Brazil's rivals and
-- customers. Data from CEPII (BACI, Etalab open licence).

-- The product: a code of 4 or 6 digits, or its first 2 (1201 soy, 0901 coffee, 2601 iron ore, 0202 frozen beef).
PARAM product STRING DEFAULT '1201';
-- export for who sells, import for who buys.
PARAM flow STRING DEFAULT 'export';
-- Only what is sold to (or bought from) this country, as its three letters; empty for all.
PARAM partner STRING DEFAULT '';
-- The year, 2017 to 2024.
PARAM year INT DEFAULT 2024;
-- How many countries to answer.
PARAM n INT DEFAULT 20;

WITH t AS (
  SELECT CASE WHEN lower($flow) = 'import' THEN importer ELSE exporter END AS iso3, sum(usd) AS usd, sum(tonnes) AS tonnes
  FROM 's3://vent-data/serve/world_trade/${year}.parquet'
  WHERE hs6 >= $product AND hs6 < $product || 'A' AND ($partner = '' OR CASE WHEN lower($flow) = 'import' THEN exporter ELSE importer END = upper($partner))
  GROUP BY CASE WHEN lower($flow) = 'import' THEN importer ELSE exporter END
)
SELECT c.country, t.iso3, CAST(round(t.usd / 1e6, 1) AS DOUBLE) AS usd_million, CAST(round(t.tonnes, 0) AS DOUBLE) AS tonnes,
       CAST(round(t.usd / NULLIF(t.tonnes, 0), 2) AS DOUBLE) AS usd_per_tonne, CAST(round(100 * t.usd / NULLIF(sum(t.usd) OVER (), 0), 1) AS DOUBLE) AS share_pct
FROM t LEFT JOIN 's3://vent-data/serve/world_trade_country_names.parquet' c ON c.iso3 = t.iso3
ORDER BY t.usd DESC
LIMIT $n;
