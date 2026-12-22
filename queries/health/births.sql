-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Births in Brazil, a state or a city, year by year since 1996, by where the mother
-- lives: how many, per 1,000 people, and the share by cesarean, of mothers under 20
-- and of 35 or older, premature, under 2.5 kg, and with 7 or more prenatal visits.
-- The latest year or two are preliminary, and the last may be partial. DATASUS (SINASC).

-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';
-- The city's IBGE code, from cities/search; 0 for the whole state or country.
PARAM municipality_id INT DEFAULT 0;

WITH b AS (
  SELECT year, sum(births) AS births, sum(cesareans) AS cesareans, sum(mothers_under_20) AS young, sum(mothers_35_or_older) AS older,
         sum(premature) AS premature, sum(low_weight) AS low_weight, sum(prenatal_7_visits_or_more) AS visits
  FROM 's3://vent-data/serve/births_city/'
  WHERE ($municipality_id = 0 OR municipality_id = $municipality_id) AND ($uf = '' OR $municipality_id <> 0 OR uf = upper($uf))
  GROUP BY year
),
p AS (
  SELECT year, sum(people) AS people FROM 's3://vent-data/serve/population_ages.parquet'
  WHERE ($municipality_id = 0 OR municipality_id = $municipality_id) AND ($uf = '' OR $municipality_id <> 0 OR uf = upper($uf))
  GROUP BY year
),
reach AS (SELECT year, max(month) AS last_month FROM 's3://vent-data/serve/births_state/' GROUP BY year)
SELECT b.year, b.births, round(1000.0 * b.births / p.people, 2) AS per_1000, round(100.0 * b.cesareans / b.births, 1) AS cesarean_pct,
       round(100.0 * b.young / b.births, 1) AS mother_under_20_pct, round(100.0 * b.older / b.births, 1) AS mother_35_or_older_pct,
       round(100.0 * b.premature / b.births, 1) AS premature_pct, round(100.0 * b.low_weight / b.births, 1) AS low_weight_pct,
       round(100.0 * b.visits / b.births, 1) AS prenatal_7_visits_pct, reach.last_month
FROM b LEFT JOIN p ON p.year = b.year LEFT JOIN reach ON reach.year = b.year
ORDER BY b.year DESC;
