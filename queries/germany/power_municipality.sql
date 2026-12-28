-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What makes and stores power in a German town, by source: how many units run, their
-- size, what started this year and last, and what is planned. Data from
-- the Bundesnetzagentur (Marktstammdatenregister, Data licence Germany 2.0).

-- The town's name, as Freiburg im Breisgau.
PARAM municipality STRING DEFAULT 'München';
-- Its state, when towns share a name; empty for any.
PARAM state STRING DEFAULT '';

SELECT municipality, municipality_id, state, source, sum(CASE WHEN status = 'running' THEN units ELSE 0 END) AS units, sum(CASE WHEN status = 'running' THEN net_kw END) / 1000 AS net_mw,
       sum(CASE WHEN status = 'running' AND source = 'battery' THEN storage_kwh END) / 1000 AS storage_mwh, sum(CASE WHEN status = 'running' AND year = year(as_of) THEN net_kw END) / 1000 AS started_this_year_mw,
       sum(CASE WHEN status = 'running' AND year = year(as_of) - 1 THEN net_kw END) / 1000 AS started_last_year_mw, sum(CASE WHEN status = 'planned' THEN net_kw END) / 1000 AS planned_mw
FROM 's3://vent-data/serve/germany_power_by_municipality.parquet'
WHERE lower(municipality) = lower($municipality) AND ($state = '' OR lower(state) = lower($state))
GROUP BY municipality, municipality_id, state, source
ORDER BY municipality_id, net_mw DESC NULLS LAST;
