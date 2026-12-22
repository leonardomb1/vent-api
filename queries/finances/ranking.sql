-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Brazilian cities, or states, ranked by one line of their finances in a year, per
-- person or in all, in reais. As they reported them to the Treasury (Siconfi), not
-- audited; those whose revenue is missing, or under half or over twice their spending,
-- are left out as doubtful, though other lines may still be wrong.

-- revenue, own_taxes, transfers, spent, health, education, policing, social_care,
-- legislature, payroll, investment, debt_service, loans or cash.
PARAM line STRING DEFAULT 'health';
-- city or state.
PARAM kind STRING DEFAULT 'city';
-- true for reais per person, false for the total.
PARAM per_person BOOL DEFAULT true;
-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';
-- The fewest people a city has.
PARAM min_people INT DEFAULT 100000;
-- The year; 0 for the latest most have reported.
PARAM year INT DEFAULT 0;
-- true for the lowest first.
PARAM lowest BOOL DEFAULT false;
-- How many to answer.
PARAM n INT DEFAULT 30;

WITH y AS (SELECT max(year) AS year FROM (SELECT year, count(*) AS bodies FROM 's3://vent-data/serve/city_finances.parquet' GROUP BY year) c WHERE bodies > 4000),
f AS (
  SELECT f.year, f.body_id, f.body, f.uf, f.people,
         CASE lower($line) WHEN 'revenue' THEN f.revenue_brl WHEN 'own_taxes' THEN f.own_taxes_brl WHEN 'transfers' THEN f.transfers_brl WHEN 'spent' THEN f.spent_brl
              WHEN 'health' THEN f.health_brl WHEN 'education' THEN f.education_brl WHEN 'policing' THEN f.policing_brl WHEN 'social_care' THEN f.social_care_brl
              WHEN 'legislature' THEN f.legislature_brl WHEN 'payroll' THEN f.payroll_brl WHEN 'investment' THEN f.investment_brl WHEN 'debt_service' THEN f.debt_service_brl
              WHEN 'loans' THEN f.loans_brl WHEN 'cash' THEN f.cash_brl END AS brl
  FROM 's3://vent-data/serve/city_finances.parquet' f CROSS JOIN y
  WHERE f.year = CASE WHEN $year = 0 THEN y.year ELSE $year END AND f.body_kind = lower($kind) AND ($uf = '' OR f.uf = upper($uf)) AND f.people >= $min_people AND NOT f.doubtful
)
SELECT row_number() OVER (ORDER BY CASE WHEN $lowest THEN -1 ELSE 1 END * CASE WHEN $per_person THEN brl / people ELSE brl END DESC) AS rank,
       year, body_id, body, uf, people, brl, round(brl / people, 2) AS brl_per_person
FROM f
WHERE brl IS NOT NULL AND people > 0
ORDER BY rank
LIMIT $n;
