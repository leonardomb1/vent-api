-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One investment fund class from the CVM registry: its name, type,
-- classifications, status and dates, the fund it belongs to and that fund's
-- administrator, its managers, custodians and controllers, and its latest daily
-- report of the last 45 days (quota, net assets, shareholders). The CNPJ is the
-- class's 14 digits.

-- The fund class's CNPJ, 14 digits.
PARAM cnpj STRING;

SELECT * FROM 's3://vent-data/serve/cvm_fund_pages.parquet' WHERE cnpj = $cnpj;
