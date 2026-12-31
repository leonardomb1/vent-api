-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Finds Brazilian listed companies (those filing statements with CVM in the last
-- two years) by name or CNPJ: each match's CNPJ, CVM code, name and its latest
-- annual and quarterly filing dates. Use the CNPJ with
-- companies/<cnpj>/statements.

-- Words in the company's name, with or without accents, or its CNPJ (with or
-- without punctuation).
PARAM q STRING;
-- How many companies to answer.
PARAM n INT DEFAULT 20;

SELECT cnpj, cvm_code, company, latest_annual, latest_quarterly
FROM 's3://vent-data/serve/cvm_companies.parquet'
WHERE greatest(COALESCE(latest_annual, latest_quarterly), COALESCE(latest_quarterly, latest_annual)) >= current_date - INTERVAL 2 YEAR
  AND (upper(strip_accents(company)) LIKE '%' || upper(strip_accents($q)) || '%' OR cnpj = translate($q, './- ', ''))
ORDER BY company
LIMIT $n;
