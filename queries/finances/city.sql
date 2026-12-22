-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- A Brazilian city's or state's finances year by year since 2014: revenue, own taxes,
-- transfers from other governments, spending as committed and paid, on health,
-- education, policing and social care, payroll, investment, debt service, loans owed
-- and cash, in reais of the year. As it reported them to the Treasury (Siconfi),
-- not audited; a year it did not report is missing, and one whose revenue is far from
-- its spending is marked doubtful.

-- The city's IBGE code, from cities/search, or the state's two-digit one.
PARAM municipality_id INT DEFAULT 3550308;

SELECT year, body, uf, people, revenue_brl, own_taxes_brl, transfers_brl, spent_brl, paid_brl, round(revenue_brl - spent_brl, 2) AS balance_brl,
       health_brl, education_brl, policing_brl, social_care_brl, legislature_brl, payroll_brl, investment_brl, debt_service_brl, loans_brl, cash_brl,
       round(100 * own_taxes_brl / NULLIF(revenue_brl, 0), 1) AS own_taxes_pct, round(100 * payroll_brl / NULLIF(spent_brl, 0), 1) AS payroll_pct, round(spent_brl / NULLIF(people, 0), 2) AS spent_per_person_brl, doubtful
FROM 's3://vent-data/serve/city_finances.parquet'
WHERE body_id = $municipality_id
ORDER BY year DESC;
