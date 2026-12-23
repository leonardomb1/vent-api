-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Galaxies, nebulae and star clusters by name or constellation, brightest first, with
-- where they are and how big they look. OpenNGC by Mattia Verga, CC BY-SA 4.0: what
-- is built on it must share alike.

-- Words in the name (Orion, M31, NGC5128), case aside; '' for any.
PARAM q STRING DEFAULT '';
-- The constellation's three letters (Ori, Sgr, Cru); '' for any.
PARAM constellation STRING DEFAULT '';
-- How many objects to answer.
PARAM n INT DEFAULT 30;

SELECT name, messier, common_name, kind, constellation, magnitude, size_arcmin, ra_deg, dec_deg, hubble_type, redshift
FROM 's3://vent-data/serve/deep_sky.parquet'
WHERE ($constellation = '' OR upper(constellation) LIKE upper($constellation) || '%') AND ($q = '' OR upper(messier) = upper(replace($q, ' ', '')) OR upper(name) = upper(replace($q, ' ', '')) OR upper(common_name) LIKE '%' || upper($q) || '%')
ORDER BY magnitude NULLS LAST, name
LIMIT $n;
