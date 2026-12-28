-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- A Spanish municipality in figures, each at its latest year and the one before:
-- people, income a person and a household, companies, tourist flats and rents. Small
-- ones have no companies or rents. Made from data of INE, www.ine.es (CC BY 4.0).

-- Its name as INE writes it: Málaga; Palma; Coruña, A; Rozas de Madrid, Las.
PARAM municipality STRING DEFAULT 'Málaga';

WITH d AS (
  SELECT CASE WHEN dataset = '29005' THEN 'people' WHEN dataset = '30824' AND series LIKE '%persona' THEN 'net income a person, euros' WHEN dataset = '30824' THEN 'net income a household, euros'
              WHEN dataset = '82329' THEN 'companies' WHEN dataset = '39363' AND series = 'Plazas' THEN 'beds in tourist flats' WHEN dataset = '39363' THEN 'tourist flats' ELSE 'rents, 2015 = 100' END AS what,
         place, place_id, date, period, value
  FROM 's3://vent-data/serve/spain_data.parquet'
  WHERE level = 'municipality' AND lower(place) = lower($municipality)
    AND ((dataset = '29005' AND series = 'Total') OR (dataset = '30824' AND series IN ('Renta neta media por persona', 'Renta neta media por hogar')) OR (dataset = '82329' AND series = 'Total') OR (dataset = '39363' AND series IN ('Viviendas turísticas', 'Plazas')) OR (dataset = '59060' AND series = 'Índice'))
),
r AS (SELECT *, row_number() OVER (PARTITION BY what ORDER BY date DESC) AS k FROM d)
SELECT what, max(place) AS municipality, max(place_id) AS municipality_id, max(CASE WHEN k = 1 THEN period END) AS period, max(CASE WHEN k = 1 THEN value END) AS value, max(CASE WHEN k = 2 THEN period END) AS period_before, max(CASE WHEN k = 2 THEN value END) AS value_before
FROM r WHERE k <= 2
GROUP BY what
ORDER BY what;
