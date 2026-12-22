-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What companies a person or a company has a part in, as partner, director or
-- administrator, by the start of the partner's name. Many people share a name:
-- the masked CPF (partner_id) tells them apart.

-- The partner's full name, or the start of it, accents and case aside.
PARAM name STRING;
-- The six digits a masked CPF shows, to keep one person of the name; '' for any.
PARAM cpf_digits STRING DEFAULT '';
-- How many to answer.
PARAM n INT DEFAULT 100;

SELECT partner, partner_id, partner_kind, age, cnpj_root, company, role, since, as_of
FROM 's3://vent-data/serve/cnpj_partners_by_name.parquet'
WHERE partner >= upper(strip_accents($name)) AND partner < upper(strip_accents($name)) || '~'
  AND ($cpf_digits = '' OR partner_id LIKE '%' || $cpf_digits || '%')
ORDER BY partner, cnpj_root
LIMIT $n;
