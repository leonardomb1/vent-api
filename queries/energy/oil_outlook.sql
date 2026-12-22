-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The monthly price of oil and gas, past and forecast to the end of next year:
-- Brent and WTI in dollars a barrel, US gas (Henry Hub) in dollars per million Btu,
-- US petrol in cents a gallon. `forecast` marks the months to come. Data from EIA
-- (Short-Term Energy Outlook).

-- The first month, as YYYY-MM.
PARAM from_month STRING DEFAULT '2025-01';

WITH s AS (
  SELECT max(make_date(CAST(substr(last_measured, 1, 4) AS INT), CAST(substr(last_measured, 5, 2) AS INT), 1)) AS last
  FROM 's3://vent-data/serve/eia_series.parquet' WHERE series_id = 'STEO.BREPUUS.M'
),
m AS (
  SELECT date,
         max(CASE WHEN series_id = 'STEO.BREPUUS.M' THEN value END) AS brent_usd_barrel,
         max(CASE WHEN series_id = 'STEO.WTIPUUS.M' THEN value END) AS wti_usd_barrel,
         max(CASE WHEN series_id = 'STEO.NGHHUUS.M' THEN value END) AS henry_hub_usd_mmbtu,
         max(CASE WHEN series_id = 'STEO.MGRARUS.M' THEN value END) AS us_petrol_cents_gallon
  FROM (
    SELECT series_id, date, value FROM 's3://vent-data/serve/eia_data.parquet' WHERE series_id = 'STEO.BREPUUS.M'
    UNION ALL SELECT series_id, date, value FROM 's3://vent-data/serve/eia_data.parquet' WHERE series_id = 'STEO.WTIPUUS.M'
    UNION ALL SELECT series_id, date, value FROM 's3://vent-data/serve/eia_data.parquet' WHERE series_id = 'STEO.NGHHUUS.M'
    UNION ALL SELECT series_id, date, value FROM 's3://vent-data/serve/eia_data.parquet' WHERE series_id = 'STEO.MGRARUS.M'
  ) d
  WHERE date >= CAST($from_month || '-01' AS DATE)
  GROUP BY date
)
SELECT m.date AS month, m.date > s.last AS forecast, m.brent_usd_barrel, m.wti_usd_barrel, m.henry_hub_usd_mmbtu, m.us_petrol_cents_gallon
FROM m CROSS JOIN s
ORDER BY m.date;
