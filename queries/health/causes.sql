-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Finds diseases and other causes by name, in Portuguese, or by code: their ICD-10
-- codes, those of 3 characters being what the other health endpoints take. DATASUS.

-- Words in the name, accents and case aside, or the start of a code.
PARAM q STRING DEFAULT 'infarto';
-- 3 for the codes the other endpoints take, 4 for their parts, 0 for both.
PARAM characters INT DEFAULT 3;
-- How many to answer.
PARAM n INT DEFAULT 50;

SELECT code, name, characters
FROM 's3://vent-data/serve/disease_codes.parquet'
WHERE (upper(name) LIKE '%' || upper(strip_accents($q)) || '%' OR code LIKE upper($q) || '%') AND ($characters = 0 OR characters = $characters)
ORDER BY code
LIMIT $n;
