-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Each debt a Brazilian company has with the federal government or the workers'
-- severance fund (FGTS), as the federal debt office (PGFN) lists it: what for, since
-- when, how much with interest and fees, whether it is being collected, negotiated,
-- guaranteed or suspended by a court, and whether it is in court. No lines means PGFN
-- lists none, which is not proof of owing nothing. PGFN, each quarter.

-- The company's CNPJ, 14 digits, or its first 8; all its branches are answered.
PARAM cnpj STRING;
-- Also debts of others that it answers for, as co-responsible or joint debtor.
PARAM with_others BOOL DEFAULT true;
-- How many debts to answer, largest first.
PARAM n INT DEFAULT 100;

LET root = substr(translate(upper($cnpj), './- ', ''), 1, 8);

SELECT cnpj, name, uf, kind, role, brl, status, in_court, owed_for, registered_on, status_detail, debt_id, quarter
FROM 's3://vent-data/serve/federal_debts.parquet'
WHERE cnpj_root = $root AND ($with_others OR role = 'main')
ORDER BY brl DESC
LIMIT $n;
