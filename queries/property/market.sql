-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The Central Bank's property-market series for a state or the country, month by
-- month: new home loans by line of credit, their rates and loan-to-value,
-- arrears, stock, and the homes financed. Series keep the bank's names, such as
-- credito_contratacao_taxa_pf_sfh (rate of new SFH loans to people).

-- The state, as its two letters, or BR for the country.
PARAM uf STRING DEFAULT 'SP';
-- Part of the series' name; '' for every series.
PARAM series STRING DEFAULT 'credito_contratacao';
-- How many months back.
PARAM months INT DEFAULT 12;

SELECT month_end, series, value
FROM 's3://vent-data/serve/bcb_real_estate.parquet'
WHERE uf = upper($uf) AND series LIKE '%' || lower($series) || '%'
  AND month_end >= current_date - INTERVAL ($months + 3) MONTH
ORDER BY series, month_end DESC;
