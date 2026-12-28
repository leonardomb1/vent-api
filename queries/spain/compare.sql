-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One series of Spain's statistics institute across its regions, provinces or
-- municipalities: each one's latest figure and the one a year before, highest first.
-- Find the dataset and the series with spain/find_series. Made from data of INE,
-- www.ine.es (CC BY 4.0).

-- The dataset's number.
PARAM dataset STRING DEFAULT '65349';
-- The series, in INE's words.
PARAM series STRING DEFAULT 'Ambos sexos; Tasa de paro de la población';
-- region, province or municipality.
PARAM level STRING DEFAULT 'province';
-- How many places to answer.
PARAM n INT DEFAULT 60;

WITH d AS (
  SELECT place, place_id, period, date, value, max(date) OVER (PARTITION BY place, place_id) AS last_date
  FROM 's3://vent-data/serve/spain_data.parquet' WHERE dataset = $dataset AND series = $series AND level = lower($level)
)
SELECT place, place_id, max(CASE WHEN date = last_date THEN period END) AS period, max(CASE WHEN date = last_date THEN value END) AS value, max(CASE WHEN date = last_date - INTERVAL 1 YEAR THEN value END) AS year_before
FROM d
GROUP BY place, place_id
ORDER BY value DESC NULLS LAST
LIMIT $n;
