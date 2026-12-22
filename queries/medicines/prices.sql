-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The most a medicine may cost in Brazil, by its name or active substance: each
-- presentation's factory and consumer price ceilings at 18% ICMS (São Paulo),
-- cheapest first (CMED, Anvisa). No consumer price means hospitals alone buy it.
-- /v1/sql has the other states' rates.

-- Words in the product's name or its substance, accents and case aside.
PARAM q STRING;
-- Only those on sale last year.
PARAM on_sale BOOL DEFAULT true;
-- How many to answer.
PARAM n INT DEFAULT 50;

SELECT product, presentation, substance, laboratory, kind, stripe, hospital_only, pf_18 AS factory_price_brl, pmc_18 AS consumer_price_brl, ean, ggrem
FROM 's3://vent-data/serve/medicine_prices.parquet'
WHERE (upper(strip_accents(product)) LIKE '%' || upper(strip_accents($q)) || '%' OR upper(strip_accents(substance)) LIKE '%' || upper(strip_accents($q)) || '%')
  AND (NOT $on_sale OR sold_last_year)
ORDER BY COALESCE(pmc_18, pf_18), product, ggrem
LIMIT $n;
