-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One Norwegian company by its number (organisasjonsnummer): what it is and does,
-- staff, capital, whether it is bankrupt or closing, how many places it works at,
-- and what it won of public contracts published in the EU's journal since 2024.
-- Data from Brønnøysundregistrene (NLOD) and TED.

-- The nine digits.
PARAM org_number BIGINT DEFAULT 923609016;

WITH c AS (SELECT * EXCEPT (fetched_at) FROM 's3://vent-data/serve/norway_companies.parquet' WHERE org_number = $org_number),
w AS (SELECT count(*) AS workplaces, count(DISTINCT municipality_id) AS municipalities FROM 's3://vent-data/serve/norway_workplaces.parquet' WHERE company_org_number = $org_number),
a AS (
  SELECT count(*) AS public_contracts, sum(CASE WHEN summable THEN share_eur END) AS public_contracts_eur
  FROM 's3://vent-data/serve/eu_awards/' WHERE winner_country = 'NO' AND replace(winner_id, ' ', '') = CAST($org_number AS VARCHAR)
)
SELECT c.*, w.workplaces, w.municipalities AS workplace_municipalities, a.public_contracts, a.public_contracts_eur
FROM c CROSS JOIN w CROSS JOIN a;
