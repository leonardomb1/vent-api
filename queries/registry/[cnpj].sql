-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One Brazilian company establishment from the Receita Federal's registry
-- (CNPJ): the company, its legal nature, capital, size and tax regime (Simples,
-- MEI), and this establishment's status, opening day, activity, city,
-- address, telephones and e-mail, and any special situation, such as bankruptcy.
-- Any company or sole trader (is_person), not only listed ones; updated monthly.
-- registry/<cnpj>/partners has its partners.

-- The CNPJ, its 14 characters with or without punctuation, or the first 8 for the head office.
PARAM cnpj STRING;

WITH e AS (
  SELECT * FROM 's3://vent-data/serve/cnpj_establishments.parquet' WHERE cnpj_root = substr(translate(upper($cnpj), './- ', ''), 1, 8)
), c AS (
  SELECT * FROM 's3://vent-data/serve/cnpj_companies.parquet' WHERE cnpj_root = substr(translate(upper($cnpj), './- ', ''), 1, 8)
)
SELECT e.cnpj, e.head_office, c.company, e.trade_name, c.is_person, e.status, e.status_on, e.status_reason, e.opened_on,
       e.special_situation, e.special_situation_on,
       c.nature, c.capital_brl, c.size, c.simples, c.mei, c.responsible_role, c.government_body,
       e.activity_code, e.activity, e.other_activity_codes,
       e.municipality_id, e.municipality, e.uf, e.cep, e.district, e.street, e.number, e.complement, e.foreign_city, e.country,
       e.phone, e.phone_2, e.email, e.as_of
FROM e JOIN c ON c.cnpj_root = e.cnpj_root
WHERE e.cnpj = translate(upper($cnpj), './- ', '') OR (length(translate($cnpj, './- ', '')) = 8 AND e.head_office);
