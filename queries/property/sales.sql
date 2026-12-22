-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Property sales in São Paulo city around a postcode, newest first, from the
-- transfer tax (ITBI): address, declared price, built and land area, declared
-- price per built square metre, use, year built and how it was financed. The
-- city alone, not the state. Declared prices are the taxpayer's own.

-- The postcode (CEP), or its first digits (5 for a few streets), no dash.
PARAM cep STRING;
-- Sold on or after this day.
PARAM since DATE DEFAULT '2024-01-01';
-- How many sales to answer.
PARAM n INT DEFAULT 50;

SELECT sold_on, street, number, complement, cep, declared_brl, built_m2, land_m2,
       CASE WHEN built_m2 > 0 AND share_pct = 100 THEN CAST(round(declared_brl / built_m2, 0) AS INT) END AS brl_per_m2,
       share_pct, use, year_built, financing, financed_brl, sql_id
FROM 's3://vent-data/serve/sp_itbi.parquet'
WHERE cep_id BETWEEN CAST(rpad(replace($cep, '-', ''), 8, '0') AS INT) AND CAST(rpad(replace($cep, '-', ''), 8, '9') AS INT)
  AND sold_on >= $since AND nature = 'Compra e venda'
ORDER BY sold_on DESC, street, number
LIMIT $n;
