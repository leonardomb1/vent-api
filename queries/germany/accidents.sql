-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Road accidents that hurt someone in a German town, a state or the whole country,
-- year by year since 2016: how many killed or seriously hurt someone, and how many
-- had a bicycle, a pedestrian or a motorcycle in them. Counts accidents, not people.
-- Some states joined later: compare the whole country from 2020 on. Data from the
-- Statistische Ämter des Bundes und der Länder (Data licence Germany 2.0).

-- The town's name, as Köln; empty for all.
PARAM municipality STRING DEFAULT 'Berlin';
-- A state's name in German; empty for all.
PARAM state STRING DEFAULT '';

SELECT year(month) AS year, count(*) AS accidents, sum(CASE WHEN severity = 'killed' THEN 1 ELSE 0 END) AS with_killed, sum(CASE WHEN severity = 'seriously hurt' THEN 1 ELSE 0 END) AS with_seriously_hurt,
       sum(CASE WHEN bicycle THEN 1 ELSE 0 END) AS with_bicycle, sum(CASE WHEN pedestrian THEN 1 ELSE 0 END) AS with_pedestrian, sum(CASE WHEN motorcycle THEN 1 ELSE 0 END) AS with_motorcycle, avg(CASE WHEN light = 'dark' THEN 100.0 ELSE 0 END) AS in_the_dark_pct
FROM 's3://vent-data/serve/germany_road_accidents.parquet'
WHERE ($municipality = '' OR lower(municipality) = lower($municipality)) AND ($state = '' OR lower(state) = lower($state))
GROUP BY year(month)
ORDER BY year DESC;
