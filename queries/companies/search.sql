-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Finds Brazilian listed companies (those filing statements with CVM in the last
-- two years) by name or CNPJ: each match's CNPJ, CVM code, name and its latest
-- annual and quarterly filing dates. Use the CNPJ with
-- companies/<cnpj>/statements.

-- Words in the company's name, or its CNPJ (with or without punctuation).
PARAM q STRING;
-- How many companies to answer.
PARAM n INT DEFAULT 20;

SELECT cnpj, max(cvm_code) AS cvm_code, max(company) AS company,
       max(CASE WHEN filing = 'DFP' THEN ref_date END) AS latest_annual,
       max(CASE WHEN filing = 'ITR' THEN ref_date END) AS latest_quarterly
FROM 's3://vent-data/serve/cvm_statements.parquet'
WHERE ref_date >= current_date - INTERVAL 2 YEAR
  AND (upper(company) LIKE '%' || upper($q) || '%' OR cnpj = translate($q, './- ', ''))
GROUP BY cnpj
ORDER BY company
LIMIT $n;
