-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Finds satellites by name, owner or country, latest first: what they are for, their
-- orbit, mass and whether they are still up. Data from GCAT (J. McDowell,
-- planet4589.org/space/gcat), CC BY 4.0.

-- Words in the satellite's name, program or owner, case aside; '' for any.
PARAM q STRING DEFAULT '';
-- The owner's country, as GCAT codes it (US, CN, RU, BR, UK, J, F, D...); '' for any.
PARAM country STRING DEFAULT '';
-- true for those in orbit alone.
PARAM up BOOL DEFAULT false;
-- How many satellites to answer.
PARAM n INT DEFAULT 30;

SELECT name, launched_on, status, ended_on, owner, country, sector, purpose_code, result, mass_kg, perigee_km, apogee_km, inclination_deg, orbit, norad_id, cospar_id
FROM 's3://vent-data/serve/space_objects.parquet'
WHERE kind = 'satellite' AND ($country = '' OR country = upper($country)) AND (NOT $up OR status = 'in orbit')
  AND upper(coalesce(name, '') || ' ' || coalesce(program, '') || ' ' || coalesce(owner, '')) LIKE '%' || upper($q) || '%'
ORDER BY launched_on DESC, object_id DESC
LIMIT $n;
