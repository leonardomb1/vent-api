-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Which cities of São Paulo state buy from a company, and what each paid it by
-- year since 2008, all its branches added up: a competitor's clients, or a
-- supplier's record. All cities but the capital. Data from the state audit court
-- (TCE-SP), as each city sent it.

-- Any of the company's CNPJs, or its first 8 characters.
PARAM cnpj STRING;
-- From this year on.
PARAM since INT DEFAULT 2024;
-- How many rows to answer.
PARAM n INT DEFAULT 100;

SELECT year, municipality_id, municipality, max(supplier) AS supplier, sum(paid_brl) AS paid_brl, sum(committed_brl) AS committed_brl, sum(payments) AS payments, max(last_paid_on) AS last_paid_on
FROM 's3://vent-data/serve/sp_city_suppliers.parquet'
WHERE supplier_id >= substr(translate(upper($cnpj), './- ', ''), 1, 8) AND supplier_id < substr(translate(upper($cnpj), './- ', ''), 1, 8) || '~'
  AND supplier_kind = 'company' AND year >= $since
GROUP BY year, municipality_id, municipality
ORDER BY year DESC, paid_brl DESC
LIMIT $n;
