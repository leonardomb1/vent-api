-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Finds the code (NCM, 8 digits) of a traded product by words in its Portuguese
-- or English name, with what Brazil exported and imported of it in the last 12
-- months, most traded first. Use the code, or its first 2, 4 or 6 digits for a
-- wider group, in the other trade endpoints. Data from MDIC (Comex Stat).

-- Words in the name, or the first digits of the code.
PARAM q STRING DEFAULT 'soja';
-- How many products to answer.
PARAM n INT DEFAULT 20;

WITH p AS (
  SELECT ncm, sum(CASE WHEN flow = 'export' THEN usd ELSE 0 END) AS exports, sum(CASE WHEN flow = 'import' THEN usd ELSE 0 END) AS imports
  FROM 's3://vent-data/serve/trade_products.parquet'
  WHERE month >= current_date - INTERVAL 12 MONTH
  GROUP BY ncm
)
SELECT c.ncm, c.name_pt, c.name_en, c.sh4, c.sh4_en,
       CAST(round(COALESCE(p.exports, 0) / 1e6, 2) AS DOUBLE) AS exports_usd_million,
       CAST(round(COALESCE(p.imports, 0) / 1e6, 2) AS DOUBLE) AS imports_usd_million
FROM 's3://vent-data/serve/trade_ncm.parquet' c
LEFT JOIN p ON p.ncm = c.ncm
WHERE c.ncm LIKE $q || '%'
   OR strip_accents(lower(c.name_pt)) LIKE '%' || strip_accents(lower($q)) || '%' OR lower(c.name_en) LIKE '%' || lower($q) || '%'
   OR strip_accents(lower(c.sh4_pt)) LIKE '%' || strip_accents(lower($q)) || '%' OR lower(c.sh4_en) LIKE '%' || lower($q) || '%'
ORDER BY COALESCE(p.exports, 0) + COALESCE(p.imports, 0) DESC, c.ncm
LIMIT $n;
