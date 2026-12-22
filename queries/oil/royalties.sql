-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Oil and gas royalties due to each Brazilian city in a year, largest first, in
-- reais; without the special share (participação especial) of the richest fields.
-- A month is the one of the production, paid two months later, so the current year
-- is partial: last_month says how far it goes. Data from ANP and IBGE.

-- The year they were due for, from 2009.
PARAM year INT DEFAULT 2024;
-- The state, as its two letters; empty for all.
PARAM uf STRING DEFAULT '';
-- Words in the city's name; empty for all.
PARAM city STRING DEFAULT '';
-- How many cities to answer.
PARAM n INT DEFAULT 20;

SELECT m.municipality, r.uf, sum(r.royalties_brl) AS royalties_brl, count(*) AS months, max(r.accrued_month) AS last_month, r.municipality_id
FROM 's3://vent-data/serve/anp_royalties.parquet' r
JOIN 's3://vent-data/serve/municipalities.parquet' m ON m.municipality_id = r.municipality_id
WHERE year(r.accrued_month) = $year AND ($uf = '' OR r.uf = upper($uf))
  AND strip_accents(upper(m.municipality)) LIKE '%' || strip_accents(upper($city)) || '%'
GROUP BY m.municipality, r.uf, r.municipality_id
ORDER BY royalties_brl DESC
LIMIT $n;
