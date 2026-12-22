-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Brazil's most productive oil wells in one month, of 2005-01 to 2023-12, the
-- last ANP published by well: field, operator, oil, gas and water a day. Data from
-- ANP.

-- The month, as YYYY-MM.
PARAM month STRING DEFAULT '2023-12';
-- Words in the field's name, as TUPI or BUZIOS; empty for all.
PARAM field STRING DEFAULT '';
-- How many wells to answer.
PARAM n INT DEFAULT 20;

SELECT well, field, operator, state, basin, place, presal,
       CAST(round(oil_bbl_day, 0) AS DOUBLE) AS oil_bbl_day,
       CAST(round(gas_associated_thousand_m3_day + gas_free_thousand_m3_day, 1) AS DOUBLE) AS gas_thousand_m3_day,
       CAST(round(water_bbl_day, 0) AS DOUBLE) AS water_bbl_day, hours
FROM 's3://vent-data/serve/anp_wells.parquet'
WHERE month = CAST($month || '-01' AS DATE) AND strip_accents(upper(field)) LIKE '%' || strip_accents(upper($field)) || '%'
ORDER BY oil_bbl_day DESC NULLS LAST
LIMIT $n;
