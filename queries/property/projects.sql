-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Minha Casa Minha Vida's subsidised housing developments in a state or city:
-- name, address, builder, homes contracted and delivered, value and status,
-- newest first (Ministério das Cidades).

-- The city's IBGE code, 7 digits, as property/cities gives it; 0 for the state.
PARAM city INT DEFAULT 0;
-- The state, as its two letters, when no city is given.
PARAM uf STRING DEFAULT 'SP';
-- How many developments to answer.
PARAM n INT DEFAULT 50;

SELECT p.signed_on, m.municipality, p.uf, p.project, p.programme, p.status, p.homes, p.homes_delivered,
       p.contracted_brl, p.builder, p.address, p.cep, p.finished_on
FROM 's3://vent-data/serve/mcmv_projects.parquet' p
LEFT JOIN 's3://vent-data/serve/municipalities.parquet' m ON m.municipality_id = p.municipality_id
WHERE ($city > 0 AND p.municipality_id = $city) OR ($city = 0 AND p.uf = upper($uf))
ORDER BY p.signed_on DESC, p.project
LIMIT $n;
