-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Who mines and refines a mineral, and who holds its reserves: each country's
-- figure for the last two years, the latest one an estimate. `value_text` is the
-- figure as printed, where it is a bound or withheld (W, NA). Data from USGS
-- (Mineral Commodity Summaries).

-- The mineral or part of its name, in English, as Iron Ore, Niobium or Lithium.
PARAM mineral STRING DEFAULT 'Iron Ore';
-- production, reserves or capacity; empty for all.
PARAM measure STRING DEFAULT 'production';

SELECT mineral, country, measure, detail, year, value, value_text, unit
FROM 's3://vent-data/serve/usgs_minerals.parquet'
WHERE section LIKE 'World%' AND upper(mineral) LIKE '%' || upper($mineral) || '%' AND ($measure = '' OR measure = lower($measure))
  AND edition = (SELECT max(edition) FROM 's3://vent-data/serve/usgs_minerals.parquet')
ORDER BY mineral, measure, detail, year DESC, value DESC NULLS LAST;
