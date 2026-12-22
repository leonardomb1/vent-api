-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Who a city of São Paulo state buys from, by what it paid them in a year, payroll
-- and moves between its own bodies left out: its suppliers, hospitals and
-- charities it funds, power and water companies. A company's branches are added
-- up. All cities but the capital, since 2008. Data from the state audit court
-- (TCE-SP), as each city sent it.

-- The city's IBGE code, 7 digits (cities/search finds it); 3520509 is Indaiatuba.
PARAM municipality_id INT;
-- The year; the current one runs a month or two behind.
PARAM year INT DEFAULT 2026;
-- How many suppliers to answer.
PARAM n INT DEFAULT 30;

SELECT CASE WHEN supplier_kind = 'company' THEN substr(supplier_id, 1, 8) ELSE supplier_id END AS supplier_root, max(supplier) AS supplier, supplier_kind,
       sum(paid_brl) AS paid_brl, sum(committed_brl) AS committed_brl, sum(payments) AS payments, max(last_paid_on) AS last_paid_on, count(DISTINCT body) AS bodies
FROM 's3://vent-data/serve/sp_city_suppliers.parquet'
WHERE municipality_id = $municipality_id AND year = $year
GROUP BY CASE WHEN supplier_kind = 'company' THEN substr(supplier_id, 1, 8) ELSE supplier_id END, CASE WHEN supplier_kind = 'company' THEN '' ELSE supplier END, supplier_kind
ORDER BY paid_brl DESC
LIMIT $n;
