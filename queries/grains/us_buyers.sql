-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Who buys a US grain: each country's inspected export cargoes over the last weeks, in
-- tonnes, with its share and the same weeks a year before. Every ship, train and
-- container of soybeans, corn, wheat, sorghum and others, since 1983. USDA (FGIS).

-- soybeans, corn, wheat, sorghum, barley, canola, oats or sunflower.
PARAM grain STRING DEFAULT 'soybeans';
-- How many of the latest weeks to add up.
PARAM weeks INT DEFAULT 52;
-- How many countries to answer.
PARAM n INT DEFAULT 20;

LET latest = (SELECT max(week_ending) FROM 's3://vent-data/serve/us_grain_cargoes.parquet');

WITH a AS (
  SELECT destination, sum(CASE WHEN week_ending > $latest - INTERVAL ($weeks * 7) DAY THEN tonnes ELSE 0 END) AS tonnes,
         sum(CASE WHEN week_ending <= $latest - INTERVAL ($weeks * 7) DAY THEN tonnes ELSE 0 END) AS year_before
  FROM 's3://vent-data/serve/us_grain_cargoes.parquet'
  WHERE grain = lower($grain) AND (week_ending > $latest - INTERVAL ($weeks * 7) DAY OR (week_ending <= $latest - INTERVAL 364 DAY AND week_ending > $latest - INTERVAL (364 + $weeks * 7) DAY))
  GROUP BY destination
)
SELECT destination, round(tonnes) AS tonnes, CAST(round(100 * tonnes / sum(tonnes) OVER (), 1) AS DOUBLE) AS share_pct, round(year_before) AS tonnes_year_before, $latest AS to_week
FROM a WHERE tonnes > 0
ORDER BY tonnes DESC
LIMIT $n;
