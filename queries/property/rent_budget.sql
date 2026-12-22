-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- How far a monthly rent goes in a Brazilian state: of the homes rented in the
-- latest survey (IBGE), by area, type and bedrooms, the share that rent for that
-- much or less, and the middle rent. Rents being paid, old contracts included,
-- without condominium fees or IPTU, so a home on offer now is harder to find at
-- the same price. These are not listings, and no single city can be told apart.

-- The most to pay a month, in reais.
PARAM rent INT;
-- The state, as its two letters.
PARAM uf STRING DEFAULT 'SP';

WITH h AS (
  SELECT year, area, home_type, CASE WHEN bedrooms >= 3 THEN '3 or more' ELSE CAST(bedrooms AS VARCHAR) END AS bedrooms, rent_brl, homes
  FROM 's3://vent-data/serve/rent_households.parquet'
  WHERE uf = upper($uf) AND home_type IN ('house', 'flat')
),
latest AS (SELECT max(year) AS year FROM h),
share AS (
  SELECT h.year, h.area, h.home_type, h.bedrooms, count(*) AS answers,
         round(100 * sum(CASE WHEN h.rent_brl <= $rent THEN h.homes ELSE 0 END) / sum(h.homes), 1) AS within_budget_pct
  FROM h JOIN latest ON latest.year = h.year
  GROUP BY h.year, h.area, h.home_type, h.bedrooms
)
SELECT s.year, s.area, s.home_type, s.bedrooms, s.within_budget_pct, r.median_brl, r.homes, s.answers
FROM share s
JOIN 's3://vent-data/serve/rents.parquet' r
  ON r.uf = upper($uf) AND r.year = s.year AND r.area = s.area AND r.home_type = s.home_type AND r.bedrooms = s.bedrooms
WHERE s.answers >= 30
ORDER BY s.area, s.home_type, s.bedrooms;
