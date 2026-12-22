-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Dengue, chikungunya or Zika month by month in Brazil, a state or a city, by where
-- the person lives: probable cases (all but those ruled out), per 100,000 people, and
-- deaths. The latest year is preliminary and still grows. DATASUS (SINAN).

-- dengue (since 2000), chikungunya or zika (since the mid 2010s).
PARAM disease STRING DEFAULT 'dengue';
-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';
-- The city's IBGE code, from cities/search; 0 for the whole state or country.
PARAM municipality_id INT DEFAULT 0;
-- The first year.
PARAM from_year INT DEFAULT 2024;

WITH a AS (
  SELECT month, sum(cases) AS cases, sum(deaths) AS deaths
  FROM 's3://vent-data/serve/arbovirus_city/'
  WHERE disease = lower($disease) AND month >= make_date($from_year, 1, 1)
    AND ($municipality_id = 0 OR municipality_id = $municipality_id) AND ($uf = '' OR $municipality_id <> 0 OR uf = upper($uf))
  GROUP BY month
),
p AS (
  SELECT year, sum(people) AS people FROM 's3://vent-data/serve/population_ages.parquet'
  WHERE year >= $from_year AND ($municipality_id = 0 OR municipality_id = $municipality_id) AND ($uf = '' OR $municipality_id <> 0 OR uf = upper($uf))
  GROUP BY year
)
SELECT a.month, a.cases, round(100000.0 * a.cases / p.people, 1) AS per_100k, a.deaths
FROM a LEFT JOIN p ON p.year = year(a.month)
ORDER BY a.month DESC;
