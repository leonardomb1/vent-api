-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- US home prices by state, or in one place over time: how much they rose in one,
-- five and ten years. An index of repeat sales, not a price in dollars. Data from
-- FHFA.

-- State, 'USA or Census Division' or MSA (metro areas).
PARAM level STRING DEFAULT 'State';
-- Words in the place's name; empty for all.
PARAM place STRING DEFAULT '';
-- How many places to answer.
PARAM n INT DEFAULT 60;

WITH q AS (
  SELECT place, date, index,
         lag(index, 4) OVER (PARTITION BY place ORDER BY date) AS y1, lag(index, 20) OVER (PARTITION BY place ORDER BY date) AS y5, lag(index, 40) OVER (PARTITION BY place ORDER BY date) AS y10,
         row_number() OVER (PARTITION BY place ORDER BY date DESC) AS r
  FROM 's3://vent-data/serve/us_home_prices.parquet'
  WHERE level = $level AND frequency = 'quarterly' AND kind = 'traditional' AND sales = 'all-transactions' AND lower(place) LIKE '%' || lower($place) || '%'
)
SELECT place, date AS quarter, index,
       CAST(round(100 * (index / y1 - 1), 1) AS DOUBLE) AS up_1_year_pct, CAST(round(100 * (index / y5 - 1), 1) AS DOUBLE) AS up_5_years_pct, CAST(round(100 * (index / y10 - 1), 1) AS DOUBLE) AS up_10_years_pct
FROM q WHERE r = 1
ORDER BY up_1_year_pct DESC NULLS LAST
LIMIT $n;
