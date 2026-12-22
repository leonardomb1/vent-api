-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What one country mines and refines and its share of the world, for every
-- mineral USGS follows, in the latest year (an estimate), largest share first.
-- Data from USGS (Mineral Commodity Summaries).

-- The country, in English.
PARAM country STRING DEFAULT 'Brazil';

WITH p AS (
  SELECT * FROM 's3://vent-data/serve/usgs_minerals.parquet'
  WHERE section LIKE 'World%' AND measure = 'production'
    AND edition = (SELECT max(edition) FROM 's3://vent-data/serve/usgs_minerals.parquet')
),
latest AS (SELECT max(year) AS year FROM p),
c AS (SELECT mineral, detail, unit, year, value, value_text FROM p WHERE lower(country) = lower($country)),
w AS (
  SELECT mineral, regexp_replace(detail, '[:,] rounded$', '') AS detail, unit, year, max(value) AS world
  FROM p WHERE country = 'World total'
  GROUP BY mineral, regexp_replace(detail, '[:,] rounded$', ''), unit, year
)
SELECT c.mineral, c.detail, c.year, c.value, c.value_text, c.unit,
       CAST(round(100 * c.value / NULLIF(w.world, 0), 1) AS DOUBLE) AS world_share_pct
FROM c JOIN latest ON latest.year = c.year
LEFT JOIN w ON w.mineral = c.mineral AND w.detail = c.detail AND w.unit = c.unit AND w.year = c.year
ORDER BY world_share_pct DESC NULLS LAST, c.mineral;
