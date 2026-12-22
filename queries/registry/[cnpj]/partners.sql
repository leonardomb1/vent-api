-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Who is behind one Brazilian company: its partners, directors and
-- administrators, people and companies, each one's role, since when and age
-- band, from the Receita Federal's registry. CPFs come masked by the Receita. A
-- sole trader has none: the owner is the company itself.

-- Any of the company's CNPJs, or its first 8 characters.
PARAM cnpj STRING;
-- How many to answer.
PARAM n INT DEFAULT 200;

SELECT company, partner, partner_kind, partner_id, role, since, age, country, representative, representative_role, as_of
FROM 's3://vent-data/serve/cnpj_partners.parquet'
WHERE cnpj_root = substr(translate(upper($cnpj), './- ', ''), 1, 8)
ORDER BY since, partner
LIMIT $n;
