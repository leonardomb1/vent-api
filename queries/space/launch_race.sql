-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Launches to orbit and beyond by country and year, with how many worked: who leads
-- the space race, from Sputnik to today. By the country of who launched, not of the
-- satellite. Data from GCAT (J. McDowell, planet4589.org/space/gcat), CC BY 4.0.

-- From this year on.
PARAM since INT DEFAULT 2020;
-- How many rows to answer.
PARAM n INT DEFAULT 200;

SELECT year(launched_on) AS year, agency_country AS country, count(*) AS launches, sum(CASE WHEN outcome = 'success' THEN 1 ELSE 0 END) AS worked, CAST(round(sum(payload_tonnes), 1) AS DOUBLE) AS payload_tonnes
FROM 's3://vent-data/serve/space_launches.parquet'
WHERE kind IN ('orbital', 'deep space') AND launched_on >= make_date($since, 1, 1)
GROUP BY year(launched_on), agency_country
ORDER BY year DESC, launches DESC, country
LIMIT $n;
