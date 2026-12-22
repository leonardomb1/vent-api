-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The countries that produce, export, import, use or stock the most of a farm
-- commodity in a marketing year, with USDA's latest estimate. Marketing years
-- start in different months. Data from USDA (PSD).

-- The commodity as USDA names it, as Corn, Wheat, Cotton, 'Coffee, Green',
-- 'Oilseed, Soybean', 'Sugar, Centrifugal' or 'Meat, Beef and Veal'.
PARAM commodity STRING DEFAULT 'Oilseed, Soybean';
-- Production, Exports, Imports, 'Domestic Consumption' or 'Ending Stocks'.
PARAM measure STRING DEFAULT 'Production';
-- The marketing year.
PARAM year INT DEFAULT 2026;
-- How many countries to answer.
PARAM n INT DEFAULT 20;

SELECT country, market_year, value, unit,
       CAST(round(100 * value / NULLIF(sum(value) OVER (), 0), 1) AS DOUBLE) AS share_pct, updated
FROM 's3://vent-data/serve/usda_psd.parquet'
WHERE lower(commodity) = lower($commodity) AND lower(measure) = lower($measure) AND market_year = $year
ORDER BY value DESC
LIMIT $n;
