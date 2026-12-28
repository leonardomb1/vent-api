-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One Eurostat series across Europe's countries or regions: each one's latest figure
-- and its figure a year before, highest first. Find the dataset and the series with
-- europe/find_series. Only EU, EFTA and candidate countries are here, as Eurostat's
-- terms ask: not the United Kingdom. Data from Eurostat.

-- The dataset's code.
PARAM dataset STRING DEFAULT 'une_rt_m';
-- The series' code.
PARAM series STRING DEFAULT 'M.SA.TOTAL.PC_ACT.T';
-- country, large region, region or small region.
PARAM level STRING DEFAULT 'country';
-- Only regions of this country, as DE; empty for all.
PARAM country STRING DEFAULT '';
-- How many places to answer.
PARAM n INT DEFAULT 50;

WITH d AS (
  SELECT geo, period, date, value, flag, max(date) OVER (PARTITION BY geo) AS last_date
  FROM 's3://vent-data/serve/eurostat_data/' WHERE dataset = lower($dataset) AND series = $series
),
l AS (
  SELECT geo, max(CASE WHEN date = last_date THEN period END) AS period, max(CASE WHEN date = last_date THEN value END) AS value,
         max(CASE WHEN date = last_date - INTERVAL 1 YEAR THEN value END) AS year_before, max(CASE WHEN date = last_date THEN flag END) AS flag
  FROM d GROUP BY geo
)
SELECT p.name, l.geo, l.period, l.value, l.year_before, l.flag
FROM l JOIN 's3://vent-data/serve/eurostat_places.parquet' p ON p.geo = l.geo
WHERE p.level = lower($level) AND ($country = '' OR p.country = upper($country))
ORDER BY l.value DESC
LIMIT $n;
