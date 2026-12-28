-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Norway's oil and gas fields by what they produced in the last twelve months: who
-- runs and owns each, what is left in it. Millions of m3 of oil equivalents. Data
-- from the Norwegian Offshore Directorate (NLOD).

-- How many fields to answer.
PARAM n INT DEFAULT 25;

LET last_month = (SELECT max(month) FROM 's3://vent-data/serve/norway_oil_production.parquet');

WITH p AS (
  SELECT field_id, sum(oil_equivalent_million_m3) AS last_12_months, sum(oil_million_m3) AS oil, sum(gas_billion_m3) AS gas
  FROM 's3://vent-data/serve/norway_oil_production.parquet' WHERE month > $last_month - INTERVAL 12 MONTH GROUP BY field_id
),
o AS (SELECT field_id, string_agg(company || ' ' || CAST(round(share_pct, 1) AS VARCHAR) || '%', ', ' ORDER BY share_pct DESC) AS owners FROM 's3://vent-data/serve/norway_oil_owners.parquet' GROUP BY field_id)
SELECT f.field, f.operator, f.sea, f.discovered, p.last_12_months, p.oil AS oil_million_m3, p.gas AS gas_billion_m3, f.oil_equivalent_left_million_m3, o.owners
FROM p JOIN 's3://vent-data/serve/norway_oil_fields.parquet' f ON f.field_id = p.field_id LEFT JOIN o ON o.field_id = p.field_id
WHERE p.last_12_months > 0
ORDER BY p.last_12_months DESC
LIMIT $n;
