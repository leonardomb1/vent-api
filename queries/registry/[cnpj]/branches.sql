-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Every establishment of one Brazilian company, head office first: each one's
-- CNPJ, trade name, status, opening day, activity and city.

-- Any of the company's CNPJs, or its first 8 characters.
PARAM cnpj STRING;
-- Only those active.
PARAM active_only BOOL DEFAULT true;
-- How many to answer.
PARAM n INT DEFAULT 100;

SELECT cnpj, head_office, trade_name, status, status_on, opened_on, activity_code, activity, municipality_id, municipality, uf, district, street, number, phone, email
FROM 's3://vent-data/serve/cnpj_establishments.parquet'
WHERE cnpj_root = substr(translate(upper($cnpj), './- ', ''), 1, 8) AND (NOT $active_only OR status = 'active')
ORDER BY head_office DESC, cnpj
LIMIT $n;
