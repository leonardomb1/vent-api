-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Stars by name, constellation or distance: brightness, distance in light years, type
-- and colour. HYG database by David Nash, CC BY-SA 4.0: what is built on it must
-- share alike.

-- The star's name or part of it, case aside; '' for any.
PARAM q STRING DEFAULT '';
-- The constellation's three letters (Ori, Cen, Cru); '' for any.
PARAM constellation STRING DEFAULT '';
-- true for the nearest first, false for the brightest.
PARAM nearest BOOL DEFAULT false;
-- How many stars to answer.
PARAM n INT DEFAULT 30;

SELECT name, designation, constellation, magnitude, light_years, luminosity_suns, spectral_type, colour_index, ra_deg, dec_deg, hipparcos
FROM 's3://vent-data/serve/stars.parquet'
WHERE ($q = '' OR upper(name) LIKE '%' || upper($q) || '%') AND ($constellation = '' OR upper(constellation) = upper($constellation))
ORDER BY CASE WHEN $nearest THEN light_years ELSE magnitude END NULLS LAST, star_id
LIMIT $n;
