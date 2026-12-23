-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Rocket launches, latest first: when, what, from where, by whom and whether it
-- worked. To orbit or deep space unless asked for all; every launch since 1942.
-- Data from GCAT (J. McDowell, planet4589.org/space/gcat), CC BY 4.0.

-- Words in the rocket, mission, agency or site, case aside; '' for any.
PARAM q STRING DEFAULT '';
-- The country of who launched, as GCAT codes it (US, CN, RU, SU, IN, J, F, BR...); '' for any.
PARAM country STRING DEFAULT '';
-- From this year on.
PARAM since INT DEFAULT 1942;
-- true for suborbital, missile and test launches too.
PARAM everything BOOL DEFAULT false;
-- How many launches to answer.
PARAM n INT DEFAULT 30;

SELECT launched_on, utc_time, kind, outcome, rocket, mission, agency, agency_country, site, site_country, payload_tonnes, launch_id
FROM 's3://vent-data/serve/space_launches.parquet'
WHERE launched_on >= make_date($since, 1, 1) AND ($everything OR kind IN ('orbital', 'deep space')) AND ($country = '' OR agency_country = upper($country))
  AND upper(coalesce(rocket, '') || ' ' || coalesce(mission, '') || ' ' || coalesce(agency, '') || ' ' || coalesce(site, '')) LIKE '%' || upper($q) || '%'
ORDER BY launched_on DESC, utc_time DESC NULLS LAST, launch_id DESC
LIMIT $n;
