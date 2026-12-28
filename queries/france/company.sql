-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One French company by its SIREN: what it is and does, its size, its head office,
-- how many places it has, and the public contracts it won in France. A sole trader
-- comes without a name or an address. Data from INSEE and decp.info (Licence
-- Ouverte).

-- The nine digits.
PARAM siren BIGINT DEFAULT 383474814;

WITH c AS (SELECT * EXCEPT (fetched_at) FROM 's3://vent-data/serve/france_companies.parquet' WHERE siren = $siren),
e AS (
  SELECT count(*) AS places, count(DISTINCT commune_id) AS communes, max(CASE WHEN head_office THEN address END) AS address, max(CASE WHEN head_office THEN postal_code END) AS postal_code, max(CASE WHEN head_office THEN commune END) AS commune
  FROM 's3://vent-data/serve/france_establishments.parquet' WHERE siren = $siren
),
p AS (SELECT count(*) AS public_contracts, sum(CASE WHEN summable THEN share_eur END) AS public_contracts_eur, max(signed) AS last_public_contract FROM 's3://vent-data/serve/france_public_contracts.parquet' WHERE winner_siren = $siren)
SELECT c.*, a.name AS activity, e.address, e.postal_code, e.commune, e.places, e.communes, p.public_contracts, p.public_contracts_eur, p.last_public_contract
FROM c CROSS JOIN e CROSS JOIN p LEFT JOIN 's3://vent-data/serve/nace_activities.parquet' a ON a.version = 2008 AND a.code = substr(c.activity_code, 1, 5);
