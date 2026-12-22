-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Finds investment fund classes (CVM registry, under CVM 175) by name or CNPJ:
-- each match's CNPJ, name, type, classification, status, administrator and
-- latest net assets, largest first. Use the CNPJ with funds/<cnpj> and
-- funds/<cnpj>/quotes.

-- Words in the fund's name, or its CNPJ (with or without punctuation).
PARAM q STRING;
-- How many funds to answer.
PARAM n INT DEFAULT 20;

SELECT c.cnpj, c.name, c.class_type, c.classification, c.anbima_classification, c.status,
       f.administrator, c.net_assets, c.net_assets_on
FROM 's3://vent-data/serve/cvm_fund_classes.parquet' c
LEFT JOIN 's3://vent-data/serve/cvm_funds.parquet' f ON f.fund_id = c.fund_id
WHERE upper(c.name) LIKE '%' || upper($q) || '%' OR c.cnpj = translate($q, './- ', '')
ORDER BY c.net_assets DESC NULLS LAST
LIMIT $n;
