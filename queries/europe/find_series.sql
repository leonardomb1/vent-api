-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Finds Eurostat's series by words in what they measure: prices, jobs, GDP, incomes,
-- people, houses, energy, industry, shops, tourism, public debt, crime. Use the
-- dataset and the series it answers with europe/series and europe/compare. Data from
-- Eurostat.

-- Words in English, all of them, in the order of the name.
PARAM q STRING DEFAULT 'unemployment percentage';
-- One dataset's code, as une_rt_m; empty for all.
PARAM dataset STRING DEFAULT '';
-- How many series to answer.
PARAM n INT DEFAULT 20;

SELECT dataset, series, name, dataset_title, updated
FROM 's3://vent-data/serve/eurostat_series.parquet'
WHERE ($dataset = '' OR dataset = lower($dataset))
  AND lower(dataset_title || ' ' || name) LIKE '%' || replace(lower(trim($q)), ' ', '%') || '%'
ORDER BY length(name), dataset, series
LIMIT $n;
