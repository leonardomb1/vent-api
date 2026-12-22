-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Disasters the US declared, newest first: what, where, when and how many counties
-- it covered; since 1953. Data from FEMA, which does not endorse this service.

-- The state, as its two letters; empty for all.
PARAM state STRING DEFAULT '';
-- Hurricane, Fire, Flood, Tornado, 'Severe Storm', Snowstorm, Biological...; empty for all.
PARAM incident STRING DEFAULT '';
-- The first year.
PARAM from_year INT DEFAULT 2025;
-- How many to answer.
PARAM n INT DEFAULT 50;

SELECT declared_on, state, declaration, incident, title, count(*) AS areas, min(began_on) AS began_on, max(ended_on) AS ended_on, disaster
FROM 's3://vent-data/serve/us_disasters.parquet'
WHERE ($state = '' OR state = upper($state)) AND ($incident = '' OR lower(incident) = lower($incident)) AND year(declared_on) >= $from_year
GROUP BY declared_on, state, declaration, incident, title, disaster
ORDER BY declared_on DESC, state
LIMIT $n;
