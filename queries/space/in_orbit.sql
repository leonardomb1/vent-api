-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What is up there: satellites, dead ones too, rocket stages and debris in orbit, by
-- owner's country or by owner, with their mass. Data from GCAT (J. McDowell,
-- planet4589.org/space/gcat), CC BY 4.0.

-- country or owner.
PARAM by STRING DEFAULT 'country';
-- How many rows to answer.
PARAM n INT DEFAULT 30;

SELECT CASE WHEN $by = 'owner' THEN coalesce(owner, owner_code) ELSE country END AS who, sum(CASE WHEN kind = 'satellite' THEN 1 ELSE 0 END) AS satellites, sum(CASE WHEN kind = 'rocket stage' THEN 1 ELSE 0 END) AS rocket_stages,
       sum(CASE WHEN kind IN ('debris', 'part', 'other') THEN 1 ELSE 0 END) AS debris, CAST(round(sum(mass_kg) / 1000.0, 1) AS DOUBLE) AS tonnes, max(launched_on) AS latest_launch
FROM 's3://vent-data/serve/space_objects.parquet'
WHERE status IN ('in orbit', 'in orbit, lost track')
GROUP BY CASE WHEN $by = 'owner' THEN coalesce(owner, owner_code) ELSE country END
ORDER BY satellites DESC, debris DESC
LIMIT $n;
