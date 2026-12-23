-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The next eclipses of the Sun and Moon, or those from a day on, 1901 to 2100: kind,
-- when it is greatest (UTC) and where. Given a place, how far it is from there and,
-- for the Moon, whether it is up then. "Eclipse Predictions by Fred Espenak (NASA's
-- GSFC)". Never look at the Sun without proper filters.

-- sun, moon or '' for both.
PARAM what STRING DEFAULT '';
-- From this day on; '' for today.
PARAM since STRING DEFAULT '';
-- A place's latitude and longitude in degrees, if wanted; 999 for none.
PARAM lat FLOAT DEFAULT 999;
PARAM lon FLOAT DEFAULT 999;
-- How many eclipses to answer.
PARAM n INT DEFAULT 10;

WITH e AS (
  SELECT *, CASE WHEN $lat <> 999 THEN degrees(acos(least(1, greatest(-1, sin(radians($lat)) * sin(radians(lat)) + cos(radians($lat)) * cos(radians(lat)) * cos(radians($lon - lon)))))) END AS away
  FROM 's3://vent-data/serve/eclipses.parquet'
  WHERE greatest_at >= coalesce(try_cast(nullif($since, '') AS TIMESTAMP), now()) AND ($what = '' OR what = lower($what))
)
SELECT what, greatest_at AS greatest_at_utc, type, magnitude, lat, lon, path_km, duration_s, CAST(round(away * 111.195, 0) AS INT) AS km_from_place, CASE WHEN what = 'moon' AND away IS NOT NULL THEN away < 90 END AS moon_up_there, saros
FROM e ORDER BY greatest_at LIMIT $n;
