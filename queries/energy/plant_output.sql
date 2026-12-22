-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What one power plant produced, day by day since 2000: energy in MWh and the
-- highest hour. Take plant_id from energy/top_plants. Data from ONS (CC BY).

-- The plant's id at ONS; PATU is Tucuruí.
PARAM plant_id STRING DEFAULT 'PATU';
-- The first and last day, as YYYY-MM-DD; the last 60 days when empty.
PARAM from_day STRING DEFAULT '';
PARAM to_day STRING DEFAULT '';

SELECT date, plant, uf, source, CAST(round(energy_mwh, 1) AS DOUBLE) AS energy_mwh, CAST(round(peak_mw, 1) AS DOUBLE) AS peak_mw, hours
FROM 's3://vent-data/serve/ons_plant_days.parquet'
WHERE plant_id = upper($plant_id)
  AND date >= COALESCE(TRY_CAST($from_day AS DATE), current_date - INTERVAL 60 DAY)
  AND date <= COALESCE(TRY_CAST($to_day AS DATE), current_date)
ORDER BY date;
