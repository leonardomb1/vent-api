-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Formal jobs won and lost month by month in Brazil, a state or a city: hires,
-- dismissals, the balance, the balance of the last 12 months, and the average monthly
-- pay of those hired. Late declarations still change the last year. Civil servants
-- and informal work are not in it. Labour ministry (Novo CAGED), since 2020.

-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';
-- The city's IBGE code, from cities/search; 0 for the whole state or country.
PARAM municipality_id INT DEFAULT 0;
-- One section of the economy, as its letter from jobs/sectors; empty for all.
PARAM section STRING DEFAULT '';
-- How many months to answer.
PARAM months INT DEFAULT 24;

WITH a AS (
  SELECT month, sum(hires) AS hires, sum(dismissals) AS dismissals, sum(balance) AS balance,
         round(sum(hire_pay_brl * paid_hires) / NULLIF(sum(paid_hires), 0), 2) AS hire_pay_brl
  FROM 's3://vent-data/serve/jobs_city.parquet'
  WHERE ($municipality_id = 0 OR municipality_id = $municipality_id) AND ($uf = '' OR $municipality_id <> 0 OR uf = upper($uf)) AND ($section = '' OR section = upper($section))
  GROUP BY month
)
SELECT month, hires, dismissals, balance,
       CASE WHEN count(*) OVER (ORDER BY month ROWS BETWEEN 11 PRECEDING AND CURRENT ROW) = 12 THEN sum(balance) OVER (ORDER BY month ROWS BETWEEN 11 PRECEDING AND CURRENT ROW) END AS balance_12_months,
       hire_pay_brl
FROM a
ORDER BY month DESC
LIMIT $months;
