-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Unemployment and jobs in each US state at its latest month, against the year
-- before, highest unemployment first. Seasons taken out. Data from the BLS; BLS.gov
-- cannot vouch for analyses made after the data left it.

WITH p AS (
  SELECT s.place AS state, s.subject, d.date, d.value
  FROM 's3://vent-data/serve/us_labor_data.parquet' d
  JOIN 's3://vent-data/serve/us_labor_series.parquet' s ON s.series_id = d.series_id
  WHERE s.place <> 'US' AND d.date >= current_date - INTERVAL 30 MONTH
),
m AS (SELECT max(date) AS month FROM p)
SELECT p.state, m.month,
       max(CASE WHEN p.subject = 'unemployment' AND p.date = m.month THEN p.value END) AS unemployment_pct,
       max(CASE WHEN p.subject = 'unemployment' AND p.date = m.month - INTERVAL 1 YEAR THEN p.value END) AS a_year_before_pct,
       max(CASE WHEN p.subject = 'jobs' AND p.date = m.month THEN p.value END) AS jobs_thousand,
       CAST(round(100 * (max(CASE WHEN p.subject = 'jobs' AND p.date = m.month THEN p.value END) / max(CASE WHEN p.subject = 'jobs' AND p.date = m.month - INTERVAL 1 YEAR THEN p.value END) - 1), 1) AS DOUBLE) AS jobs_up_12_months_pct
FROM p CROSS JOIN m
GROUP BY p.state, m.month
ORDER BY unemployment_pct DESC NULLS LAST, p.state;
