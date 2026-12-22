-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What one supplier sells to Brazilian governments (PNCP): its contracts, latest
-- first, with the buyer, what for, value and term. A company's branches all
-- count; a person is found by CPF.

-- Any of the supplier's CNPJs, or its first 8 characters; or a person's CPF, 11 digits.
PARAM cnpj STRING;
-- How many contracts to answer.
PARAM n INT DEFAULT 50;

SELECT published_on, signed_on, buyer, buyer_level, municipality, uf, kind, category, subject, total_brl, starts_on, ends_on, supplier_id, supplier, contract_id
FROM 's3://vent-data/serve/public_contracts.parquet'
WHERE supplier_id >= substr(translate(upper($cnpj), './- ', ''), 1, 8) AND supplier_id < substr(translate(upper($cnpj), './- ', ''), 1, 8) || '~'
  AND (supplier_id = translate($cnpj, './- ', '') OR (length(translate($cnpj, './- ', '')) <> 11 AND supplier_kind = 'PJ'))
ORDER BY published_on DESC, contract_id
LIMIT $n;
