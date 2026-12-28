-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Finds Statistics Norway's series by words in what they measure: consumer prices,
-- homes, rents, people, work, pay by occupation, electricity, building costs,
-- exports of fish. Use the dataset and series with norway/series. CC BY 4.0,
-- Statistics Norway.

-- Words in English, all of them, in the order of the name.
PARAM q STRING DEFAULT 'salmon price per kg';
-- How many series to answer.
PARAM n INT DEFAULT 20;

SELECT dataset, series, name, unit, dataset_title, updated
FROM 's3://vent-data/serve/norway_series.parquet'
WHERE lower(dataset_title || ' ' || name) LIKE '%' || replace(lower(trim($q)), ' ', '%') || '%'
ORDER BY length(name), dataset, series
LIMIT $n;
