-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The cities of a Brazilian state (São Paulo unless asked) compared as housing
-- markets: occupied homes in the 2022 Census, the share rented, the share still
-- being paid for, the share that are flats, empty homes, the home loans its bank
-- branches hold and their growth in a year, and the homes Minha Casa Minha Vida
-- financed in the last full year. Biggest loan books first: a bank books a loan at
-- a branch or its head office, not where the home is, which is why Osasco, home
-- of Bradesco, ranks so high. Its municipality_id
-- is what the other property endpoints take.

-- The state, as its two letters.
PARAM uf STRING DEFAULT 'SP';
-- Words in the city's name; '' for every city.
PARAM q STRING DEFAULT '';
-- How many cities to answer.
PARAM n INT DEFAULT 50;

WITH m AS (
  SELECT municipality_id, municipality, intermediate_region AS region
  FROM 's3://vent-data/serve/municipalities.parquet'
  WHERE uf = upper($uf) AND ($q = '' OR lower(strip_accents(municipality)) LIKE '%' || lower(strip_accents($q)) || '%')
),
h AS (
  SELECT municipality_id,
         sum(CASE WHEN home_type = 'all' AND situation NOT IN ('vacant', 'seasonal') THEN homes END) AS homes,
         sum(CASE WHEN home_type = 'all' AND situation = 'rented' THEN homes END) AS rented,
         sum(CASE WHEN home_type = 'all' AND situation = 'owned, paying' THEN homes END) AS paying,
         sum(CASE WHEN home_type = 'flat' AND situation NOT IN ('vacant', 'seasonal') THEN homes END) AS flats,
         sum(CASE WHEN home_type = 'all' AND situation = 'vacant' THEN homes END) AS vacant,
         sum(CASE WHEN home_type = 'all' AND situation = 'seasonal' THEN homes END) AS seasonal
  FROM 's3://vent-data/serve/census_housing.parquet' GROUP BY municipality_id
),
e AS (
  SELECT municipality_id, month, sum(housing_loans_brl) AS loans
  FROM 's3://vent-data/serve/estban_real_estate.parquet'
  WHERE uf = upper($uf) AND month >= current_date - INTERVAL 20 MONTH
  GROUP BY municipality_id, month
),
last AS (SELECT max(month) AS month FROM e),
c AS (
  SELECT e.municipality_id, max(last.month) AS loans_month,
         max(CASE WHEN e.month = last.month THEN e.loans END) AS loans,
         max(CASE WHEN e.month = CAST(last.month - INTERVAL 12 MONTH AS DATE) THEN e.loans END) AS year_ago
  FROM e CROSS JOIN last GROUP BY e.municipality_id
),
f AS (
  SELECT municipality_id, sum(homes) AS homes
  FROM 's3://vent-data/serve/mcmv_financing.parquet'
  WHERE year = CAST(strftime(current_date, '%Y') AS INT) - 1 GROUP BY municipality_id
)
SELECT m.municipality_id, m.municipality, m.region, h.homes,
       round(100.0 * h.rented / nullif(h.homes, 0), 1) AS rented_pct,
       round(100.0 * h.paying / nullif(h.homes, 0), 1) AS paying_pct,
       round(100.0 * h.flats / nullif(h.homes, 0), 1) AS flats_pct,
       h.vacant, h.seasonal,
       c.loans_month, c.loans AS housing_loans_brl,
       round(100.0 * (c.loans - c.year_ago) / nullif(c.year_ago, 0), 1) AS loans_growth_pct,
       f.homes AS mcmv_homes_last_year
FROM m
LEFT JOIN h ON h.municipality_id = m.municipality_id
LEFT JOIN c ON c.municipality_id = m.municipality_id
LEFT JOIN f ON f.municipality_id = m.municipality_id
ORDER BY c.loans DESC NULLS LAST, m.municipality
LIMIT $n;
