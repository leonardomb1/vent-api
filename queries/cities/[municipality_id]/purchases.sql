-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What a city of São Paulo state bought in a year, by the words in each purchase's
-- description, largest first: how it was bought, from whom and for how much was
-- committed. Good for past prices and for who won before. All cities but the
-- capital, since 2008. Data from the state audit court (TCE-SP).

-- The city's IBGE code, 7 digits (cities/search finds it); 3520509 is Indaiatuba.
PARAM municipality_id INT;
-- Words in the description, in Portuguese, accents and case aside; '' for any.
PARAM q STRING DEFAULT '';
-- The year.
PARAM year INT DEFAULT 2026;
-- How many purchases to answer.
PARAM n INT DEFAULT 30;

SELECT spent_on, body, supplier, supplier_id, brl AS committed_brl, method, purpose, item, description, commitment
FROM 's3://vent-data/serve/sp_city_spending/${year}.parquet'
WHERE municipality_id = $municipality_id AND stage = 'committed' AND NOT payroll AND NOT between_bodies
  AND upper(strip_accents(description)) LIKE '%' || upper(strip_accents($q)) || '%'
ORDER BY brl DESC, commitment
LIMIT $n;
