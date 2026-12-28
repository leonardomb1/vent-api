-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One series of Statistics Norway over time, in all Norway or in one place. Find the
-- dataset and the series with norway/find_series. CC BY 4.0, Statistics Norway.

-- The dataset's number.
PARAM dataset STRING DEFAULT '03024';
-- The series' code.
PARAM series STRING DEFAULT '01:Kilopris';
-- A municipality, partner country or power area by name, as Bergen or Poland; empty
-- for all Norway.
PARAM place STRING DEFAULT '';
-- How many periods to answer, newest first.
PARAM n INT DEFAULT 52;

SELECT d.period, d.date, COALESCE(p.name, 'The whole country') AS place, d.value
FROM 's3://vent-data/serve/norway_data.parquet' d LEFT JOIN 's3://vent-data/serve/norway_places.parquet' p ON p.region = d.region
WHERE d.dataset = $dataset AND d.series = $series
  AND CASE WHEN $place = '' THEN d.region IN ('0', 'TOTAL', 'country:00', 'area:NO') ELSE lower(p.name) LIKE lower($place) || '%' END
ORDER BY d.date DESC, place
LIMIT $n;
