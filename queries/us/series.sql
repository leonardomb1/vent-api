-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The values of one US statistical series, newest first. Find its id with
-- us/find_series. An EIA outlook series (STEO.) runs into the future: those are
-- forecasts. BEA series come by year, quarter and month: choose one.

-- The series' id.
PARAM series_id STRING DEFAULT 'STEO.BREPUUS.M';
-- year, quarter or month, for a BEA series.
PARAM frequency STRING DEFAULT 'quarter';
-- How many values to answer.
PARAM n INT DEFAULT 60;

LET eia = regexp_matches($series_id, '^(PET|NG|ELEC|STEO|INTL)[.]');
LET fed = NOT $eia AND $series_id LIKE '%.%';
LET bea = NOT $eia AND NOT $fed;

SELECT date, value FROM (
  SELECT date, value FROM 's3://vent-data/serve/eia_data.parquet' WHERE $eia AND series_id = $series_id
  UNION ALL
  SELECT date, value FROM 's3://vent-data/serve/us_fed_data.parquet' WHERE $fed AND series_id = $series_id
  UNION ALL
  SELECT date, value FROM 's3://vent-data/serve/us_bea_data.parquet' WHERE $bea AND series_id = $series_id AND frequency = lower($frequency)
) v
ORDER BY date DESC
LIMIT $n;
