-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The countries that grow or raise the most of something in a year, since 1961.
-- `quality` says whether the figure is official. Data from FAO (FAOSTAT, CC BY 4.0;
-- not to be used to promote a business).

-- The product as FAO names it, as 'Soya beans', 'Coffee, green', 'Sugar cane',
-- 'Maize (corn)', Oranges or Cattle.
PARAM product STRING DEFAULT 'Soya beans';
-- Production, 'Area harvested', Yield or Stocks.
PARAM measure STRING DEFAULT 'Production';
-- The year.
PARAM year INT DEFAULT 2024;
-- How many countries to answer.
PARAM n INT DEFAULT 20;

SELECT country, value, unit, CAST(round(100 * value / NULLIF(sum(value) OVER (), 0), 1) AS DOUBLE) AS share_pct, quality
FROM 's3://vent-data/serve/fao_production.parquet'
WHERE lower(product) = lower($product) AND lower(measure) = lower($measure) AND year = $year AND NOT is_group
ORDER BY value DESC
LIMIT $n;
