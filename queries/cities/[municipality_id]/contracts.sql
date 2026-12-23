-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Contracts of a city of São Paulo state that end from today on, the soonest first:
-- what the city will likely buy again, who has it now and for how much. Contracts
-- signed since 2018 and up to December 2025; what was extended or signed after is
-- not here. All cities but the capital. Data from the state audit court (TCE-SP).

-- The city's IBGE code, 7 digits (cities/search finds it); 3520509 is Indaiatuba.
PARAM municipality_id INT;
-- Words in what was contracted, in Portuguese, accents and case aside; '' for any.
PARAM q STRING DEFAULT '';
-- How many days ahead.
PARAM days INT DEFAULT 365;
-- How many contracts to answer.
PARAM n INT DEFAULT 30;

SELECT ends_on, body, coalesce(subject, tender_subject) AS subject, supplier, supplier_id, brl, method, signed_on, starts_on, number, number_year, tender_id
FROM 's3://vent-data/lake/sp_contract_terms.parquet'
WHERE municipality_id = $municipality_id AND ends_on >= current_date AND ends_on <= current_date + INTERVAL ($days) DAY
  AND upper(strip_accents(coalesce(subject, tender_subject, ''))) LIKE '%' || upper(strip_accents($q)) || '%'
ORDER BY ends_on, body, number
LIMIT $n;
