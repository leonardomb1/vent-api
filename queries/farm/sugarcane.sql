-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Brazil's sugarcane by crop year since 2005/06, for the country or one state:
-- cane, sugar and ethanol made from it. The latest years are forecasts. Data from
-- Conab (non-profit use, credit Conab).

-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';

SELECT crop_year, CAST(round(sum(area_thousand_ha), 1) AS DOUBLE) AS area_thousand_ha, CAST(round(sum(cane_thousand_t), 0) AS DOUBLE) AS cane_thousand_t,
       CAST(round(sum(sugar_thousand_t), 0) AS DOUBLE) AS sugar_thousand_t,
       CAST(round(sum(anhydrous_ethanol_thousand_l + hydrous_ethanol_thousand_l) / 1000, 0) AS DOUBLE) AS ethanol_million_l
FROM 's3://vent-data/serve/conab_sugarcane.parquet'
WHERE $uf = '' OR uf = upper($uf)
GROUP BY crop_year
ORDER BY crop_year DESC;
