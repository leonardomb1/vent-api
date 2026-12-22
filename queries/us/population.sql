-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- People in each US state or county, 2020 to 2025, and where the change came from
-- in the last year. Data from the US Census Bureau (vintage 2025).

-- state or county.
PARAM level STRING DEFAULT 'state';
-- The state's name in English; empty for all.
PARAM state STRING DEFAULT '';
-- How many places to answer.
PARAM n INT DEFAULT 60;

SELECT place, state, fips, max(CASE WHEN year = 2020 THEN population END) AS people_2020, max(CASE WHEN year = 2025 THEN population END) AS people_2025,
       CAST(round(100.0 * max(CASE WHEN year = 2025 THEN population END) / max(CASE WHEN year = 2020 THEN population END) - 100, 2) AS DOUBLE) AS change_pct,
       max(CASE WHEN year = 2025 THEN births - deaths END) AS births_less_deaths_2025,
       max(CASE WHEN year = 2025 THEN net_from_abroad END) AS from_abroad_2025, max(CASE WHEN year = 2025 THEN net_from_other_places END) AS from_other_places_2025
FROM 's3://vent-data/serve/us_population.parquet'
WHERE level = lower($level) AND ($state = '' OR lower(state) = lower($state))
GROUP BY place, state, fips
ORDER BY people_2025 DESC
LIMIT $n;
