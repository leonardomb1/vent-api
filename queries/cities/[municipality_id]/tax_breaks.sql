-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The tax breaks a city offers to businesses: which tax, how much, for how long and
-- on what condition. Indaiatuba (3520509) alone for now: PROINDE, by its law of 2022
-- as changed in 2023 and 2024. They are asked for at the city before the works start.

-- The city's IBGE code, 7 digits: 3520509 is Indaiatuba.
PARAM municipality_id INT;

SELECT program, who, tax, relief, years, condition, law
FROM 's3://vent-data/serve/city_tax_breaks.parquet'
WHERE municipality_id = $municipality_id
ORDER BY who, years DESC NULLS LAST, tax;
