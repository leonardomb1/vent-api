-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Brazil's harvest of a grain or coffee, year by year since 1976/77, for the
-- country or one state: area, output and yield, all harvests of the year
-- together. The latest years are forecasts. Data from Conab (non-profit use,
-- credit Conab).

-- The crop, in Portuguese without accents, as SOJA, MILHO, ARROZ, TRIGO or CAFE.
PARAM product STRING DEFAULT 'SOJA';
-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';
-- How many years to answer.
PARAM n INT DEFAULT 20;

SELECT crop_year, product, CAST(round(sum(area_thousand_ha), 1) AS DOUBLE) AS area_thousand_ha,
       CAST(round(sum(output_thousand_t), 1) AS DOUBLE) AS output_thousand_t,
       CAST(round(1000 * sum(output_thousand_t) / NULLIF(sum(area_thousand_ha), 0), 0) AS DOUBLE) AS yield_kg_ha
FROM 's3://vent-data/serve/conab_crops.parquet'
WHERE product = strip_accents(upper($product)) AND ($uf = '' OR uf = upper($uf))
GROUP BY crop_year, product
ORDER BY crop_year DESC
LIMIT $n;
