-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The power plants that gave Brazil's grid the most energy over the last days:
-- each one's energy, average output, highest hour and share of all of it. Groups
-- of small plants are ONS's forecasts, not measurements (`forecast`). Data from
-- ONS (CC BY).

-- How many days back.
PARAM days INT DEFAULT 30;
-- hydro, wind, solar, thermal or nuclear; empty for all.
PARAM source STRING DEFAULT '';
-- How many plants to answer.
PARAM n INT DEFAULT 20;

WITH p AS (
  SELECT plant_id, max(plant) AS plant, max(uf) AS uf, max(source) AS source, max(fuel) AS fuel, bool_or(forecast) AS forecast,
         sum(energy_mwh) AS energy_mwh, sum(hours) AS hours, max(peak_mw) AS peak_mw
  FROM 's3://vent-data/serve/ons_plant_days.parquet'
  WHERE date >= current_date - INTERVAL ($days) DAY
  GROUP BY plant_id
),
total AS (SELECT sum(energy_mwh) AS mwh FROM p)
SELECT p.plant, p.uf, p.source, p.fuel, p.forecast,
       CAST(round(p.energy_mwh / 1000, 1) AS DOUBLE) AS energy_gwh,
       CAST(round(p.energy_mwh / NULLIF(p.hours, 0), 1) AS DOUBLE) AS average_mw,
       CAST(round(p.peak_mw, 1) AS DOUBLE) AS peak_mw,
       CAST(round(100 * p.energy_mwh / total.mwh, 2) AS DOUBLE) AS share_pct, p.plant_id
FROM p CROSS JOIN total
WHERE ($source = '' OR p.source = lower($source)) AND p.energy_mwh IS NOT NULL
ORDER BY p.energy_mwh DESC
LIMIT $n;
