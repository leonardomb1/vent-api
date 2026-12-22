-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Fuel sold in Brazil or one state, year by year and product, in thousand m³
-- (million litres), since 1990. The year in progress stops at `last_month`. Data
-- from ANP.

-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';
-- The first year.
PARAM from_year INT DEFAULT 2020;

SELECT year(month) AS year, product, CAST(round(sum(volume_m3) / 1000, 1) AS DOUBLE) AS volume_thousand_m3, max(month) AS last_month
FROM 's3://vent-data/serve/anp_fuel_sales.parquet'
WHERE ($uf = '' OR uf = upper($uf)) AND year(month) >= $from_year
GROUP BY year(month), product
ORDER BY year DESC, volume_thousand_m3 DESC;
