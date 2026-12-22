-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Brazil's supply and use of cotton, rice, beans, corn, soy or wheat, by crop
-- year in thousand tonnes: opening stock, output, trade, use and closing stock,
-- and that stock as a share of the use. Data from Conab (non-profit use, credit
-- Conab).

-- ALGODAO EM PLUMA, ARROZ, FEIJAO, MILHO, SOJA or TRIGO.
PARAM product STRING DEFAULT 'SOJA';

SELECT crop_year, opening_stock_thousand_t, output_thousand_t, imports_thousand_t, use_thousand_t, exports_thousand_t, closing_stock_thousand_t,
       CAST(round(100 * closing_stock_thousand_t / NULLIF(use_thousand_t, 0), 1) AS DOUBLE) AS stock_to_use_pct
FROM 's3://vent-data/serve/conab_supply.parquet'
WHERE product = strip_accents(upper($product))
ORDER BY crop_year DESC;
