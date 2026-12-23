-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What is above a place now, or at a given time: the brightest stars and the best
-- galaxies, clusters and nebulae, with how high and which way to look. No planets,
-- Moon or Sun, and it does not know whether it is night. Stars: HYG database by David
-- Nash; the rest: OpenNGC by Mattia Verga; both CC BY-SA 4.0.

-- The place's latitude and longitude in degrees: -23.09 and -47.22 is Indaiatuba.
PARAM lat FLOAT;
PARAM lon FLOAT;
-- When, in UTC, such as 2027-01-15 23:30; '' for now.
PARAM at STRING DEFAULT '';
-- The faintest magnitude: 3 in a city, 6 for the eye under a dark sky, 9 with binoculars.
PARAM faintest FLOAT DEFAULT 4;
-- How many objects to answer.
PARAM n INT DEFAULT 40;

WITH t AS (
  SELECT coalesce(try_cast(nullif($at, '') AS TIMESTAMP), now()) AS at FROM RANGE(1)
), s AS (
  SELECT at, (280.46061837 + 360.98564736629 * (epoch(at) / 86400.0 - 10957.5) + $lon) AS sidereal FROM t
), o AS (
  SELECT coalesce(name, designation) AS name, 'star' AS kind, constellation, ra_deg, dec_deg, magnitude, light_years FROM 's3://vent-data/serve/stars.parquet' WHERE magnitude <= $faintest AND coalesce(name, designation) IS NOT NULL
  UNION ALL SELECT coalesce(split_part(common_name, ',', 1), messier, name) || CASE WHEN common_name IS NOT NULL AND messier IS NOT NULL THEN ' (' || messier || ')' ELSE '' END, kind, constellation, ra_deg, dec_deg, magnitude, CAST(NULL AS DOUBLE) FROM 's3://vent-data/serve/deep_sky.parquet' WHERE magnitude <= $faintest AND kind NOT IN ('star', 'double star')
), h AS (
  SELECT o.*, s.at, radians(s.sidereal - o.ra_deg) AS ha, radians(o.dec_deg) AS d, radians($lat) AS p FROM o CROSS JOIN s
), a AS (
  SELECT *, degrees(asin(sin(p) * sin(d) + cos(p) * cos(d) * cos(ha))) AS altitude, degrees(atan2(-cos(d) * sin(ha), sin(d) * cos(p) - cos(d) * cos(ha) * sin(p))) AS az FROM h
)
SELECT name, kind, constellation, magnitude, CAST(round(altitude, 0) AS INT) AS height_deg, CAST(round(CASE WHEN az < 0 THEN az + 360 ELSE az END, 0) AS INT) AS compass_deg,
       CASE CAST(floor((CASE WHEN az < 0 THEN az + 360 ELSE az END + 22.5) / 45) AS INT) % 8 WHEN 0 THEN 'north' WHEN 1 THEN 'north-east' WHEN 2 THEN 'east' WHEN 3 THEN 'south-east' WHEN 4 THEN 'south' WHEN 5 THEN 'south-west' WHEN 6 THEN 'west' ELSE 'north-west' END AS look, light_years, at AS at_utc
FROM a WHERE altitude >= 10
ORDER BY magnitude, name LIMIT $n;
