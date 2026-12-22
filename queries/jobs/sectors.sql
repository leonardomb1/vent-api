-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Which parts of the economy are hiring in Brazil, a state or a city: hires,
-- dismissals and their balance over the last months, and the pay of those hired,
-- best balance first. Labour ministry (Novo CAGED).

-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';
-- The city's IBGE code, from cities/search; 0 for the whole state or country.
PARAM municipality_id INT DEFAULT 0;
-- How many of the latest months to add up.
PARAM months INT DEFAULT 12;

LET latest = (SELECT max(month) FROM 's3://vent-data/serve/jobs_city.parquet');

SELECT section, sector, sum(hires) AS hires, sum(dismissals) AS dismissals, sum(balance) AS balance,
       round(sum(hire_pay_brl * paid_hires) / NULLIF(sum(paid_hires), 0), 2) AS hire_pay_brl, min(month) AS from_month, max(month) AS to_month
FROM 's3://vent-data/serve/jobs_city.parquet'
WHERE month > $latest - INTERVAL ($months) MONTH AND ($municipality_id = 0 OR municipality_id = $municipality_id) AND ($uf = '' OR $municipality_id <> 0 OR uf = upper($uf))
GROUP BY section, sector
ORDER BY balance DESC;
