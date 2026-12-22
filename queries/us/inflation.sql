-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- US consumer prices: how much each kind of thing rose over a year and in the last
-- month, now or at any month since 1950. The month's change has the seasons taken
-- out. Data from the BLS (consumer price index, all cities); BLS.gov cannot vouch
-- for analyses made after the data left it.

-- The month, as YYYY-MM; the latest when empty.
PARAM month STRING DEFAULT '';

WITH p AS (
  SELECT s.name, s.adjusted, d.date, d.value
  FROM 's3://vent-data/serve/us_labor_data.parquet' d
  JOIN 's3://vent-data/serve/us_labor_series.parquet' s ON s.series_id = d.series_id
  WHERE s.subject = 'consumer prices'
),
m AS (SELECT CASE WHEN $month = '' THEN max(date) ELSE CAST($month || '-01' AS DATE) END AS month FROM p)
SELECT p.name AS item, m.month,
       CAST(round(100 * (max(CASE WHEN NOT p.adjusted AND p.date = m.month THEN p.value END) / max(CASE WHEN NOT p.adjusted AND p.date = m.month - INTERVAL 1 YEAR THEN p.value END) - 1), 1) AS DOUBLE) AS up_12_months_pct,
       CAST(round(100 * (max(CASE WHEN p.adjusted AND p.date = m.month THEN p.value END) / max(CASE WHEN p.adjusted AND p.date = m.month - INTERVAL 1 MONTH THEN p.value END) - 1), 1) AS DOUBLE) AS up_1_month_pct
FROM p CROSS JOIN m
WHERE p.date BETWEEN m.month - INTERVAL 1 YEAR AND m.month
GROUP BY p.name, m.month
ORDER BY CASE p.name WHEN 'All items' THEN 0 WHEN 'All items less food and energy' THEN 1 ELSE 2 END, up_12_months_pct DESC NULLS LAST;
