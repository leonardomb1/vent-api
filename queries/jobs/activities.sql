-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Which activities are hiring or letting go in Brazil or a state: hires,
-- dismissals and their balance over the last months, and the average monthly pay of
-- those hired, most hires first. Names are in Portuguese (CNAE). Labour ministry
-- (Novo CAGED).

-- Words in the name, as SUPERMERCADO or SOFTWARE, accents and case aside, or the start of
-- a code; empty for all.
PARAM q STRING DEFAULT '';
-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';
-- hires, balance (most jobs won) or losses (most jobs lost) first.
PARAM sort STRING DEFAULT 'hires';
-- How many of the latest months to add up.
PARAM months INT DEFAULT 12;
-- How many to answer.
PARAM n INT DEFAULT 30;

LET latest = (SELECT max(month) FROM 's3://vent-data/serve/jobs_activity.parquet');

WITH a AS (
  SELECT activity_code, activity, sum(hires) AS hires, sum(dismissals) AS dismissals, sum(balance) AS balance,
         round(sum(hire_pay_brl * paid_hires) / NULLIF(sum(paid_hires), 0), 2) AS hire_pay_brl, min(month) AS from_month, max(month) AS to_month
  FROM 's3://vent-data/serve/jobs_activity.parquet'
  WHERE month > $latest - INTERVAL ($months) MONTH AND ($uf = '' OR uf = upper($uf))
    AND ($q = '' OR upper(strip_accents(activity)) LIKE '%' || upper(strip_accents($q)) || '%' OR activity_code LIKE $q || '%')
  GROUP BY activity_code, activity
)
SELECT * FROM a
ORDER BY CASE lower($sort) WHEN 'balance' THEN balance WHEN 'losses' THEN -balance ELSE hires END DESC
LIMIT $n;
