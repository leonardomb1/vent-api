-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What it costs to truck grain between Brazilian cities, in R$ a tonne and a tonne-km,
-- as Conab found or contracted it, latest first, since 2014. Not every route or month is
-- there. Data from Conab (non-profit use, credit Conab).

-- Where from: a state's two letters, or words in the city's name; empty for all.
PARAM origin STRING DEFAULT 'MT';
-- Where to, the same way.
PARAM destination STRING DEFAULT '';
-- How many to answer.
PARAM n INT DEFAULT 50;

SELECT month, from_city, from_uf, to_city, to_uf, km, brl_tonne, brl_tonne_km, basis
FROM 's3://vent-data/serve/conab_freight.parquet'
WHERE ($origin = '' OR from_uf = upper($origin) OR (length($origin) > 2 AND upper(strip_accents(from_city)) LIKE '%' || upper(strip_accents($origin)) || '%'))
  AND ($destination = '' OR to_uf = upper($destination) OR (length($destination) > 2 AND upper(strip_accents(to_city)) LIKE '%' || upper(strip_accents($destination)) || '%'))
ORDER BY month DESC, from_city, to_city
LIMIT $n;
