-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Rooftop solar and other small generation at homes and businesses, by city:
-- systems, capacity, what homes hold of it and what was added over the last 12
-- months, largest first. Data from ANEEL (ODbL) and IBGE.

-- The state, as its two letters; empty for all.
PARAM uf STRING DEFAULT 'SP';
-- Words in the city's name; empty for all.
PARAM city STRING DEFAULT '';
-- How many cities to answer.
PARAM n INT DEFAULT 20;

SELECT m.municipality, m.uf, sum(r.units) AS systems,
       CAST(round(sum(r.capacity_kw) / 1000, 2) AS DOUBLE) AS capacity_mw,
       CAST(round(sum(CASE WHEN r.customer_class = 'Residencial' THEN r.capacity_kw ELSE 0 END) / 1000, 2) AS DOUBLE) AS homes_mw,
       CAST(round(sum(CASE WHEN r.month > current_date - INTERVAL 12 MONTH THEN r.capacity_kw ELSE 0 END) / 1000, 2) AS DOUBLE) AS added_12_months_mw,
       r.municipality_id
FROM 's3://vent-data/serve/aneel_rooftop.parquet' r
JOIN 's3://vent-data/serve/municipalities.parquet' m ON m.municipality_id = r.municipality_id
WHERE ($uf = '' OR m.uf = upper($uf)) AND strip_accents(upper(m.municipality)) LIKE '%' || strip_accents(upper($city)) || '%'
GROUP BY m.municipality, m.uf, r.municipality_id
ORDER BY capacity_mw DESC
LIMIT $n;
