-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Deaths of one cause, or of a range of causes, year by year since 1996, in Brazil or
-- a state, by sex and per 100,000 people. Causes are ICD-10 codes of 3 characters,
-- which health/causes finds: C50 is breast cancer, I21 heart attack, X60 to X84
-- suicide, X85 to Y09 homicide, V01 to V89 road accidents. The latest year or two
-- are preliminary, and the last may be partial. DATASUS (SIM).

-- The first cause.
PARAM cause STRING DEFAULT 'I21';
-- The last one of a range; empty for the first alone.
PARAM to_cause STRING DEFAULT '';
-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';
-- The age group: under 1, 1-4, 5-14, 15-24, 25-34, 35-44, 45-54, 55-64, 65-74, 75-84 or 85+; empty for all.
PARAM age_group STRING DEFAULT '';

WITH d AS (
  SELECT year, sum(deaths) AS deaths, sum(CASE WHEN sex = 'male' THEN deaths ELSE 0 END) AS men, sum(CASE WHEN sex = 'female' THEN deaths ELSE 0 END) AS women,
         count(DISTINCT month) AS months
  FROM 's3://vent-data/serve/deaths_state/'
  WHERE cause_code >= upper($cause) AND cause_code <= CASE WHEN $to_cause = '' THEN upper($cause) ELSE upper($to_cause) END
    AND ($uf = '' OR uf = upper($uf)) AND ($age_group = '' OR age_group = $age_group)
  GROUP BY year
),
p AS (
  SELECT year, sum(people) AS people FROM 's3://vent-data/serve/population_ages.parquet'
  WHERE $uf = '' OR uf = upper($uf)
  GROUP BY year
)
SELECT d.year, d.deaths, d.men, d.women, CASE WHEN $age_group = '' THEN round(100000.0 * d.deaths / p.people, 2) END AS per_100k, d.months
FROM d LEFT JOIN p ON p.year = d.year
ORDER BY d.year DESC;
