-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Where people get hurt on the road around a point in Germany: accidents since a
-- year in squares of some 100 m, those with most first. Data from the Statistische
-- Ämter des Bundes und der Länder (Data licence Germany 2.0).

-- The point.
PARAM latitude DOUBLE DEFAULT 52.5163;
PARAM longitude DOUBLE DEFAULT 13.3777;
-- How far around it to look, in km, up to 20.
PARAM km DOUBLE DEFAULT 2;
-- The first year.
PARAM from_year INT DEFAULT 2023;
-- Only accidents with a bicycle.
PARAM bicycle BOOL DEFAULT false;
-- How many squares to answer.
PARAM n INT DEFAULT 20;

LET d = least($km, 20) / 111.2;

SELECT round(latitude, 3) AS latitude, round(longitude * 0.66, 3) / 0.66 AS longitude, max(municipality) AS municipality, count(*) AS accidents, sum(CASE WHEN severity = 'killed' THEN 1 ELSE 0 END) AS with_killed, sum(CASE WHEN severity = 'seriously hurt' THEN 1 ELSE 0 END) AS with_seriously_hurt,
       sum(CASE WHEN bicycle THEN 1 ELSE 0 END) AS with_bicycle, mode(kind) AS most_often
FROM 's3://vent-data/serve/germany_road_accidents.parquet'
WHERE latitude BETWEEN $latitude - $d AND $latitude + $d AND longitude BETWEEN $longitude - $d / cos(radians($latitude)) AND $longitude + $d / cos(radians($latitude)) AND month >= make_date($from_year, 1, 1) AND (NOT $bicycle OR bicycle)
GROUP BY round(latitude, 3), round(longitude * 0.66, 3)
ORDER BY accidents DESC, latitude
LIMIT $n;
