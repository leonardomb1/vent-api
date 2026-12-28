-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Germany's largest plants of a kind, running or planned: solar and wind parks,
-- batteries, gas and coal stations, with who runs them and where. The register
-- withholds the town of large power stations. Data from
-- the Bundesnetzagentur (Marktstammdatenregister, Data licence Germany 2.0).

-- solar, onshore wind, offshore wind, battery, pumped storage, natural gas, hard
-- coal, brown coal, hydro, biomass, waste, oil; empty for all.
PARAM source STRING DEFAULT 'battery';
-- running, planned, stopped for now or closed.
PARAM status STRING DEFAULT 'running';
-- A state's name in German, as Bayern; empty for all.
PARAM state STRING DEFAULT '';
-- Words in the operator's name; empty for any.
PARAM operator STRING DEFAULT '';
-- How many to answer.
PARAM n INT DEFAULT 25;

SELECT name, source, net_kw / 1000 AS net_mw, CASE WHEN source <> 'pumped storage' THEN storage_kwh / 1000 END AS storage_mwh, operator, municipality, district, state, started, planned, maker, model, wind_park, latitude, longitude, unit_id
FROM 's3://vent-data/serve/germany_power_units.parquet'
WHERE ($source = '' OR source = lower($source)) AND status = lower($status) AND ($state = '' OR lower(state) = lower($state)) AND net_kw >= 100
  AND ($operator = '' OR lower(operator) LIKE '%' || replace(lower(trim($operator)), ' ', '%') || '%')
ORDER BY net_kw DESC
LIMIT $n;
