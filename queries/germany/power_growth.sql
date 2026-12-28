-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- How Germany's solar, wind or battery fleet grew: units and size that started each
-- year and still run, and all that ran by its end, in Germany or a state. Data from
-- the Bundesnetzagentur (Marktstammdatenregister, Data licence Germany 2.0).

-- solar, onshore wind, offshore wind, battery, natural gas, biomass and so on.
PARAM source STRING DEFAULT 'solar';
-- A state's name in German, as Bayern; empty for all.
PARAM state STRING DEFAULT '';
-- How many years to answer, newest first.
PARAM n INT DEFAULT 20;

WITH y AS (
  SELECT year, sum(units) AS units, sum(net_kw) / 1000 AS net_mw, sum(storage_kwh) / 1000 AS storage_mwh
  FROM 's3://vent-data/serve/germany_power_by_municipality.parquet'
  WHERE source = lower($source) AND status = 'running' AND year IS NOT NULL AND ($state = '' OR lower(state) = lower($state))
  GROUP BY year
)
SELECT year, units AS new_units, net_mw AS new_mw, storage_mwh AS new_storage_mwh, sum(units) OVER (ORDER BY year) AS all_units, sum(net_mw) OVER (ORDER BY year) AS all_mw, sum(storage_mwh) OVER (ORDER BY year) AS all_storage_mwh
FROM y
ORDER BY year DESC
LIMIT $n;
