-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What a product pays to enter Brazil and the US: Brazil's rate now and where it
-- comes from, beside the US general rate of the same 6 digits. Brazil's leaves out
-- trade agreements (Mercosur pays nothing) and other taxes; the US's leaves out the
-- duties added since 2018, which us/trade_products shows as really paid. Data from
-- Gecex (MDIC) and the USITC.

-- Words in the product's Portuguese name, or the first digits of its code.
PARAM q STRING DEFAULT '0901';
-- How many products to answer.
PARAM n INT DEFAULT 30;

WITH us AS (
  SELECT substr(code, 1, 6) AS hs6, min(general_pct) AS lowest, max(general_pct) AS highest, count(DISTINCT general) AS rates, min(general) AS one
  FROM 's3://vent-data/serve/us_import_tariffs.parquet' WHERE digits >= 8 AND NOT added_duty AND general IS NOT NULL
  GROUP BY substr(code, 1, 6)
)
SELECT b.ncm, COALESCE(n.name_pt, b.name) AS name, b.in_force_pct AS brazil_pct, b.in_force_from AS brazil_rate_from, b.common_pct AS mercosur_common_pct, b.exceptions AS brazil_exceptions,
       CASE WHEN us.rates = 1 THEN us.one WHEN us.lowest IS NOT NULL THEN CAST(us.lowest AS VARCHAR) || '% to ' || CAST(us.highest AS VARCHAR) || '%' ELSE 'see us_import_tariffs' END AS us_general_rate
FROM 's3://vent-data/serve/br_import_tariffs.parquet' b
LEFT JOIN 's3://vent-data/serve/trade_ncm.parquet' n ON n.ncm = b.ncm
LEFT JOIN us ON us.hs6 = substr(b.ncm, 1, 6)
WHERE b.ncm LIKE translate($q, '.', '') || '%' OR strip_accents(lower(COALESCE(n.name_pt, b.name))) LIKE '%' || strip_accents(lower($q)) || '%'
ORDER BY b.ncm
LIMIT $n;
